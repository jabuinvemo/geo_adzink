#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
buscar_ubicaciones_places.py

Busca todas las ubicaciones de un comercio/empresa (p.ej. "CARREFOUR") en
España (península, Baleares y Canarias) usando la API de Google Places, y
exporta un CSV con: nombre, dirección, latitud, longitud, código postal,
localidad y provincia.

CÓMO FUNCIONA
-------------
La API de Google Places no permite "listar todas las tiendas de una
cadena": solo permite buscar (Text Search / Nearby Search), y cada
búsqueda devuelve como máximo 60 resultados (3 páginas de 20), limitados
además por relevancia y radio. Para aproximar una cobertura completa de
todo el territorio, este script:

  1. Genera una malla ("grid") de puntos de coordenadas que cubre
     península + Baleares y, por separado, Canarias.
  2. Para cada punto del grid, hace una Text Search (Google Places API,
     legacy "Places API") con el nombre del comercio, usando ese punto
     como sesgo de ubicación (location + radius) y pagina resultados.
  3. Deduplica los resultados por place_id (los círculos del grid se
     solapan a propósito para no dejar huecos).
  4. Para cada place_id único, pide el detalle (Place Details) y extrae
     los componentes de dirección (address_components): código postal,
     localidad, provincia, comunidad autónoma y país.
  5. Filtra por país = España y clasifica cada resultado en
     Peninsula / Baleares / Canarias (excluye Ceuta y Melilla por
     defecto, activable con --incluir-ceuta-melilla).
  6. Escribe todo en un CSV.

Es un método "best effort": cuanto más pequeño sea el paso del grid
(--grid-km) y el radio de búsqueda (--radio-km), mayor cobertura y
precisión, pero también más peticiones a la API (y por tanto más coste
y tiempo). Ajusta ambos parámetros a tu presupuesto.

REQUISITOS
----------
  pip install googlemaps

  - Necesitas una API key de Google Cloud con la "Places API" (legacy)
    habilitada y facturación activa.
  - Ten en cuenta el coste: cada Text Search y cada Place Details es una
    petición facturable. Con la configuración por defecto (grid de 25 km,
    radio de 20 km) para cubrir toda España se generan varios cientos de
    peticiones de búsqueda, más una petición de detalle por cada
    establecimiento único encontrado.

USO (en notebook, script propio, donde quieras)
------------------------------------------------
    from buscar_ubicaciones_places import obtener_ubicaciones

    df = obtener_ubicaciones("TU_API_KEY", "CARREFOUR")
    df.head()
    df.to_excel("carrefour_es.xlsx", index=False)   # o df.to_csv(...)
"""

import math
import re
import sys
import time
import unicodedata

try:
    import googlemaps
except ImportError:
    sys.exit(
        "Falta la librería 'googlemaps'. Instálala con:\n"
        "    pip install googlemaps"
    )

try:
    import pandas as pd
except ImportError:
    sys.exit(
        "Falta la librería 'pandas'. Instálala con:\n"
        "    pip install pandas"
    )

# --------------------------------------------------------------------------
# Bounding boxes aproximados (lat_min, lat_max, lon_min, lon_max)
# --------------------------------------------------------------------------
BBOX_PENINSULA_BALEARES = dict(lat_min=35.90, lat_max=43.85, lon_min=-9.55, lon_max=4.45)
BBOX_CANARIAS = dict(lat_min=27.50, lat_max=29.50, lon_min=-18.40, lon_max=-13.30)

MAX_RETRIES = 5


# --------------------------------------------------------------------------
# Utilidades de grid
# --------------------------------------------------------------------------
def km_to_lat_deg(km):
    return km / 111.0


def km_to_lon_deg(km, lat_deg):
    return km / (111.320 * max(math.cos(math.radians(lat_deg)), 0.01))


def generar_grid(bbox, paso_km):
    puntos = []
    lat = bbox["lat_min"]
    while lat <= bbox["lat_max"]:
        lon_step = km_to_lon_deg(paso_km, lat)
        lon = bbox["lon_min"]
        while lon <= bbox["lon_max"]:
            puntos.append((round(lat, 4), round(lon, 4)))
            lon += lon_step
        lat += km_to_lat_deg(paso_km)
    return puntos


# --------------------------------------------------------------------------
# Llamadas a la API con reintentos
# --------------------------------------------------------------------------
def safe_call(fn, *args, **kwargs):
    for intento in range(1, MAX_RETRIES + 1):
        try:
            return fn(*args, **kwargs)
        except googlemaps.exceptions.ApiError as e:
            print(f"  [aviso] Error de API ({e}); reintento {intento}/{MAX_RETRIES}")
        except Exception as e:
            print(f"  [aviso] Error inesperado ({e}); reintento {intento}/{MAX_RETRIES}")
        time.sleep(2 ** intento)
    print("  [error] Se agotaron los reintentos, se omite esta petición.")
    return None


# --------------------------------------------------------------------------
# Búsqueda por grid (Text Search)
# --------------------------------------------------------------------------
def buscar_en_grid(gmaps, query, puntos, radio_m, pausa_s):
    encontrados = {}  # place_id -> resultado bruto de Text Search
    total = len(puntos)
    for i, (lat, lon) in enumerate(puntos, start=1):
        resp = safe_call(
            gmaps.places,
            query=query,
            location=(lat, lon),
            radius=radio_m,
            language="es",
            region="es",
        )
        if resp:
            for r in resp.get("results", []):
                encontrados.setdefault(r["place_id"], r)

            # Paginación (hasta 60 resultados por punto)
            while resp and resp.get("next_page_token"):
                time.sleep(2.1)  # el token tarda un poco en activarse
                resp = safe_call(gmaps.places, page_token=resp["next_page_token"])
                if resp:
                    for r in resp.get("results", []):
                        encontrados.setdefault(r["place_id"], r)

        if i % 20 == 0 or i == total:
            print(f"  Grid: {i}/{total} puntos procesados, {len(encontrados)} lugares únicos hasta ahora")

        time.sleep(pausa_s)

    return encontrados


# --------------------------------------------------------------------------
# Detalle de cada place_id
# --------------------------------------------------------------------------
DETAIL_FIELDS = [
    "place_id",
    "name",
    "formatted_address",
    "geometry",
    "address_component",
    "business_status",
]


def obtener_detalle(gmaps, place_id):
    resp = safe_call(gmaps.place, place_id=place_id, fields=DETAIL_FIELDS, language="es")
    if not resp:
        return None
    return resp.get("result")


def parsear_componentes(address_components):
    datos = {"cp": "", "localidad": "", "provincia": "", "comunidad": "", "pais": "", "pais_code": ""}
    for c in address_components:
        tipos = c.get("types", [])
        if "postal_code" in tipos:
            datos["cp"] = c["long_name"]
        elif "locality" in tipos and not datos["localidad"]:
            datos["localidad"] = c["long_name"]
        elif "administrative_area_level_2" in tipos:
            datos["provincia"] = c["long_name"]
        elif "administrative_area_level_1" in tipos:
            datos["comunidad"] = c["long_name"]
        elif "country" in tipos:
            datos["pais"] = c["long_name"]
            datos["pais_code"] = c["short_name"]

    # Fallback de localidad si Google no marcó "locality" (frecuente en
    # pedanías/pueblos pequeños)
    if not datos["localidad"]:
        for c in address_components:
            tipos = c.get("types", [])
            if any(t in tipos for t in ("postal_town", "sublocality", "administrative_area_level_4", "administrative_area_level_3")):
                datos["localidad"] = c["long_name"]
                break

    # Fallback de provincia: en comunidades uniprovinciales (Madrid,
    # Asturias, Cantabria, La Rioja, Murcia, Navarra, Baleares) Google no
    # siempre añade administrative_area_level_2.
    if not datos["provincia"]:
        datos["provincia"] = datos["comunidad"]

    return datos


def _normalizar(texto):
    """Minúsculas y sin acentos, para comparar nombres de forma robusta."""
    texto = unicodedata.normalize("NFKD", texto).encode("ascii", "ignore").decode("ascii")
    return texto.lower()


def nombre_coincide(nombre_resultado, identificador):
    """
    Comprueba que 'identificador' aparece como PALABRA COMPLETA dentro de
    nombre_resultado (no como subcadena de otra palabra).

    Esto evita falsos positivos: si buscas "Lidl" y el resultado se llama
    p.ej. "Mercalidlaina" (contiene las letras "lidl" pero no es la marca),
    se descarta. En cambio "Lidl", "Supermercados Lidl" o "LIDL - Elche"
    sí coinciden.
    """
    nombre_norm = _normalizar(nombre_resultado)
    id_norm = _normalizar(identificador)
    patron = r"\b" + re.escape(id_norm) + r"\b"
    return re.search(patron, nombre_norm) is not None


def clasificar_region(comunidad, provincia):
    c = (comunidad or "").lower()
    p = (provincia or "").lower()
    if "canarias" in c or "canarias" in p:
        return "Canarias"
    if "balear" in c or "balear" in p:
        return "Baleares"
    if "ceuta" in c or "ceuta" in p:
        return "Ceuta"
    if "melilla" in c or "melilla" in p:
        return "Melilla"
    return "Peninsula"


# --------------------------------------------------------------------------
# Función principal
# --------------------------------------------------------------------------
COLUMNAS = ["nombre", "direccion", "latitud", "longitud", "cp", "localidad",
            "provincia", "comunidad_autonoma", "region", "estado", "place_id"]


def obtener_ubicaciones(api_key, identificador, grid_km=25.0, radio_km=20.0,
                         pausa=0.15, incluir_ceuta_melilla=False,
                         filtrar_nombre_exacto=True, verbose=True):
    """
    Busca todas las ubicaciones de un comercio/empresa en España (península,
    Baleares y Canarias) usando la API de Google Places.

    Parámetros
    ----------
    api_key : str
        API key de Google Cloud con la "Places API" (legacy) habilitada.
    identificador : str
        Nombre del comercio/empresa a buscar, p.ej. "CARREFOUR".
    grid_km : float
        Distancia entre puntos del grid de búsqueda (km). Menor = más
        cobertura y precisión, pero más peticiones a la API.
    radio_km : float
        Radio de búsqueda (km) alrededor de cada punto del grid.
    pausa : float
        Pausa en segundos entre peticiones, para no saturar la API.
    incluir_ceuta_melilla : bool
        Si True, incluye también resultados de Ceuta y Melilla.
    filtrar_nombre_exacto : bool
        Si True (por defecto), descarta resultados cuyo nombre no contenga
        'identificador' como palabra completa (evita falsos positivos tipo
        negocios cuyo nombre solo comparte letras con la marca buscada).
    verbose : bool
        Si True, imprime progreso por consola.

    Devuelve
    --------
    pandas.DataFrame con las columnas:
        nombre, direccion, latitud, longitud, cp, localidad, provincia,
        comunidad_autonoma, region, estado, place_id
    """
    if not api_key:
        raise ValueError("Debes proporcionar una api_key válida.")
    if not identificador:
        raise ValueError("Debes proporcionar un identificador (nombre del comercio).")

    def log(msg):
        if verbose:
            print(msg)

    gmaps = googlemaps.Client(key=api_key)

    log(f"Generando grid de búsqueda (paso {grid_km} km)...")
    puntos = generar_grid(BBOX_PENINSULA_BALEARES, grid_km) + generar_grid(BBOX_CANARIAS, grid_km)
    log(f"  {len(puntos)} puntos generados (península+Baleares y Canarias).")

    log(f"\nBuscando '{identificador}' en cada punto del grid...")
    encontrados = buscar_en_grid(gmaps, identificador, puntos, radio_km * 1000, pausa)
    log(f"\nTotal de establecimientos únicos encontrados (sin filtrar): {len(encontrados)}")

    log("\nObteniendo detalle de cada establecimiento...")
    filas = []
    regiones_permitidas = {"Peninsula", "Baleares", "Canarias"}
    if incluir_ceuta_melilla:
        regiones_permitidas |= {"Ceuta", "Melilla"}

    total = len(encontrados)
    for i, place_id in enumerate(encontrados, start=1):
        detalle = obtener_detalle(gmaps, place_id)
        if not detalle:
            continue

        if filtrar_nombre_exacto and not nombre_coincide(detalle.get("name", ""), identificador):
            continue

        comp = parsear_componentes(detalle.get("address_components", []))
        if comp["pais_code"] != "ES":
            continue

        region = clasificar_region(comp["comunidad"], comp["provincia"])
        if region not in regiones_permitidas:
            continue

        geom = detalle.get("geometry", {}).get("location", {})
        filas.append({
            "nombre": detalle.get("name", ""),
            "direccion": detalle.get("formatted_address", ""),
            "latitud": geom.get("lat", ""),
            "longitud": geom.get("lng", ""),
            "cp": comp["cp"],
            "localidad": comp["localidad"],
            "provincia": comp["provincia"],
            "comunidad_autonoma": comp["comunidad"],
            "region": region,
            "estado": detalle.get("business_status", ""),
            "place_id": place_id,
        })

        if verbose and (i % 25 == 0 or i == total):
            log(f"  Detalle: {i}/{total} procesados")

        time.sleep(pausa)

    df = pd.DataFrame(filas, columns=COLUMNAS)
    if not df.empty:
        df = df.sort_values(by=["provincia", "localidad", "nombre"]).reset_index(drop=True)

    log(f"\nListo. {len(df)} ubicaciones en España encontradas.")
    if not df.empty and verbose:
        for region, n in df["region"].value_counts().sort_index().items():
            log(f"  - {region}: {n}")

    return df

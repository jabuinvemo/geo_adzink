-- Tablas externas (Google Sheets en Drive) de los 3 nuevos proveedores/versiones.
-- Cabecera en la fila 1 de la primera hoja de cada Sheet. Nombres de columna en minuscula, sin tildes ni espacios.

------------------------------------------------------------------------------------------
-- Clear Channel AMVIA nov 2026 · hoja "MU Y MALLS" · A1:R2359
------------------------------------------------------------------------------------------
CREATE OR REPLACE EXTERNAL TABLE `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_CLEAR_CHANNEL_AMVIA_20261123`
(
id_cara STRING,
name STRING,
direccion STRING,
comunidad STRING,
provincia STRING,
municipio STRING,
cp STRING,
lat FLOAT64,
long FLOAT64,
id_reach STRING,
bsp_frame_hivestac STRING,
id_geomex STRING,
resolucion STRING,
tipo_mueble STRING,
venue_type STRING,
circuito_subcadena STRING,
impactos_semana_10_sov INT64,
alcohol STRING
)
OPTIONS (
  format = 'GOOGLE_SHEETS',
  uris = ['https://docs.google.com/spreadsheets/d/16Mq0st5B571VhYdZ-aJRcrn2_gvS-ZWui8iO2ax-NBI/edit?usp=drive_link'],
  skip_leading_rows = 1
);

------------------------------------------------------------------------------------------
-- Gran Digital · hoja "Resumen" · A1:X98
------------------------------------------------------------------------------------------
CREATE OR REPLACE EXTERNAL TABLE `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_GRAN_DIGITAL_20261123`
(
n_soporte STRING,
exclusivista STRING,
id_soporte STRING,
cara STRING,
provincia STRING,
poblacion STRING,
soporte_y_direccion STRING,
latitud FLOAT64,
longitud FLOAT64,
tipologia STRING,
descripcion_tipologia STRING,
impactos_semana INT64,
media_diaria INT64,
media_por_hora_base INT64,
hora_punta_dia_medio STRING,
impactos_hora_punta INT64,
indice_punta STRING,
hora_valle_dia_medio STRING,
impactos_hora_valle INT64,
franja_max_semana INT64,
franja_min_semana INT64,
impression_multiplier STRING,
dwell_time_medio_s STRING,
dwell_time_hora_punta_s STRING
)
OPTIONS (
  format = 'GOOGLE_SHEETS',
  uris = ['https://docs.google.com/spreadsheets/d/18nu2KsCaroiVKw7CbJKtDyW4h5rbXon1b8Cs8LgavA8/edit?usp=drive_link'],
  skip_leading_rows = 1
);

------------------------------------------------------------------------------------------
-- JCDecaux inventario programatico 2027 · hoja "Hoja1" · A1:O2711
------------------------------------------------------------------------------------------
CREATE OR REPLACE EXTERNAL TABLE `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_JCDCAUX_20261203`
(
exclusivista STRING,
screen_id_frame_id STRING,
visual_unit_code STRING,
nombre_pantalla STRING,
area_cadena STRING,
formato STRING,
medidas STRING,
direccion STRING,
comunidad STRING,
provincia STRING,
municipio STRING,
codigo_postal STRING,
lat FLOAT64,
long FLOAT64,
impresiones_semana INT64
)
OPTIONS (
  format = 'GOOGLE_SHEETS',
  uris = ['https://docs.google.com/spreadsheets/d/1mx-hmqWYZ2nDy8td55RqygAlGaM4LdLf8Uq_bdCbgK8/edit?usp=drive_link'],
  skip_leading_rows = 1
);

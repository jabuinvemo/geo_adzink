create OR REPLACE table
`mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_MAESTRO_MUPIS_DIGITAL_TOTAL_20261203` AS

with

DATOS_MUPIS_TOTAL_INI  AS (

-------------------------
-- JCDCAUX 2027 (NUEVO, sustituye a DOOH_JCDCAUX_20260324)
--------------------------
SELECT 'JCDCAUX' AS PROVEEDOR, FECHA_PROVEEDOR, screen_id_frame_id AS FRAME_ID,
'YES' AS ES_DIGITAL,
formato AS TIPO_UBICACION,
lat AS LATITUD_DIRECCION,
long AS LONGITUD_DIRECCION,
direccion AS DIRECCION,
upper(municipio) AS CIUDAD,
LPAD(codigo_postal, 5, '0') AS CODIGO_POSTAL,
'SI' AS Disponible_PDOOH,
medidas AS RESOLUCION

FROM (select PARSE_DATE('%Y%m%d','20261203') as fecha_proveedor, * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_JCDCAUX_20261203`)

-------------------------
UNION ALL
--------------------------
-- JCDCAUX adicionales (se mantienen, sin los frames que ya esten en el listado 2027)
SELECT 'JCDCAUX' AS PROVEEDOR, FECHA_PROVEEDOR,FRAME_ID AS FRAME_ID,
'YES' AS ES_DIGITAL,
'Malls' AS TIPO_UBICACION,
LATITUDE AS LATITUD_DIRECCION,
LONGITUDE AS LONGITUD_DIRECCION,
street AS DIRECCION,
upper(town) AS CIUDAD,
LPAD(PostCode, 5, '0') AS CODIGO_POSTAL,
'SI' AS Disponible_PDOOH,
CONCAT(SAFE_CAST(WIDTH AS STRING), 'x', (SAFE_CAST(height AS STRING))) as RESOLUCION

FROM (select PARSE_DATE('%Y%m%d','20260707') as fecha_proveedor, * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_JCDCAUX_ADICIONAL_FANTA_WANTA_20260707`) a
WHERE NOT EXISTS (SELECT 1 FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_JCDCAUX_20261203` j WHERE j.screen_id_frame_id = a.Frame_ID)
-------------------------
UNION ALL
--------------------------
SELECT 'JCDCAUX' AS PROVEEDOR, FECHA_PROVEEDOR,FRAME_ID AS FRAME_ID,
'YES' AS ES_DIGITAL,
entorno AS TIPO_UBICACION,
Lat AS LATITUD_DIRECCION,
Long AS LONGITUD_DIRECCION,
Address AS DIRECCION,
upper(City) AS CIUDAD,
LPAD(PostCode, 5, '0') AS CODIGO_POSTAL,
'SI' AS Disponible_PDOOH,
Frame_size as RESOLUCION

FROM (select PARSE_DATE('%Y%m%d','20261022') as fecha_proveedor, * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_JCDECAUX_ADICIONAL_REPSOL_LOVE90S_BARCELONA_20261022`) a
WHERE NOT EXISTS (SELECT 1 FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_JCDCAUX_20261203` j WHERE j.screen_id_frame_id = a.Frame_ID)

-------------------------
UNION ALL
--------------------------
-- CLEAR CHANNEL AMVIA nov 2026 (NUEVO, sustituye a DOOH_CLEAR_CHANNEL_20260407)
SELECT 'CLEAR_CHANNEL' AS PROVEEDOR, fecha_proveedor,
--CONCAT('ES', id_cara) AS FRAME_ID,   -- version anterior: id con prefijo ES (formato Axion_ID)
id_cara AS FRAME_ID,
'YES' AS ES_DIGITAL,
venue_type AS TIPO_UBICACION,
lat AS LATITUD_DIRECCION,
long AS LONGITUD_DIRECCION,
direccion AS DIRECCION,
upper(municipio) AS CIUDAD,
LPAD(cp, 5, '0') AS CODIGO_POSTAL,
'SI' AS Disponible_PDOOH,
resolucion AS RESOLUCION
FROM
(select PARSE_DATE('%Y%m%d','20261123') as fecha_proveedor, * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_CLEAR_CHANNEL_AMVIA_20261123`)

--------------------------
UNION ALL
---------------------------
-- GRAN DIGITAL (NUEVO)
SELECT 'GRAN_DIGITAL' AS PROVEEDOR, fecha_proveedor,
id_soporte AS FRAME_ID,
'YES' AS ES_DIGITAL,
descripcion_tipologia AS TIPO_UBICACION,
latitud AS LATITUD_DIRECCION,
longitud AS LONGITUD_DIRECCION,
soporte_y_direccion AS DIRECCION,
upper(poblacion) AS CIUDAD,
CAST(NULL AS STRING) AS CODIGO_POSTAL,
'SIN DEFINIR' AS Disponible_PDOOH,
'SIN DEFINIR' AS RESOLUCION
FROM
(select PARSE_DATE('%Y%m%d','20261123') as fecha_proveedor, * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_GRAN_DIGITAL_20261123`)
WHERE id_soporte IS NOT NULL

--------------------------
UNION ALL
---------------------------
sELECT 'GLOBAL' AS PROVEEDOR ,fecha_proveedor,
screen_id AS	 FRAME_ID,
'YES' AS ES_DIGITAL,
VENUE_TYPE as TIPO_UBICACION,
Latitude		AS LATITUD_DIRECCION,
Longitude		AS LONGITUD_DIRECCION,
screen_name		AS DIRECCION,
upper(CITY)		AS CIUDAD	,
LPAD(POSTCODE, 5, '0')  AS CODIGO_POSTAL,
'SI' AS Disponible_PDOOH,
CONCAT(SAFE_CAST(SCREEN_DIMENSIONS_WIDTH AS STRING), 'x', (SAFE_CAST(SCREEN_DIMENSIONS_HEIGHT AS STRING))) as resolucion
FROM
(select PARSE_DATE('%Y%m%d','20260313') as fecha_proveedor, * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_GLOBAL_20260313`)
----------------------
UNION ALL
-----------------------
SELECT 'EXTERIOR_PLUS' as PROVEEDOR,fecha_proveedor,
Screen_ID_BS		AS frame_id,
'YES' AS ES_DIGITAL,
VENUE_TYPE as TIPO_UBICACION,
Latitude		AS LATITUD_DIRECCION,
Longitude		AS LONGITUD_DIRECCION,
site_name		AS DIRECCION,
upper(municipio)		AS CIUDAD	,
LPAD(cp, 5, '0')  AS CODIGO_POSTAL,
'SI' AS Disponible_PDOOH,
CONCAT(SAFE_CAST(WIDTH AS STRING), 'x', (SAFE_CAST(HEIGHT AS STRING))) as resolucion
from
(select PARSE_DATE('%Y%m%d','20261001') as fecha_proveedor, * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_EXTERIOR_PLUS_20261001`)
--------------------------
UNION ALL
---------------------------
SELECT 'CLECEOOH' as PROVEEDOR,fecha_proveedor,
venue_id		AS frame_id,
'YES' AS ES_DIGITAL,
VENUE_TYPE as TIPO_UBICACION,
Latitude		AS LATITUD_DIRECCION,
Longitude		AS LONGITUD_DIRECCION,
address		AS DIRECCION,
upper(provincia)		AS CIUDAD	,
LPAD(cp, 5, '0')  AS CODIGO_POSTAL,
'SI' AS Disponible_PDOOH,
CONCAT(SAFE_CAST(WIDTH_px AS STRING), 'x', (SAFE_CAST(HEIGHT_px AS STRING))) as resolucion
from
(select PARSE_DATE('%Y%m%d','20260519') as fecha_proveedor, * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_CLECEOOH_20260519`)

------------------------------------
UNION ALL
-------------------------------------
SELECT 'TUMEDIO' AS PROVEEDOR,fecha_proveedor,
SCREEN_NAME as frame_id,
ES_DIGITAL  ,
TIPO_UBICACION ,
LATITUD ,
LONGITUD ,
DIRECCION ,
CIUDAD	 ,
LPAD(CODIGO_POSTAL, 5, '0')  AS CODIGO_POSTAL,
DISPONIBLE_PROGRAMATICA  ,
RESOLUCION
from
(select PARSE_DATE('%Y%m%d','20260622') as fecha_proveedor, * from  `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_TUMEDIO_20260622`)

------------------------------------
UNION ALL
-------------------------------------
SELECT 'IWALL' AS PROVEEDOR,fecha_proveedor,
id_interno_IWALL as frame_id,
ES_DIGITAL  ,
TIPO_UBICACION ,
LATITUD ,
LONGITUD ,
DIRECCION ,
CIUDAD	 ,
LPAD(CODIGO_POSTAL, 5, '0')  AS CODIGO_POSTAL,
DISPONIBLE_PROGRAMATICA  ,
'SIN DEFINIR' AS RESOLUCION
from
(select PARSE_DATE('%Y%m%d','20260625') as fecha_proveedor, * from  `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_IWALL_20260625`)

------------------------------------
UNION ALL
-------------------------------------
SELECT 'BIDISCOUNT' AS PROVEEDOR,fecha_proveedor,
screen_id as frame_id,
'SI' AS ES_DIGITAL  ,
TIPO AS TIPO_UBICACION ,
LATITUD ,
LONGITUD ,
LOCALIZACION AS DIRECCION ,
LOCALIDAD	,
LPAD(CODIGO_POSTAL, 5, '0')  AS CODIGO_POSTAL,
'SI' as DISPONIBLE_PROGRAMATICA  ,
 RESOLUCION
from
(select PARSE_DATE('%Y%m%d','20260626') as fecha_proveedor, * from  `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_BIDISCOUNT_20260626`)

)

select
PROVEEDOR,
FECHA_PROVEEDOR,
FRAME_ID ,
ES_DIGITAL,
TIPO_UBICACION,
LATITUD_DIRECCION,
LONGITUD_DIRECCION,
DIRECCION,
CIUDAD,
CODIGO_POSTAL,
DISPONIBLE_PDOOH,
RESOLUCION,
CONCAT(CAST(latitud_direccion AS STRING), ", ", CAST(longitud_direccion AS STRING)) as COORDENADAS_LOOKER_MUPI
from DATOS_MUPIS_TOTAL_INI

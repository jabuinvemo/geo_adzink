DECLARE FLAG_METRO BOOL;

declare FECHA_TILES_STR STRING;
declare FECHA_MASTER_TOPOLOGY_STR STRING;
DECLARE CAMPAIGN_STR STRING;
DECLARE FECHA_INICIO_OLA DATETIME;
DECLARE FECHA_FIN_OLA DATETIME;
DECLARE HORA_INICIO_OLA INT64;
DECLARE HORA_FIN_OLA INT64;

SET FECHA_INICIO_OLA=  (SELECT MIN(FECHA) FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_REPORTE_CIERRE_CAMPAIGNS` 
                       WHERE CAMPAIGN='FANTA_WANTA');
SET FECHA_FIN_OLA=  (SELECT MAX(FECHA) FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_REPORTE_CIERRE_CAMPAIGNS` 
                       WHERE CAMPAIGN='FANTA_WANTA');

SET HORA_INICIO_OLA=  (SELECT MIN(hora) FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_REPORTE_CIERRE_CAMPAIGNS` 
                       WHERE CAMPAIGN='FANTA_WANTA');
SET HORA_FIN_OLA=  (SELECT MAX(hora) FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_REPORTE_CIERRE_CAMPAIGNS` 
                       WHERE CAMPAIGN='FANTA_WANTA');


SET CAMPAIGN_STR='FANTA_WANTA';

SET FECHA_TILES_STR = (SELECT MAX(_TABLE_SUFFIX) FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.master_tiles_*`);

SET FECHA_MASTER_TOPOLOGY_STR = (select max(_table_suffix) from `mm-cdr-prod.00_SANDBOX_CEM_OSP.martes_topology_history_*` );

SET FLAG_METRO=FALSE;

CREATE TEMP TABLE TMP_reporte_fanta_dooh as

WITH

MUPIS AS 
(
SELECT 

CAMPAIGN,OLA_CIRCUITO,PROVEEDOR AS PROVEEDOR_INI,FRAME_ID AS FRAME_ID_INI,CASE WHEN PROVEEDOR='CLEAR_CHANNEL' THEN REGEXP_REPLACE(FRAME_ID,'ES','')
                                                      ELSE FRAME_ID END  AS FRAME_ID_REPORTE

 FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_CIRCUITOS_CAMPAINGS`

 WHERE CAMPAIGN='FANTA_WANTA'

 GROUP BY ALL
),

REPORTE_PROV AS

(

  SELECT * FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_REPORTE_CIERRE_CAMPAIGNS` 
   WHERE CAMPAIGN='FANTA_WANTA'
),

REPORTE_CON_PROB AS 

(
SELECT A.*,fecha,hora,plays,imprrsions as impressions,spend,
PLAYS*10/3600 AS PROBABILIDAD_ANUNCIO_BLOQUE,
1 - (PLAYS*10/3600) AS PROBABILIDAD_NO_VISION_ANUNCIO,
3600/plays as DURACION_BLOQUE

FROM MUPIS A FULL OUTER JOIN REPORTE_PROV B

ON A.FRAME_ID_REPORTE=B.FRAME_ID

WHERE FRAME_ID_INI IS NOT NULL AND FRAME_ID IS NOT  NULL
),



DATOS_MUPIS_TOTAL  AS ( 
  
  select * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_MAESTRO_MUPIS_DIGITAL_TOTAL_20260623` 

  where  
  
  (
    (NOT FLAG_METRO AND upper(tipo_ubicacion) NOT like '%SUBWAY%' )

    OR
  
    (FLAG_METRO AND upper(tipo_ubicacion) like '%SUBWAY%')
  )

  AND latitud_direccion  between -90 and 90 AND latitud_direccion is NOT null
),



DATOS_MUPI_DIGITAL AS (

SELECT * EXCEPT(CIUDAD),  CONCAT(CAST(latitud_direccion AS STRING), ", ", CAST(longitud_direccion AS STRING)) as coordenadas_looker_mupi,

TRANSLATE(
    CIUDAD, 
    'áéíóúÁÉÍÓÚäëïöüÄËÏÖÜ', -- Caracteres que quieres buscar
    'aeiouAEIOUaeiouAEIOU'  -- Caracteres por los que los quieres sustituir
  ) AS CIUDAD,
ST_GEOGPOINT(longitud_direccion, latitud_direccion) as coordenadas_mupi  FROM DATOS_MUPIS_TOTAL

where Disponible_PDOOH='SI'  AND latitud_direccion  between -90 and 90 AND latitud_direccion is NOT null

),


datos_ubicaciones_completo as (

SELECT PROVEEDOR AS GRUPO_UBICACION, * , FRAME_ID AS ID_UBICACION,

 ST_GEOGPOINT(longitud_direccion,latitud_direccion) AS coordenadas_ubicacion
 FROM DATOS_MUPI_DIGITAL
),



-------------------------------------------------------
--- 4. Generamos el maestro de datos de topologia seleccionando el ultimo dato para cada cgi
--- (otra opcion seria quedarse con la ultima tabla de la sharded de master_topology)
--- Generamos un maestro final asignando a cada sector una unica longitud/latitud 
--- (la correspondiente a la última fecha que se tenga para el emplazamiento del sector)
-------------------------------------------------------

maestro_topologia_last as 
(select * from `mm-cdr-prod.00_SANDBOX_CEM_OSP.martes_topology_history_*` where _table_suffix=(select max(_table_suffix) from `mm-cdr-prod.00_SANDBOX_CEM_OSP.martes_topology_history_*` )
),


maestro_topologia_con_historico as
(select * from (
                select *,_table_suffix as fecha_master, row_number() over  (partition by cgi order by _table_suffix desc ) as row_number_cgi,_table_suffix as fecha from `mm-cdr-prod.00_SANDBOX_CEM_OSP.martes_topology_history_*`)
where row_number_cgi=1),
 
maestro_topologia_inicial as (
  select * from maestro_topologia_con_historico --maestro_topologia_con_historico -- maestro_topologia_last
  where  
  
  (NOT FLAG_METRO AND emplazamiento  not in (
                          'MAD6109','MAD6206','MAD6355','MAD6378','MAD6353','MAD6354','MAD6356','MAD6377','MAD6338',
                          'MAD6308','MAD6341','MAD6335','MAD6368','MAD6336','MAD6337','MAD6348','MAD6315','MAD6364',
                          'MAD6366','MAD6379','MAD6307','MAD6362','MAD6340','MAD6374','MAD6357','MAD6367','MAD6334',
                          'MAD6375','MAD6365','MAD6328','MAD6339','MAD6329','MAD6326',
                          'CAT5830','CAT5841','CAT6124','CAT6131','CAT6141','CAT5893','CAT5811','CAT6136','CAT6139',
                          'CAT5834','CAT5838','CAT6134','CAT6135','CAT6137','CAT6155','CAT6132','CAT6113','CAT6133',
                          'CAT6144','CAT5812','CAT5814','CAT5815','CAT5816','CAT5912','CAT5914','CAT5915','CAT5916',
                          'CAT5892',
                          'PVA0722','PVA1800','PVA1801','PVA1804','PVA1806','PVA1809','PVA1812','PVA1813','PVA1814',
                          'PVA1818','PVA1821','PVA1825','PVA1826','PVA1827'
                          )
  )
  OR 

  
  (FLAG_METRO AND emplazamiento  in (
                          'MAD6109','MAD6206','MAD6355','MAD6378','MAD6353','MAD6354','MAD6356','MAD6377','MAD6338',
                          'MAD6308','MAD6341','MAD6335','MAD6368','MAD6336','MAD6337','MAD6348','MAD6315','MAD6364',
                          'MAD6366','MAD6379','MAD6307','MAD6362','MAD6340','MAD6374','MAD6357','MAD6367','MAD6334',
                          'MAD6375','MAD6365','MAD6328','MAD6339','MAD6329','MAD6326',
                          'CAT5830','CAT5841','CAT6124','CAT6131','CAT6141','CAT5893','CAT5811','CAT6136','CAT6139',
                          'CAT5834','CAT5838','CAT6134','CAT6135','CAT6137','CAT6155','CAT6132','CAT6113','CAT6133',
                          'CAT6144','CAT5812','CAT5814','CAT5815','CAT5816','CAT5912','CAT5914','CAT5915','CAT5916',
                          'CAT5892',
                          'PVA0722','PVA1800','PVA1801','PVA1804','PVA1806','PVA1809','PVA1812','PVA1813','PVA1814',
                          'PVA1818','PVA1821','PVA1825','PVA1826','PVA1827'
                          )  
)



),

datos_sectores_finales as (

  select emplazamiento,sector,concat(emplazamiento,"-",sector) as sector_completo,longitude,latitude,row_number() over (partition by emplazamiento  order by fecha_master desc) as orden_sectores
  from maestro_topologia_inicial

),

maestro_topologia as (
  select A.* except (longitude,latitude), b.longitude,b.latitude 
  from maestro_topologia_inicial A left join (select * from datos_sectores_finales where orden_sectores=1) B
  
  on a.emplazamiento=B.emplazamiento --maestro_topologia_con_historico -- maestro_topologia_last
),


-------------------------------------------------------
--- 5. Generamos una tabla final con los emplazamientos, sectores y cgis para
--- posteriormente procesar timepertechnology
-------------------------------------------------------

datos_completos_cgi_sector as (
select cgi, emplazamiento,concat(emplazamiento,"-",sector) as sector_completo
from maestro_topologia
where concat(emplazamiento,"-",sector)  is not null 
group by all

),


-------------------------------------------------------
--- 6. Cruzamos los datos de eventos por tile y cgi con el maestro de topologia generado
--- Solo nos quedamos con lso tiles de menor tamaño (30/35 metros vs los de 140 m de lado)
--- Obtenemos las coordendas del centroide de cada tile y de los sectores de los cgis que les afectab
-------------------------------------------------------
 
 
datos_tiles_emplazamientos as (
select a.*,
ST_GEOGPOINT(centroid_longitude,centroid_latitude) AS coordenadas_tile,
ST_GEOGPOINT(longitude,latitude ) AS coordenadas_emplazamiento,
b.cgi as cgi_master,
b.sector as sector_master,
b.celda as celda_master,
nodo as nodo_master,
nodo_radio as nodo_radio_master,
concat(emplazamiento,"-",b.sector) as sector_completo,
emplazamiento,
latitude,
longitude,fecha_master,
centroid_longitude,centroid_latitude,
geometry
from
(SELECT * FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.master_tile_to_cgi_*` WHERE _TABLE_SUFFIX=FECHA_TILES_STR) A left join
maestro_topologia B
ON A.CGI=B.CGI
inner join (select   * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.master_tiles_*`  WHERE _TABLE_SUFFIX=FECHA_TILES_STR)  c
on a.tile_id=c.tile_id
WHERE B.CGI IS NOT NULL AND longitude IS NOT NULL AND latitude is not null
and spatial_resolution_meters<=50
),

-------------------------------------------------------
--- 7. Agrupamos el total de eventos de cada tipe por sector
--- (agregamos los eventos de los diferenes cgis del mismo sector
--- que pudieran afectar al tile)
-------------------------------------------------------

datos_tiles_sectores as (

select tile_id, centroid_longitude,centroid_latitude,
emplazamiento,sector_completo,latitude,longitude,
--fecha_master,
sum(count_tile) as eventos

from datos_tiles_emplazamientos
group by all
)
,

-------------------------------------------------------
--- 8. Completamos los datos de tile-sector, calculando
--- el porcentaje de eventos del tile que vienen de cada sector
--- el porcentaje del total de eventosw del sector que vienen del tile
-------------------------------------------------------

datos_completos_tiles_sectores as (

select *,
ST_GEOGPOINT(centroid_longitude,centroid_latitude) AS coordenadas_tile,
ST_GEOGPOINT(longitude,latitude ) AS coordenadas_emplazamiento,
st_distance(ST_GEOGPOINT(centroid_longitude,centroid_latitude),
            ST_GEOGPOINT(longitude,latitude)) as distancia_tile_emplazamiento,

sum(eventos) over (partition by sector_completo) as eventos_sector_total,
sum(eventos) over (partition by tile_id) as eventos_tile_total,
eventos/sum(eventos) over (partition by sector_completo) as porcentaje_sector,
eventos/sum(eventos) over (partition by tile_id) as porcentaje_tile,
row_number() over (partition by tile_id order by st_distance(ST_GEOGPOINT(centroid_longitude,centroid_latitude),
            ST_GEOGPOINT(longitude,latitude))) as orden_distancia_tile_sector
from datos_tiles_sectores-- order by datos_tiles_emplazamientos order by cgi_master,sector_master

),


datos_completos_tiles_sectores_filtrados as (

select * from datos_completos_tiles_sectores 
--where distancia_tile_emplazamiento <=400
--OR orden_distancia_tile_sector =1
--OR porcentaje_tile>=25
),


-------------------------------------------------------
--- 10. PAra cada mupi, nos quedamos todos los tiels a menos de 50 metros
--- que es la distancia de visualiacion
-------------------------------------------------------
datos_tiles_sectores_ubicaciones_ok as (

select *,st_distance(coordenadas_tile,coordenadas_ubicacion) as distancia_tile_ubicacion from 
datos_completos_tiles_sectores_filtrados inner join 
datos_ubicaciones_completo
on st_distance(coordenadas_tile,coordenadas_ubicacion) <50 ),



-------------------------------------------------------
--- 11.  calculamos cada sector a que mupio de cad aproveedor afecta mas 
--- pero no nos quedamos sólo ocn uno, como en las ubicaciones "normales"
-------------------------------------------------------

datos_tiles_sectores_ordenadas_grupo_ubicacion as (


select * , dense_rank() over (partition by sector_completo,GRUPO_UBICACION order by eventos_sector_ubicacion desc,id_ubicacion) as orden_sector_ubicacion

from (
  select *, SUM(eventos) over (partition by sector_completo,id_ubicacion ) as eventos_sector_ubicacion

  from datos_tiles_sectores_ubicaciones_ok 
  )
--where sector_completo='EXT0320-1'
--where id_ubicacion='ABANCA_100_Bande'

order by sector_completo,GRUPO_UBICACION,orden_sector_ubicacion ),

-------------------------------------------------------
--- 12. Nos quedamos para cada mupio la los tiles que le afectan y la probailidad de ese tiel
--- para cada sector
-------------------------------------------------------


maestro_mupis_sectores_probabilidad as (
select proveedor,frame_id, Tipo_ubicacion, Direccion, latitud_direccion,longitud_direccion,ciudad,codigo_postal,
--tile_id,
emplazamiento,sector_completo,longitude,latitude, sum(porcentaje_sector) as probabilidad_mupi_tile_sector -- ¿hACE FALTA EL SUM SI DEJMOS LOS TILES?

 from datos_tiles_sectores_ordenadas_grupo_ubicacion
 group by all),


-------------------------------------------------------
--- 12. Nos quedamos con los datos de probabilida de los 
--- mupis de los circuios de la campaña que apliquen
-------------------------------------------------------


datos_mupis_tiles_sectores_circuito as (SELECT B.*,--B.CAMPAIGN,B.OLA_CIRCUITO,
                                               A.*  
                                               FROM maestro_mupis_sectores_probabilidad A INNER  JOIN REPORTE_CON_PROB B
                                               ON A.FRAME_ID=B.FRAME_ID_INI),

--SELECT * FROM datos_mupis_tiles_sectores_circuito


DATOS_TPT AS (select        
        --aggregation_date, 
        msisdn,
        sector_completo ,
        DATE(aggregation_date) AS fecha,
        EXTRACT(HOUR FROM aggregation_date) as hora,
        EXTRACT(DAYOFWEEK FROM  DATE(aggregation_date)) AS dia_semana_num,
        SUM(TIEMPOTOTAL) AS TIEMPO_TOTAL
        from 
        
              (select * from `mm-cdr-prod.00_SANDBOX_CEM_OSP.timepertechnology_hour` WHERE 
              aggregation_date >= FECHA_INICIO_OLA  AND aggregation_date <=  FECHA_FIN_OLA
              and emplazamiento in (select distinct coalesce(emplazamiento,'nulo')  from datos_mupis_tiles_sectores_circuito)

              ) TPT
        inner join datos_completos_cgi_sector CGI_SECTOR

        on TPT.cgi=CGI_SECTOR.CGI
        where EXTRACT(HOUR FROM aggregation_date) >=HORA_INICIO_OLA and EXTRACT(HOUR FROM aggregation_date) <=HORA_FIN_OLA
        group by 1,2,3,4,5
        having sum(tiempototal) >300 
        )

 --       select * from datos_tpt


 select CAMPAIGN, OLA_CIRCUITO,

 PROVEEDOR,FRAME_ID, MSISDN, 

 A.FECHA,
 --HORA

 count(distinct a.HORA) as HORAS_DISTINTAS,
 --SUM(probabilidad_mupi_tile_sector*PROBABILIDAD_HORA*(TIEMPO_TOTAL/3600) ) AS PROBABILIDAD_IMPACTO
 sum(probabilidad_mupi_tile_sector * (1-exp((TIEMPO_TOTAL/DURACION_BLOQUE) * LN(PROBABILIDAD_NO_VISION_ANUNCIO))) ) AS PROBABILIDAD_IMPACTO,
 sum(probabilidad_mupi_tile_sector * (1-POWER (PROBABILIDAD_NO_VISION_ANUNCIO,TIEMPO_TOTAL/DURACION_BLOQUE))) AS PROBABILIDAD_IMPACTO_POWER,
 sum(probabilidad_mupi_tile_sector) as prob_are_mupi

 
 from DATOS_TPT A inner  join datos_mupis_tiles_sectores_circuito B

 on A.SECTOR_COMPLETO=B.SECTOR_COMPLETO
 AND A.FECHA=B.FECHA 
 AND A.HORA=B.HORA


 GROUP BY ALL;

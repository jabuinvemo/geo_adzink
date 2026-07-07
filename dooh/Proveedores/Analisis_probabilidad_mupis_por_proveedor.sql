declare FECHA_TILES_STR STRING;
declare FECHA_MASTER_TOPOLOGY_STR STRING;
DECLARE LISTA_UBICACIONES  ARRAY<STRING> DEFAULT ['%'];
--DECLARE CAMPAIGN_STR STRING;
DECLARE OLA_STR STRING;
DECLARE FLAG_METRO BOOL DEFAULT false ;

 

SET FECHA_TILES_STR = (SELECT MAX(_TABLE_SUFFIX) FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.master_tiles_*`);

SET FECHA_MASTER_TOPOLOGY_STR = (select max(_table_suffix) from `mm-cdr-prod.00_SANDBOX_CEM_OSP.martes_topology_history_*` );


with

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
),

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
--- 9. Obtenemos los datos de los mupis digitales.
--- En DOOH el proveeodr es el grupo _ubicacion
-------------------------------------------------------


DATOS_MUPIS_TOTAL  AS (

  select * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_MAESTRO_MUPIS_DIGITAL_TOTAL_20260703` 

  where  
  
  (
    (NOT FLAG_METRO AND upper(tipo_ubicacion) NOT like '%SUBWAY%' )

    OR
  
    (FLAG_METRO AND upper(tipo_ubicacion) like '%SUBWAY%')
  )

  AND latitud_direccion  between -90 and 90 AND latitud_direccion is NOT null
),

-----------------------------

DATOS_MUPI_DIGITAL AS (

SELECT * EXCEPT(CIUDAD),  --CONCAT(CAST(latitud_direccion AS STRING), ", ", CAST(longitud_direccion AS STRING)) as coordenadas_looker_mupi,

TRANSLATE(
    CIUDAD, 
    'áéíóúÁÉÍÓÚäëïöüÄËÏÖÜ', -- Caracteres que quieres buscar
    'aeiouAEIOUaeiouAEIOU'  -- Caracteres por los que los quieres sustituir
  ) AS CIUDAD,
ST_GEOGPOINT(longitud_direccion, latitud_direccion) as coordenadas_mupi  FROM DATOS_MUPIS_TOTAL

where Disponible_PDOOH='SI' AND  latitud_direccion <1000

),


MUPIS_REGION AS (

SELECT * FROM DATOS_MUPI_DIGITAL A inner join `mm-new-business-reporting.ADVERTISING.PREFIJO_CP_PROVINCIA`  B

ON LEFT(A.CODIGO_POSTAL, 2)=B.PREFIJO_CP

--WHERE UPPER(B.PROVINCIA) IN ('MADRID','BARCELONA')
),


datos_ubicaciones_completo as (

SELECT PROVEEDOR AS GRUPO_UBICACION, * , FRAME_ID AS ID_UBICACION,

 ST_GEOGPOINT(longitud_direccion,latitud_direccion) AS coordenadas_ubicacion
 FROM MUPIS_REGION
),


--SELECT * FROM datos_ubicaciones_completo



/*

datos_ubicaciones_completo as (

SELECT PROVEEDOR AS GRUPO_UBICACION, * , FRAME_ID AS ID_UBICACION,

 ST_GEOGPOINT(longitud_direccion,latitud_direccion) AS coordenadas_ubicacion
 FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.MAESTRO_DOOH_MUPIS_FECHA` 

WHERE FECHA= (select max(fecha) from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.MAESTRO_DOOH_MUPIS_FECHA` )

AND  ES_DIGITAL='YES' AND  latitud_direccion <1000


),
*/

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
--- pero nos quedamos sólo ocn uno, como en las ubicaciones "normales"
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
tile_id,emplazamiento,sector_completo,longitude,latitude, sum(porcentaje_sector) as probabilidad_mupi_tile_sector

 from datos_tiles_sectores_ordenadas_grupo_ubicacion
 group by all)


select proveedor,    
APPROX_QUANTILES(prob, 100)[OFFSET(10)] AS p10,
    APPROX_QUANTILES(prob, 100)[OFFSET(25)] AS p25,
    APPROX_QUANTILES(prob, 100)[OFFSET(40)] AS p25,
    APPROX_QUANTILES(prob, 100)[OFFSET(50)] AS mediana,
    APPROX_QUANTILES(prob, 100)[OFFSET(75)] AS p75,
    APPROX_QUANTILES(prob, 100)[OFFSET(90)] AS p90,
    APPROX_QUANTILES(prob, 100)[OFFSET(95)] AS p95
from (
select proveedor,frame_id,direccion,sum(probabilidad_mupi_tile_sector) as prob FROM   maestro_mupis_sectores_probabilidad

group by all
) group by all

-------------------------------------------------
-- Distribucion  nuemro de playes pro proveedor
-------------------------------------------------
SELECT --fecha,hora
proveedor,count(distinct frame_id) as mupis ,sum(plays) as plays ,sum(imprrsions) as impresiones,

avg(plays),avg(imprrsions),

APPROX_QUANTILES(plays, 100)[OFFSET(10)] AS p10,
APPROX_QUANTILES(plays, 100)[OFFSET(25)] AS p25,
APPROX_QUANTILES(plays, 100)[OFFSET(40)] AS p40,
APPROX_QUANTILES(plays, 100)[OFFSET(50)] AS mediana,
APPROX_QUANTILES(plays, 100)[OFFSET(75)] AS p75,
APPROX_QUANTILES(plays, 100)[OFFSET(90)] AS p90,
APPROX_QUANTILES(plays, 100)[OFFSET(95)] AS p95
FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_REPORTE_CIERRE_CAMPAIGNS` 
WHERE CAMPAIGN='FANTA_WANTA'
group by all
order by 1 ,2

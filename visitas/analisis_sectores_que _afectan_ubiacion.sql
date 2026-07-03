WITH distancias AS (
      SELECT 
        u.id_ubicacion, u.direccion, u.longitud_direccion, u.latitud_direccion, e.*,
        ST_Distance(ST_GeogPoint(e.longitud, e.latitud), ST_GeogPoint(u.longitud_direccion, u.latitud_direccion)) AS distancia
      FROM `mm-new-business-reporting.ADVERTISING.COORDENADAS_EMPLAZAMIENTOS_INTERES_REPORTING` u
      CROSS JOIN (
          SELECT DISTINCT 
            emplazamiento AS id_emplazamiento, 
            municipio,
            longitude AS longitud, 
            latitude AS latitud
          FROM `mm-cdr-prod.00_SANDBOX_CEM_OSP.martes_topology_history_*` 
          WHERE --_table_suffix = FORMAT_DATE('%Y%m%d', CURRENT_DATE()-1)
            _table_suffix = (select max(_table_suffix) from `mm-cdr-prod.00_SANDBOX_CEM_OSP.martes_topology_history_*`)
            AND longitude IS NOT NULL 
            AND latitude IS NOT NULL        
          QUALIFY ROW_NUMBER() OVER (PARTITION BY id_emplazamiento ORDER BY longitud) = 1 
      ) e
      WHERE u.id_ubicacion LIKE '%TIENDA_MERCADONA_18%'  AND u.campaign LIKE'%SUNTORY%'
    ),

    EMPLAZAMIENTOS AS  (
    SELECT *
    FROM distancias
    QUALIFY ROW_NUMBER() OVER (PARTITION BY direccion ORDER BY distancia) = 1 
      OR distancia < 400
    ),


    DATOS_TPT AS ( SELECT EMPLAZAMIENTO, concat(emplazamiento,"-",sector) as sector_completo, COUNT(DISTINCT MSISDN) AS TELEFONOS,SUM(tiempototal) AS TIEMPO
     FROM  `mm-cdr-prod.00_SANDBOX_CEM_OSP.timepertechnology_hour` TPT

    WHERE DATE(aggregation_date)='2026-06-09' AND EMPLAZAMIENTO IN (SELECT DISTINCT ID_EMPLAZAMIENTO FROM EMPLAZAMIENTOS)
    GROUP BY ALL),
    
maestro_topologia_last as 
(select * from `mm-cdr-prod.00_SANDBOX_CEM_OSP.martes_topology_history_*` where _table_suffix=(select max(_table_suffix) from `mm-cdr-prod.00_SANDBOX_CEM_OSP.martes_topology_history_*` )
),


maestro_topologia_con_historico as
(select * from (
                select *,_table_suffix as fecha_master, row_number() over  (partition by cgi order by _table_suffix desc ) as row_number_cgi,_table_suffix as fecha from `mm-cdr-prod.00_SANDBOX_CEM_OSP.martes_topology_history_*`)
where row_number_cgi=1),
 
maestro_topologia_inicial as (
  select * from maestro_topologia_con_historico --maestro_topologia_con_historico -- maestro_topologia_last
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
(SELECT * FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.master_tile_to_cgi_*` WHERE _TABLE_SUFFIX=(SELECT MAX(_TABLE_SUFFIX) FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.master_tiles_*`)) A left join
maestro_topologia B
ON A.CGI=B.CGI
inner join (select   * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.master_tiles_*`  WHERE _TABLE_SUFFIX=(SELECT MAX(_TABLE_SUFFIX) FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.master_tiles_*`))  c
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

SELECT A.*,B.*,C.GEOMETRY,ST_GEOGPOINT(longitude,latitude ) AS coordenadas_emplazamiento,
direccion,ST_GeogPoint(longitud_direccion, latitud_direccion) as coordenadas_ubicacion
FROM datos_tiles_sectores a INNER JOIN DATOS_TPT b

ON a.sector_completo=b.sector_completo

inner join (select   * from `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.master_tiles_*`  WHERE _TABLE_SUFFIX=(SELECT MAX(_TABLE_SUFFIX) FROM `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.master_tiles_*`))  c

ON A.TILE_ID=C.TILE_ID
cross join (select direccion,longitud_direccion, latitud_direccion from distancias group by all ) d

--on a.id_ubicacion=d.id_ubicacion

  

  
with

antenas as (SELECT fecha,BRAND_DS,SEGMENT_DS,CUSTOMER_ID,PHONE_NM,ubicacion FROM `mm-new-business-reporting.ADVERTISING.POC_VISITAS_UBICACION_DETALLE_CLIENTES_FECHA_V5` 
                    WHERE POC LIKE '%SUNTORY%' 
),

sectores as (

SELECT fecha,BRAND_DS,SEGMENT_DS,CUSTOMER_ID,PHONE_NM,id_ubicacion
from
                    
`mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.VISITAS_UBICACION_GEO_TILES` 
where poc='SUNTORY_LARIOS-POMELO_JUN2026'
)

SELECT FECHA,ORIGEN,COUNT(*)

FROM (

select 

CASE WHEN A.BRAND_DS IS NULL THEN 'SECTORES'
WHEN B.BRAND_DS IS NULL THEN 'ANTENAS' ELSE 'AMBOS' END as ORIGEN,
coalesce (A.BRAND_DS,B.BRAND_DS) as BRAND_DS,
coalesce (A.SEGMENT_DS,B.SEGMENT_DS) AS SEGMENT_DS,
coalesce (A.CUSTOMER_ID,B.CUSTOMER_ID) AS CUSTOMER_ID,
coalesce (A.PHONE_NM,B.PHONE_NM) AS PHONE_NM,
coalesce (A.FECHA,B.FECHA) AS FECHA,
coalesce (A.UBICACION,B.ID_UBICACION) AS ID_UBICACION

from antenas A FULL OUTER  join sectores B

ON A.BRAND_DS=B.BRAND_DS
AND A.SEGMENT_DS=B.SEGMENT_DS
AND A.CUSTOMER_ID=B.CUSTOMER_ID
AND A.PHONE_NM=B.PHONE_NM
AND A.FECHA=B.FECHA
AND A.UBICACION=B.ID_UBICACION

)

GROUP BY ALL

-------------------------------------------

select poc,grupo_ubicacion,periodo,max(fecha),min(fecha),

count(distinct id_ubicacion),count(distinct fecha),
count(*),count(distinct msisdn) AS telefonos,
count(*)/count(distinct id_ubicacion)/count(distinct fecha),

min(hora_minima),max(hora_maxima),min(tiempo_total_ok_dia),max(tiempo_total_ok_dia)

 from 
`mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.VISITAS_UBICACION_GEO_TILES` 
group by all
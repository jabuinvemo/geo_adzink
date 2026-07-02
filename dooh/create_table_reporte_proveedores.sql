CREATE EXTERNAL TABLE `mo-advertising-sta.ADVERTISING_ANALISIS_ADHOC.DOOH_REPORTE_CIERRE_CAMPAIGNS`

(CAMPAIGN	STRING,	
proveedor	STRING,	
fecha 	date,	
hora	int64,	
frame_id	STRING,	
plays	int64,	
imprrsions	float64,	
spend float64)


OPTIONS (
  format = 'GOOGLE_SHEETS',
  uris = ['https://docs.google.com/spreadsheets/d/1MTpv7kSD2Oc2DnA7T4kIZsdrDtDlenQ03K5Fg8amHCI/edit?usp=drive_link'],
  skip_leading_rows = 1             -- Para saltarse la fila de los encabezados
);
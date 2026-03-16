SELECT 
id_fact, id_documento, fecha_rm, fecha_doc, periodo, anio, mes, fecha_ts_creacion, fecha_ts_aprobacion, usuario_creacion, id_tiempo, id_co, id_prefijo_documento, consec_documento, id_cond_pago, id_cod_cliente, id_cod_vendedor, id_cod_item, id_plan, id_marca, id_cod_bodega, id_unidad_medida, id_lista_precio, cantidad, peso, vlr_costo_prom_uni, vlr_costo_prom, precio_uni_lista, vlr_bruto, tasa, vlr_dscto_linea, vlr_precio_venta_uni, vlr_subtotal, vlr_neto, utilidad, margen
	FROM public.fact_ventas
	where
	id_co = '016' and 
	id_prefijo_documento = 'NCE' and
	consec_documento = 5094
	limit 10

--------------Eliminar documentos----------------
delete
--SELECT *
from
 public.fact_ventas
	where
	id_co = '016' and 
	id_prefijo_documento = 'NCE' and
	consec_documento = 5241

-----------Eliminar periodos--------------------

delete
from fact_ventas
where periodo = 202601

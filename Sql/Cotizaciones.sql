select top 10000
ct.f430_id_fecha,
YEAR(ct.f430_id_fecha) as anio,
MONTH(ct.f430_id_fecha) as mes,
co.f285_id as id_co ,
ct.f430_id_tipo_docto as id_prefijo, 
ct.f430_consec_docto as consecutivo,
cl.f200_nit as id_cod_cliente,
vd.f200_nit as id_cod_vendedor,
ct.f430_ind_estado as ind_estado, 
ct.f430_ts,
ct.f430_fecha_ts_creacion,
ct.f430_fecha_ts_aprobacion,
sum(ctm.f431_vlr_bruto) as vlr_bruto,
sum(ctm.f431_vlr_dscto_linea) as vlsr_dscto_linea,
sum(ctm.f431_vlr_bruto)- sum(ctm.f431_vlr_dscto_linea) as vlr_suptotal,
sum(ctm.f431_vlr_imp) as vlr_imp,
sum(ctm.f431_vlr_neto) as vlr_neto
from t430_cm_pv_docto ct 
inner join t285_co_centro_op co on ct.f430_id_co = co.f285_id and ct.f430_id_cia = co.f285_id_cia
inner join t200_mm_terceros cl on cl.f200_rowid = ct.f430_rowid_tercero_fact and cl.f200_id_cia = ct.f430_id_cia
inner join t200_mm_terceros vd on vd.f200_rowid = ct.f430_rowid_tercero_vendedor and vd.f200_id_cia = ct.f430_id_cia
left join t431_cm_pv_movto as ctm on ctm.f431_rowid_pv_docto = ct.f430_rowid
where ct.f430_id_cia = 1
and  ct.f430_id_clase_docto = 501 --501 COT, 502 PV
and ct.f430_ts >  CAST('2019-01-01 00:00:00' AS DATE) -- este campo, se actualiza cada vez que la cotizacion es actualizada en el sistema.
--and ct.f430_ind_estado = 1 --estado: 0 elbaoracion, 1 aprobado,  2 pedido "Facturada", 5 perdida, 9 anulados
and co.f285_id = '001'

group by-- ct.f430_ts,
ct.f430_id_fecha,
co.f285_id,
ct.f430_id_tipo_docto, 
ct.f430_consec_docto,
cl.f200_nit,
vd.f200_nit,
ct.f430_ind_estado,
ct.f430_ts,
ct.f430_fecha_ts_creacion,
ct.f430_fecha_ts_aprobacion

order by ct.f430_id_fecha, ct.f430_consec_docto
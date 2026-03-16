

--MOVIMIENTO DE VENTAS
use UnoEE;
select 
doc.f350_rowid id_documento,
mov.f470_id_fecha fecha,
doc.f350_fecha_ts_creacion fecha_ts_creacion,
doc.f350_fecha_ts_aprobacion fecha_ts_aprobacion,
doc.f350_usuario_creacion usuario_creacion,
doc.f350_id_co id_co,
co.f285_descripcion descripcion_co,
doc.f350_id_tipo_docto id_prefijo_documento,
doc.f350_consec_docto consec_documento, --Doc factura o nota credito
docf.f461_id_cond_pago id_cond_pago,
--doc.f350_rowid_tercero 'cliente',
ter.f200_nit id_cod_cliente,
ter.f200_razon_social descripcion_cliente,
--mov.f470_rowid_tercero_vend,
ven.f200_nit id_cod_vendedor,
ven.f200_razon_social descripcion_vendedor,
mov.f470_rowid_item_ext id_cod_item,
i.f120_referencia ref_item,
i.f120_descripcion descripcion_item,
bg.f150_id id_cod_bodega,
bg.f150_descripcion descripcion_bodega, 
mov.f470_id_unidad_medida id_unidad_medida,
--mov.f470_cant_1,
--MOV.f470_precio_uni,-- de lista
--MOV.f470_vlr_bruto,
--MOV.f470_vlr_dscto_linea,
--FLOOR((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea)/ NULLIF(mov.f470_cant_1, 0)) precio_venta_uni,
--(MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea) precio_venta_total,
--mov.f470_costo_prom_uni,
mov.f470_id_lista_precio id_lista_precio,
--descu.f471_tasa,
--descu.f471_vlr_uni,
--descu.f471_vlr_tot,
--MOV.f470_vlr_neto,
--MOV.f470_id_motivo,
--Validacion de valores en las notas credito, se pasan a negativos ya que desminuyen la venta


CASE WHEN f470_id_motivo in('47', '53') --47 nota dev, 53 nota de mayor valor
 THEN MOV.f470_cant_1 * -1 ELSE MOV.f470_cant_1 END AS cantidad,

 CASE WHEN f470_id_motivo in('47', '53') --47 nota dev, 53 nota de mayor valor
 THEN mov.f470_costo_prom_uni * -1 ELSE mov.f470_costo_prom_uni END AS vlr_costo_prom_uni,

  CASE WHEN f470_id_motivo in('47', '53') --47 nota dev, 53 nota de mayor valor
 THEN MOV.f470_precio_uni * -1 ELSE MOV.f470_precio_uni END AS precio_uni_lista,

CASE WHEN f470_id_motivo in('47', '53') --47 nota dev, 53 nota de mayor valor
 THEN MOV.f470_vlr_bruto * -1 ELSE MOV.f470_vlr_bruto END AS vlr_bruto,

CASE WHEN f470_id_motivo in('47', '53') --47 nota dev, 53 nota de mayor valor
 THEN descu.f471_tasa * -1 ELSE descu.f471_tasa END AS tasa,

 CASE WHEN f470_id_motivo in('47', '53') --47 nota dev, 53 nota de mayor valor
 THEN MOV.f470_vlr_dscto_linea * -1 ELSE MOV.f470_vlr_dscto_linea END AS vlr_dscto_linea,

 CASE WHEN f470_id_motivo in('47', '53') --47 nota dev, 53 nota de mayor valor
 THEN FLOOR((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea)/ NULLIF(mov.f470_cant_1, 0)) * -1 ELSE FLOOR((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea)/ NULLIF(mov.f470_cant_1, 0)) END AS vlr_precio_venta_uni,
 
CASE WHEN f470_id_motivo in('47', '53') --47 nota dev, 53 nota de mayor valor
 THEN (MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea)* -1 ELSE (MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea) END AS vlr_subtotal,

CASE WHEN f470_id_motivo in('47', '53') --47 nota dev, 53 nota de mayor valor
 THEN MOV.f470_vlr_neto * -1 ELSE MOV.f470_vlr_neto END AS vlr_neto,

 CASE WHEN f470_id_motivo in('47', '53') --47 nota dev, 53 nota de mayor valor
 THEN ((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea) -  ( mov.f470_costo_prom_uni * MOV.f470_cant_1)) * -1 ELSE ((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea) -  ( mov.f470_costo_prom_uni * MOV.f470_cant_1)) END AS utilidad,

 --((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea) -  ( mov.f470_costo_prom_uni * MOV.f470_cant_1)) utilidad,

 ((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea) -  ( mov.f470_costo_prom_uni * MOV.f470_cant_1)) / nullif((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea ), 0) * 100 margen

from
t470_cm_movto_invent as mov 
left join t120_mc_items as i on mov.f470_rowid_item_ext = i.f120_id and i.f120_id_cia = mov.f470_id_cia
left join t150_mc_bodegas as bg on mov.f470_rowid_bodega = bg.f150_rowid and bg.f150_id_cia = mov.f470_id_cia
left join t350_co_docto_contable as doc on mov.f470_rowid_docto_fact = doc.f350_rowid 
left join t285_co_centro_op as co on co.f285_id = doc.f350_id_co and co.f285_id_cia = doc.f350_id_cia
left join t471_cm_movto_invent_dscto as descu on descu.f471_rowid_movto_inv = mov.f470_rowid and descu.f471_id_cia = mov.f470_id_cia
left join t461_cm_docto_factura_venta as docf on docf.f461_rowid_docto = doc.f350_rowid and docf.f461_id_cia = doc.f350_id_cia
left join t200_mm_terceros as ter on ter.f200_rowid = doc.f350_rowid_tercero and ter.f200_id_cia = doc.f350_id_cia
left join t200_mm_terceros as ven on mov.f470_rowid_tercero_vend = ven.f200_rowid and ven.f200_id_cia = mov.f470_id_cia
where
doc.f350_id_cia = 1
AND doc.f350_id_tipo_docto in ('FE', 'NCE', 'PF', 'NCC') --tipo factura o nota: FE, PF, NCE, NCC
AND doc.f350_ind_estado = 1 --aprobado
--doc.f350_id_co = 016 and --Codigo agencia
--doc.f350_consec_docto = 37029
--AND doc.f350_id_periodo between  '202306' and '202506'
--and f470_id_motivo in('47', '53')

AND mov.f470_id_fecha  = CAST('2024-01-02 00:00:00' AS DATE)


order by 1

;

---presupuesto


select 
	ppt.f491_rowid as rowid,
	ppt.f491_id_periodo as periodo,
	SUBSTRING(cast(ppt.f491_id_periodo as varchar), 1,4) as anio,
	SUBSTRING(cast(ppt.f491_id_periodo as varchar), 5,2) as mes,
	ppt.f491_id_co as id_cod_co,
	vd.f200_nit as id_cod_vendedor,
	--vd.f200_razon_social as descripcion_vendedor,
	(ppt.f491_valor * 1000) Presupuesto

  from 
		 t491_cm_plan_ppto_detalle as ppt
		 inner join t200_mm_terceros as vd on ppt.f491_rowid_terc_vendedor = vd.f200_rowid  
  where 
	vd.f200_id_cia =1
	
   


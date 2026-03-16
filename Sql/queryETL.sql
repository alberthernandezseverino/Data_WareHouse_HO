
declare @ultimafecha as date;
set @ultimafecha = '2019-01-01';
SELECT --TOP 10000
	

    doc.f350_rowid AS id_documento,
    mov.f470_id_fecha AS fecha_rm,
	doc.f350_fecha AS fecha_doc,
	doc.f350_id_periodo as periodo,
	year(doc.f350_fecha) as anio,
	month(doc.f350_fecha) as mes,
    doc.f350_fecha_ts_creacion AS fecha_ts_creacion,
    doc.f350_fecha_ts_aprobacion AS fecha_ts_aprobacion,
    doc.f350_usuario_creacion AS usuario_creacion,
    mov.f470_id_co_movto AS id_co,
    co.f285_descripcion AS descripcion_co,
    doc.f350_id_tipo_docto AS id_prefijo_documento,
    doc.f350_consec_docto AS consec_documento,
    docf.f461_id_cond_pago AS id_cond_pago,
    ter.f200_nit AS id_cod_cliente,
    ter.f200_razon_social AS descripcion_cliente,
    ven.f200_nit AS id_cod_vendedor,
    ven.f200_razon_social AS descripcion_vendedor,
    mov.f470_rowid_item_ext AS id_cod_item,
    i.f120_referencia AS ref_item,
    i.f120_descripcion AS descripcion_item,
	i_plan.f125_id_criterio_mayor id_plan, 
	d_plan.f106_descripcion descripcion_plan,
	isnull(marca.f106_id, 'N/A' ) id_marca,
	marca.f106_descripcion descripcion_marca,
    bg.f150_id AS id_cod_bodega,
    bg.f150_descripcion AS descripcion_bodega, 
    mov.f470_id_unidad_medida AS id_unidad_medida,
	f470_id_motivo,
    mov.f470_id_lista_precio AS id_lista_precio,
	CASE WHEN f470_id_motivo in('47', '53') THEN (peso.f122_peso * MOV.f470_cant_1) * -1 ELSE (peso.f122_peso * MOV.f470_cant_1)END AS peso,
    CASE WHEN f470_id_motivo in('47', '53') THEN MOV.f470_cant_1 * -1 ELSE MOV.f470_cant_1 END AS cantidad,
    CASE WHEN f470_id_motivo in('47', '53') THEN mov.f470_costo_prom_uni * -1 ELSE mov.f470_costo_prom_uni END AS vlr_costo_prom_uni,
	CASE WHEN f470_id_motivo in('47', '53') THEN (mov.f470_costo_prom_tot) * -1 ELSE (mov.f470_costo_prom_tot) END AS vlr_costo_prom,
    CASE WHEN f470_id_motivo in('47', '53') THEN mov.f470_precio_uni * -1 ELSE mov.f470_precio_uni END AS precio_uni_lista,
    CASE WHEN f470_id_motivo in('47', '53') THEN MOV.f470_vlr_bruto * -1 ELSE MOV.f470_vlr_bruto END AS vlr_bruto,
    --CASE WHEN f470_id_motivo in('47', '53') THEN descu.f471_tasa * -1 ELSE descu.f471_tasa END AS tasa,
	--(MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea) / nullif(MOV.f470_vlr_dscto_linea,0 ) tasa,
	(nullif(MOV.f470_vlr_dscto_linea,0 )/MOV.f470_vlr_bruto) * 100 tasa,
    CASE WHEN f470_id_motivo in('47', '53') THEN MOV.f470_vlr_dscto_linea * -1 ELSE MOV.f470_vlr_dscto_linea END AS vlr_dscto_linea,
    CASE WHEN f470_id_motivo in('47', '53') 
        THEN FLOOR((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea)/ NULLIF(mov.f470_cant_1, 0)) * -1 
        ELSE FLOOR((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea)/ NULLIF(mov.f470_cant_1, 0)) END AS vlr_precio_venta_uni,
    CASE WHEN f470_id_motivo in('47', '53') 
        THEN (MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea)* -1 
        ELSE (MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea) END AS vlr_subtotal,
    CASE WHEN f470_id_motivo in('47', '53') THEN MOV.f470_vlr_neto * -1 ELSE MOV.f470_vlr_neto END AS vlr_neto,
    CASE WHEN f470_id_motivo in('47', '53') 
        THEN ((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea) -  mov.f470_costo_prom_tot) * -1 
        ELSE ((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea) -  mov.f470_costo_prom_tot) END AS utilidad,
    ((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea) -  mov.f470_costo_prom_tot) / 
     NULLIF((MOV.f470_vlr_bruto - MOV.f470_vlr_dscto_linea), 0) * 100 AS margen
FROM t470_cm_movto_invent as mov 
LEFT JOIN t120_mc_items as i on mov.f470_rowid_item_ext = i.f120_id and i.f120_id_cia = mov.f470_id_cia
LEFT JOIN t150_mc_bodegas as bg on mov.f470_rowid_bodega = bg.f150_rowid and bg.f150_id_cia = mov.f470_id_cia
LEFT JOIN t350_co_docto_contable as doc on mov.f470_rowid_docto_fact = doc.f350_rowid 
LEFT JOIN t285_co_centro_op as co on co.f285_id = doc.f350_id_co and co.f285_id_cia = doc.f350_id_cia
LEFT JOIN t461_cm_docto_factura_venta as docf on docf.f461_rowid_docto = doc.f350_rowid and docf.f461_id_cia = doc.f350_id_cia
LEFT JOIN t200_mm_terceros as ter on ter.f200_rowid = doc.f350_rowid_tercero and ter.f200_id_cia = doc.f350_id_cia
LEFT JOIN t200_mm_terceros as ven on mov.f470_rowid_tercero_vend = ven.f200_rowid and ven.f200_id_cia = mov.f470_id_cia
---criterios de plan
LEFT JOIN t125_mc_items_criterios as i_plan on i_plan.f125_rowid_item = mov.f470_rowid_item_ext  and i_plan.f125_id_cia = mov.f470_id_cia and i_plan.f125_id_plan = '090' and i_plan.f125_id_criterio_mayor not in('N/A')
LEFT JOIN t106_mc_criterios_item_mayores AS d_plan on d_plan.f106_id_plan = i_plan.f125_id_plan and d_plan.f106_id_cia = i_plan.f125_id_cia and d_plan.f106_id = i_plan.f125_id_criterio_mayor
---peso
LEFT JOIN t122_mc_items_unidades AS peso on peso.f122_rowid_item = mov.f470_rowid_item_ext and peso.f122_id_unidad = mov.f470_id_unidad_medida and peso.f122_id_cia = mov.f470_id_cia
---citerios de marca
LEFT JOIN t125_mc_items_criterios as plan_marca on plan_marca.f125_rowid_item = mov.f470_rowid_item_ext  and plan_marca.f125_id_cia = mov.f470_id_cia and plan_marca.f125_id_plan = '001' and i_plan.f125_id_criterio_mayor not in('N/A')
LEFT JOIN t106_mc_criterios_item_mayores AS marca on marca.f106_id_plan = plan_marca.f125_id_plan and marca.f106_id_cia = plan_marca.f125_id_cia and marca.f106_id = plan_marca.f125_id_criterio_mayor

WHERE
    doc.f350_id_cia = 1
    AND doc.f350_id_tipo_docto in ('FE','FV', 'FC', 'FM', 'NCE', 'PF', 'NCC')
    AND doc.f350_ind_estado = 1
	--and doc.f350_id_co = '001'
    --AND cast(doc.f350_fecha_ts_aprobacion AS DATE) = ? --carga incial
    --AND doc.f350_fecha_ts_aprobacion > cast('2021-01-16 08:49:52.237' as DATE)  --craga incremental
	--AND cast(doc.f350_fecha as date) > '2024-07-03'  --craga incremental

	and CAST(doc.f350_fecha_ts_aprobacion AS DATE) BETWEEN CAST(@ultimafecha AS DATE) AND CAST(DATEADD(DAY, 10, @ultimafecha) AS DATE)--incrementando por dias



	order by doc.f350_fecha_ts_aprobacion asc 





	
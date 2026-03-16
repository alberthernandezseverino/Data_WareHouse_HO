
select 
	mv.v470_id_periodo as Periodo,
	mv.v470_id_co_movto as CO,
	vd.f200_nit as NIT,
	vd.f200_razon_social as Asesor,
	--convert(float, ppt.f491_valor * 1000)  as Presupuesto,
	format(ppt.f491_valor * 1000,'#,###')  Presupuesto,
	format(sum(mv.v470_vlr_subtotal),'#,###')  Vendido,
	--sum(mv.v470_costo_prom_tot) as Costo,
	--sum(mv.v470_vlr_dscto_linea) as Descuento,
	format(sum(mv.v470_utilidad_prom),'#,###') as Utilidad,
   -- sum(mv.v470_utilidad_prom) / sum(mv.v470_vlr_subtotal) * 100 as Margen,
   format(sum(mv.v470_utilidad_prom) / iif(sum(mv.v470_vlr_subtotal)>0, sum(mv.v470_vlr_subtotal), 1 )*100, '##.00')  as Margen,
	format((sum(mv.v470_vlr_subtotal) / (ppt.f491_valor * 1000))*100 , '##.00') as Ppto_ejecutado
  from t461_cm_docto_factura_venta as fac
	inner join v470_ventas as mv on fac.f461_rowid_docto = mv.v470_rowid_docto_fact
	inner join t200_mm_terceros as vd on vd.f200_rowid = fac.f461_rowid_tercero_vendedor
	right join t491_cm_plan_ppto_detalle as ppt on ppt.f491_id_co = mv.v470_id_co_movto and ppt.f491_id_cia = vd.f200_id_cia 
	and ppt.f491_rowid_terc_vendedor = vd.f200_rowid  
	and ppt.f491_id_periodo = mv.v470_id_periodo
	--and ppt.f491_id_plan_ppto = 007 
  where 
	fac.f461_id_cia = 1 and
	vd.f200_id_cia =1 and
	mv.v470_id_cia =1 and
	mv.v470_ind_estado_cm = 5 and
	vd.f200_nit <> '900448470' and --nit hierros de occidente
	mv.v470_id_motivo in(41, 42, 47, 53) and --41 ventas, 42 otros ingresos, 47 dev en ventas, 53 mayor valor 
	mv.v470_id_periodo between '202301' and '202412'
   

	group by 
		mv.v470_id_periodo,
		mv.v470_id_co_movto,
		vd.f200_nit,
		vd.f200_razon_social,
		ppt.f491_valor


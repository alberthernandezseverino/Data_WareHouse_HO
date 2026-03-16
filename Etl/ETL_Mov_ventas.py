#!/usr/bin/env python3
"""
ETL incremental desde SQL Server -> PostgreSQL
- Control incremental por fecha_ts_aprobacion (timestamp)
- Upsert en dimensiones (ON CONFLICT DO UPDATE)
- Inserción en fact_ventas evitando duplicados por (id_documento, id_cod_item, fecha_ts_aprobacion)
- Nuevas dimensiones: plan, marca
- Nuevos campos: fecha_rm, fecha_doc, peso
"""

import os
from datetime import datetime
import pandas as pd
import pyodbc
from sqlalchemy import create_engine, text
from sqlalchemy.engine import Engine
from sqlalchemy.exc import SQLAlchemyError

# ---------------------------
# CONFIGURACIÓN:
# ---------------------------
SQLSERVER_DSN = None
SQLSERVER_CONN_STR = (
    "DRIVER={ODBC Driver 13 for SQL Server};"
    "SERVER=SOCRATES;"
    "DATABASE=UnoEE;"
    "UID=sa;"
    "PWD=Sa123456"
)
PG_CONN_URL = "postgresql+psycopg2://etl_user:3tl_us3r@localhost:5432/dw_ho"
BATCH_SIZE = 10000

def get_sqlserver_conn():
    return pyodbc.connect(f"DSN={SQLSERVER_DSN};UID=TU_USUARIO;PWD=TU_CLAVE") if SQLSERVER_DSN else pyodbc.connect(SQLSERVER_CONN_STR)

def get_pg_engine() -> Engine:
    return create_engine(PG_CONN_URL, pool_pre_ping=True)

def chunked_iterable(iterable, size):
    for i in range(0, len(iterable), size):
        yield iterable[i:i+size]

# ---------------------------
# QUERY FUENTE (actualizado)
# ---------------------------
SQL_SELECT = """
declare @ultimafecha as date;
set @ultimafecha = ?;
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
LEFT JOIN t120_mc_items as i on mov.f470_rowid_item_ext = i.f120_rowid and i.f120_id_cia = mov.f470_id_cia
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
    AND doc.f350_id_tipo_docto in ('FE', 'FV', 'FM', 'FC', 'NCE', 'PF', 'NCC')
    AND doc.f350_ind_estado = 1
	--and doc.f350_id_co = '001'
    --AND doc.f350_fecha_ts_aprobacion > ?  --craga incremental
    and CAST(doc.f350_fecha_ts_aprobacion AS DATE) BETWEEN CAST(@ultimafecha AS DATE) AND CAST(DATEADD(DAY, 10, @ultimafecha) AS DATE)--incrementando por dias, solo para carga inicial
    
    
	order by doc.f350_fecha_ts_aprobacion asc 
"""

def upsert_table_from_df(conn, table, pk, columns, df_source):
    cols = columns[:]
    non_pk = [c for c in cols if c != pk]
    insert_cols = ", ".join(cols)
    params = ", ".join(f":{c}" for c in cols)
    update_sql = ", ".join(f"{c}=EXCLUDED.{c}" for c in non_pk) if non_pk else "DO NOTHING"
    stmt = text(f"INSERT INTO {table} ({insert_cols}) VALUES ({params}) ON CONFLICT ({pk}) DO UPDATE SET {update_sql}")
    df_sub = df_source[cols].drop_duplicates(subset=[pk])
    for chunk in chunked_iterable(df_sub.to_dict(orient='records'), BATCH_SIZE):
        conn.execute(stmt, chunk)

def main():
    print(f"[{datetime.now()}] Iniciando ETL incremental ventas...")
    sql_conn = get_sqlserver_conn()
    pg_engine = get_pg_engine()
    try:
        with pg_engine.connect() as conn:
            ultima_fecha = conn.execute(text("SELECT MAX(fecha_ts_aprobacion) FROM fact_ventas")).scalar() or datetime(2018,12,31)
        print(f"[{datetime.now()}] Última fecha cargada: {ultima_fecha}")

        df = pd.read_sql(SQL_SELECT, sql_conn, params=[ultima_fecha])
        if df.empty:
            print(f"[{datetime.now()}] No hay nuevos registros. Fin.")
            return

        df['fecha_ts_aprobacion'] = pd.to_datetime(df['fecha_ts_aprobacion'], errors='coerce')
        df['fecha_rm'] = pd.to_datetime(df['fecha_rm'], errors='coerce')
        df['fecha_doc'] = pd.to_datetime(df['fecha_doc'], errors='coerce')
        df['fecha_ts_redondeada'] = df['fecha_ts_aprobacion'].dt.floor('H')

        for col in ['descripcion_cliente', 'descripcion_vendedor', 'ref_item', 'descripcion_item',
                    'descripcion_bodega', 'descripcion_co', 'usuario_creacion',
                    'descripcion_plan', 'descripcion_marca']:
            if col in df.columns:
                df[col] = df[col].fillna('')

        print(f"[{datetime.now()}] Asegurando dim_tiempo...")
        horas = df['fecha_ts_redondeada'].dropna().unique()
        with pg_engine.begin() as conn:
            existing = pd.read_sql(
                text("SELECT fecha_ts FROM dim_tiempo WHERE fecha_ts = ANY(:vals)"),
                conn, params={"vals": list(horas)}) if len(horas)>0 else pd.DataFrame()
            exist_set = set(pd.to_datetime(existing['fecha_ts'])) if not existing.empty else set()
            to_insert = [pd.to_datetime(h) for h in horas if pd.to_datetime(h) not in exist_set]
            if to_insert:
                insert_stmt = text("""
                INSERT INTO dim_tiempo (fecha_ts, fecha, anio, mes, nombre_mes, dia, dia_semana,
                                       nombre_dia_semana, trimestre, semana_anio, hora, franja_horaria)
                VALUES (:fecha_ts, :fecha, :anio, :mes, :nombre_mes, :dia, :dia_semana,
                        :nombre_dia_semana, :trimestre, :semana_anio, :hora, :franja_horaria)
                ON CONFLICT (fecha_ts) DO NOTHING
                """)
                rows = []
                for ts in to_insert:
                    rows.append({
                        "fecha_ts": ts,
                        "fecha": ts.date(),
                        "anio": ts.year,
                        "mes": ts.month,
                        "nombre_mes": ts.strftime('%B'),
                        "dia": ts.day,
                        "dia_semana": ts.dayofweek,
                        "nombre_dia_semana": ts.strftime('%A'),
                        "trimestre": (ts.month-1)//3 + 1,
                        "semana_anio": ts.isocalendar()[1],
                        "hora": ts.hour,
                        "franja_horaria": ("Mañana" if 6<=ts.hour<=11 else "Tarde" if 12<=ts.hour<=17 else "Noche")
                    })
                conn.execute(insert_stmt, rows)

        dim_tiempo_df = pd.read_sql(text("SELECT id_tiempo, fecha_ts FROM dim_tiempo"), pg_engine)
        dim_tiempo_df['fecha_ts'] = pd.to_datetime(dim_tiempo_df['fecha_ts'])

        print(f"[{datetime.now()}] Upsert dimensiones...")
        with pg_engine.begin() as conn:
            for table, pk, cols in [
                ('dim_cliente', 'id_cod_cliente', ['id_cod_cliente','descripcion_cliente']),
                ('dim_vendedor', 'id_cod_vendedor', ['id_cod_vendedor','descripcion_vendedor']),
                ##('dim_item', 'id_cod_item', ['id_cod_item','ref_item','descripcion_item']),
                ##('dim_bodega', 'id_cod_bodega', ['id_cod_bodega','descripcion_bodega']),
                ##('dim_co', 'id_co', ['id_co','descripcion_co']),
                ('dim_plan', 'id_plan', ['id_plan','descripcion_plan']),
                ('dim_marca', 'id_marca', ['id_marca','descripcion_marca']),
                ('dim_documento', 'id_documento', ['id_documento','fecha_ts_creacion','fecha_ts_aprobacion',
                                                  'usuario_creacion','id_prefijo_documento',
                                                  'consec_documento','id_cond_pago'])
            ]:
                if set(cols).issubset(df.columns):
                    upsert_table_from_df(conn, table, pk, cols, df)

        print(f"[{datetime.now()}] Preparando hechos...")
        df = df.merge(dim_tiempo_df.rename(columns={'fecha_ts':'fecha_ts_dim'}), how='left',
                      left_on='fecha_ts_redondeada', right_on='fecha_ts_dim')
        if df['id_tiempo'].isnull().any():
            raise RuntimeError(f"Faltan id_tiempo para horas: {df[df['id_tiempo'].isnull()]['fecha_ts_redondeada'].unique()}")

        with pg_engine.connect() as conn:
            existing = pd.read_sql(
                text("SELECT id_documento, id_cod_item, fecha_ts_aprobacion FROM fact_ventas WHERE fecha_ts_aprobacion BETWEEN :min_ts AND :max_ts"),
                conn, params={"min_ts": df['fecha_ts_aprobacion'].min(), "max_ts": df['fecha_ts_aprobacion'].max()}
            )
        existing_keys = set(zip(existing['id_documento'], existing['id_cod_item'], pd.to_datetime(existing['fecha_ts_aprobacion']))) if not existing.empty else set()

        fact_columns = [
            'id_documento', 'fecha_rm', 'fecha_doc', 'periodo', 'anio', 'mes', 'fecha', 'fecha_ts_creacion',
            'fecha_ts_aprobacion', 'usuario_creacion', 'id_co', 'id_prefijo_documento',
            'consec_documento', 'id_cond_pago', 'id_cod_cliente', 'id_cod_vendedor',
            'id_cod_item', 'id_plan', 'id_marca', 'id_cod_bodega', 'id_unidad_medida',
            'id_lista_precio', 'peso', 'cantidad', 'vlr_costo_prom_uni', 'vlr_costo_prom',
            'precio_uni_lista', 'vlr_bruto', 'tasa', 'vlr_dscto_linea',
            'vlr_precio_venta_uni', 'vlr_subtotal', 'vlr_neto', 'utilidad', 'margen',
            'id_tiempo'
        ]
        df_fact = df[[c for c in fact_columns if c in df.columns]].copy()

        df_fact['is_dup'] = df_fact.apply(lambda r: (r['id_documento'], r['id_cod_item'], pd.to_datetime(r['fecha_ts_aprobacion'])) in existing_keys, axis=1)
        df_to_insert = df_fact[~df_fact['is_dup']].drop(columns=['is_dup'])

        if df_to_insert.empty:
            print(f"[{datetime.now()}] Sin registros nuevos después de filtro. Fin.")
            return

        print(f"[{datetime.now()}] Insertando {len(df_to_insert)} registros...")
        insert_cols = df_to_insert.columns.tolist()
        insert_sql = f"INSERT INTO fact_ventas ({', '.join(insert_cols)}) VALUES ({', '.join(':'+c for c in insert_cols)})"
        stmt = text(insert_sql)
        records = df_to_insert.to_dict(orient='records')
        with pg_engine.begin() as conn:
            for chunk in chunked_iterable(records, BATCH_SIZE):
                conn.execute(stmt, chunk)

        print(f"[{datetime.now()}] Carga completada. Registros insertados: {len(df_to_insert)}")

    except SQLAlchemyError as e:
        print(f"[{datetime.now()}] Error en DB: {str(e)}")
        raise
    except Exception as ex:
        print(f"[{datetime.now()}] Error: {str(ex)}")
        raise
    finally:
        try: sql_conn.close()
        except: pass

if __name__ == "__main__":
    main()

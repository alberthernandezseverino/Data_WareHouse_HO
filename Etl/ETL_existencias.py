import pyodbc
import psycopg2
from psycopg2 import sql
from datetime import datetime, timedelta

# --- CONFIGURACIÓN DE CONEXIONES ---
# Reemplaza con tus propios datos de conexión

# Conexión a SQL Server (Origen)
SQL_SERVER_CONFIG = {
    'server': 'SOCRATES',
    'database': 'UnoEE',
    'username': 'sa',
    'password': 'Sa123456',
    'driver': '{ODBC Driver 13 for SQL Server}', # Asegúrate de tener el driver correcto
}

# Conexión a PostgreSQL (Destino)
POSTGRES_CONFIG = {
    'dbname': 'dw_ho',
    'user': 'etl_user',
    'password': '3tl_us3r',
    'host': 'localhost',
    'port': '5432',
}

# Nombre de la tabla de destino en PostgreSQL
DESTINATION_TABLE = 'fact_saldos_existencias'

def get_next_period_to_process(pg_cursor):
    """
    Determina el siguiente período (YYYYMM) a procesar basándose en el último
    registro de la tabla de destino.
    """
    try:
        # Comprueba si la tabla existe y, si no, la crea con la nueva columna.
        pg_cursor.execute(f"""
        CREATE TABLE IF NOT EXISTS {DESTINATION_TABLE} (
            periodo INTEGER,
            anio INTEGER,
            mes INTEGER,
            id_cod_co VARCHAR(50),
            id_cod_bodega VARCHAR(50),
            id_cod_item VARCHAR(50),
            id_plan VARCHAR(50),
            id_marca VARCHAR(50),
            valor_compra NUMERIC(18, 2),
            cant_compra INTEGER,
            cant_fin INTEGER,
            costo_fin NUMERIC(18, 2),
            PRIMARY KEY(periodo, id_cod_co, id_cod_bodega, id_cod_item) -- Clave primaria compuesta
        );
        """)
        pg_cursor.connection.commit() # Commit para asegurar que la tabla se cree antes de la consulta
        
        # Obtiene el último período cargado
        pg_cursor.execute(f"SELECT MAX(periodo) FROM {DESTINATION_TABLE}")
        last_period = pg_cursor.fetchone()[0]

        today = datetime.today()
        current_period_val = today.year * 100 + today.month

        if last_period is None:
            # Si no hay datos, se podría empezar desde un período fijo
            # o calcular el mes anterior al actual.
            # Aquí empezamos por el período de la consulta de ejemplo.
            print("No se encontró un período anterior. Iniciando con 201901.")
            return 201901

        # Calcula el siguiente período
        last_year = int(str(last_period)[:4])
        last_month = int(str(last_period)[4:])

        if last_month == 12:
            next_year = last_year + 1
            next_month = 1
        else:
            next_year = last_year
            next_month = last_month + 1
        
        next_period_to_process = next_year * 100 + next_month

        # No procesar el mes actual o futuros, ya que podrían no estar cerrados
        if next_period_to_process >= current_period_val:
            print(f"El siguiente período a procesar ({next_period_to_process}) es el actual o futuro. No hay nuevos datos cerrados para procesar.")
            return None

        return next_period_to_process

    except psycopg2.Error as e:
        print(f"Error en PostgreSQL al obtener el período: {e}")
        return None


def extract_from_sql_server(periodo):
    """
    Extrae los datos de SQL Server para un período específico.
    """
    print(f"Iniciando extracción de SQL Server para el período: {periodo}...")
    
    # Consulta SQL actualizada con el nuevo campo id_cod_co
    query = f"""
        SELECT
            f5400_id_periodo as periodo,
            SUBSTRING(cast(f5400_id_periodo as varchar), 1,4) as anio,
            SUBSTRING(cast(f5400_id_periodo as varchar), 5,2) as mes,
            bod.f150_id_co as id_cod_co,
            bod.f150_id as id_cod_bodega,
            i.f120_rowid as id_cod_item,
            i_plan.f125_id_criterio_mayor as id_plan,
            isnull(marca.f106_id, 'N/A' ) as id_marca,
            f5400_valor_compra as valor_compra,
            f5400_cant_compra_1 as cant_compra,
            f5400_cant_fin_1 as cant_fin,
            f5400_costo_fin as costo_fin
        FROM t5400_res_exis_item_bdg as ex
        INNER JOIN t150_mc_bodegas as bod on ex.f5400_rowid_bodega = bod.f150_rowid and ex.f5400_id_cia = bod.f150_id_cia
        INNER JOIN t120_mc_items as i on i.f120_rowid = ex.f5400_rowid_item_ext and i.f120_id_cia = ex.f5400_id_cia
        LEFT JOIN t125_mc_items_criterios as i_plan on i_plan.f125_rowid_item = i.f120_rowid and i_plan.f125_id_cia =  i.f120_id_cia and i_plan.f125_id_plan = '090' and i_plan.f125_id_criterio_mayor not in('N/A')
        LEFT JOIN t106_mc_criterios_item_mayores AS d_plan on d_plan.f106_id_plan = i_plan.f125_id_plan and d_plan.f106_id_cia = i_plan.f125_id_cia and d_plan.f106_id = i_plan.f125_id_criterio_mayor
        LEFT JOIN t122_mc_items_unidades AS peso on peso.f122_rowid_item =i.f120_rowid and peso.f122_id_unidad = 'UND' and peso.f122_id_cia =  i.f120_id_cia
        LEFT JOIN t125_mc_items_criterios as plan_marca on plan_marca.f125_rowid_item =i.f120_rowid  and plan_marca.f125_id_cia =  i.f120_id_cia and plan_marca.f125_id_plan = '001' and i_plan.f125_id_criterio_mayor not in('N/A')
        LEFT JOIN t106_mc_criterios_item_mayores AS marca on marca.f106_id_plan = plan_marca.f125_id_plan and marca.f106_id_cia = plan_marca.f125_id_cia and marca.f106_id = plan_marca.f125_id_criterio_mayor
        WHERE 
            f5400_id_cia = 1
            AND (f5400_cant_compra_1 + f5400_cant_fin_1 + f5400_valor_compra + f5400_costo_fin) <> 0
            AND f5400_id_periodo = ?
    """
    
    conn = None
    try:
        conn_str = (
            f"DRIVER={SQL_SERVER_CONFIG['driver']};"
            f"SERVER={SQL_SERVER_CONFIG['server']};"
            f"DATABASE={SQL_SERVER_CONFIG['database']};"
            f"UID={SQL_SERVER_CONFIG['username']};"
            f"PWD={SQL_SERVER_CONFIG['password']};"
        )
        conn = pyodbc.connect(conn_str)
        cursor = conn.cursor()
        
        # Ejecuta la consulta pasando el período como parámetro para seguridad
        cursor.execute(query, periodo)
        
        data = cursor.fetchall()
        print(f"Extracción completada. Se encontraron {len(data)} registros.")
        return data
    except pyodbc.Error as e:
        print(f"Error al conectar o extraer datos de SQL Server: {e}")
        return None
    finally:
        if conn:
            conn.close()


def load_to_postgres(data, pg_conn):
    """
    Carga los datos en la tabla de destino de PostgreSQL.
    """
    if not data:
        print("No hay datos para cargar.")
        return

    print(f"Iniciando carga de {len(data)} registros en PostgreSQL...")
    
    # Consulta de inserción actualizada para incluir la nueva columna y la nueva clave de conflicto
    insert_query = sql.SQL("""
        INSERT INTO {table} (periodo, anio, mes, id_cod_co, id_cod_bodega, id_cod_item, id_plan, id_marca, valor_compra, cant_compra, cant_fin, costo_fin)
        VALUES %s
        ON CONFLICT (periodo, id_cod_co, id_cod_bodega, id_cod_item) DO UPDATE SET
            anio = EXCLUDED.anio,
            mes = EXCLUDED.mes,
            id_plan = EXCLUDED.id_plan,
            id_marca = EXCLUDED.id_marca,
            valor_compra = EXCLUDED.valor_compra,
            cant_compra = EXCLUDED.cant_compra,
            cant_fin = EXCLUDED.cant_fin,
            costo_fin = EXCLUDED.costo_fin;
    """).format(table=sql.Identifier(DESTINATION_TABLE))

    with pg_conn.cursor() as cursor:
        try:
            # psycopg2.extras.execute_values es más eficiente para cargas masivas
            from psycopg2.extras import execute_values
            
            # Convertimos los datos para que se ajusten a la función
            values = [tuple(row) for row in data]
            
            execute_values(cursor, insert_query.as_string(cursor), values)
            pg_conn.commit()
            print("Carga de datos en PostgreSQL completada exitosamente.")
        except psycopg2.Error as e:
            print(f"Error al cargar datos en PostgreSQL: {e}")
            pg_conn.rollback()


def run_etl():
    """
    Función principal que orquesta el proceso ETL.
    """
    print("--- Iniciando proceso ETL de Saldos de Existencias ---")
    pg_conn = None
    try:
        # 1. Conectar a PostgreSQL para determinar el período
        pg_conn = psycopg2.connect(**POSTGRES_CONFIG)
        with pg_conn.cursor() as pg_cursor:
            period_to_process = get_next_period_to_process(pg_cursor)

        if period_to_process is None:
            print("--- Proceso ETL finalizado: No hay períodos nuevos para procesar. ---")
            return

        # 2. Extraer datos de SQL Server
        extracted_data = extract_from_sql_server(period_to_process)

        # 3. Cargar datos en PostgreSQL
        if extracted_data:
            load_to_postgres(extracted_data, pg_conn)
        
        print(f"--- Proceso ETL para el período {period_to_process} completado. ---")

    except Exception as e:
        print(f"Ocurrió un error inesperado en el proceso ETL: {e}")
    finally:
        if pg_conn:
            pg_conn.close()
            print("Conexión a PostgreSQL cerrada.")


if __name__ == '__main__':
    run_etl()
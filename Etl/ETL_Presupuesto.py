import pandas as pd
from sqlalchemy import create_engine, text

# --- CONFIGURACIÓN DE CONEXIONES ---
# ¡ADVERTENCIA! No guardes credenciales directamente en el código en un entorno de producción.
# Usa variables de entorno, un gestor de secretos o un archivo de configuración.

# 1. Configuración de la base de datos de Origen (SQL Server)
db_config_source = {
    'server': 'socrates',
    'database': 'UnoEE',
    'username': 'sa',
    'password': 'Sa123456',
    'driver': 'ODBC Driver 13 for SQL Server' # Asegúrate que este driver esté instalado
}

# 2. Configuración de la base de datos de Destino (PostgreSQL)
db_config_destination = {
    'host': 'localhost',  # o la IP de tu servidor PostgreSQL
    'database': 'dw_ho',
    'user': 'etl_user',
    'password': '3tl_us3r',
    'port': '5432'
}
# 3. Nombre de la tabla de destino en PostgreSQL
DESTINATION_TABLE_NAME = 'fact_presupuesto'
# 4. Nombre de la columna con la restricción UNIQUE o PRIMARY KEY
CONFLICT_COLUMN = 'anio, mes, id_cod_co, id_cod_vendedor'


def run_etl():
    """
    Función principal que ejecuta el proceso ETL con estrategia "upsert".
    """
    source_engine = None
    dest_engine = None
    
    print("🚀 Iniciando proceso ETL (modo Upsert)...")

    try:
        # --- CONEXIÓN ---
        source_conn_str = (
            f"mssql+pyodbc://{db_config_source['username']}:{db_config_source['password']}@"
            f"{db_config_source['server']}/{db_config_source['database']}?driver={db_config_source['driver'].replace(' ', '+')}"
        )
        source_engine = create_engine(source_conn_str)

        dest_conn_str = (
            f"postgresql+psycopg2://{db_config_destination['user']}:{db_config_destination['password']}@"
            f"{db_config_destination['host']}:{db_config_destination['port']}/{db_config_destination['database']}"
        )
        dest_engine = create_engine(dest_conn_str)
        
        print("✅ Conexiones a las bases de datos establecidas.")

        # --- EXTRACCIÓN (E) ---
        sql_query = """
        select 
            ppt.f491_rowid as rowid,
            ppt.f491_id_periodo as periodo,
            SUBSTRING(cast(ppt.f491_id_periodo as varchar), 1,4) as anio,
            SUBSTRING(cast(ppt.f491_id_periodo as varchar), 5,2) as mes,
            ppt.f491_id_co as id_cod_co,
            vd.f200_nit as id_cod_vendedor,
            (ppt.f491_valor * 1000) presupuesto

          from 
                 t491_cm_plan_ppto_detalle as ppt
                 inner join t200_mm_terceros as vd on ppt.f491_rowid_terc_vendedor = vd.f200_rowid  
          where 
            vd.f200_id_cia =1
        """
        
        print("📥 Extrayendo datos desde SQL Server...")
        df = pd.read_sql(sql_query, source_engine)
        
        if df.empty:
            print("🟡 No se encontraron datos para procesar. Finalizando.")
            return
            
        print(f"   -> Se extrajeron {len(df)} registros.")

        # --- TRANSFORMACIÓN (T) ---
        print("🔄 Transformación... (Omitida, ya realizada en SQL).")

        # --- CARGA (L) - ESTRATEGIA UPSERT ---
        print(f"⏳ Preparando para actualizar/insertar {len(df)} registros en PostgreSQL...")
        
        # Convierte el DataFrame a una lista de diccionarios, que es ideal para SQLAlchemy.
        data_to_upsert = df.to_dict(orient='records')
        
        # Construimos la consulta de UPSERT.
        # EXCLUDED se refiere a los valores que se intentaron insertar.
        upsert_sql = text(f"""
            INSERT INTO {DESTINATION_TABLE_NAME} (rowid, periodo, anio, mes, id_cod_co, id_cod_vendedor, presupuesto)
            VALUES (:rowid, :periodo, :anio, :mes, :id_cod_co, :id_cod_vendedor, :presupuesto)
            ON CONFLICT ({CONFLICT_COLUMN})
            DO UPDATE SET
              presupuesto = EXCLUDED.presupuesto;
        """)

        # Ejecutamos la consulta en una sola transacción para un rendimiento óptimo.
        with dest_engine.connect() as conn:
            with conn.begin(): # Inicia una transacción
                conn.execute(upsert_sql, data_to_upsert)
            # La transacción se confirma automáticamente al salir del bloque 'with'

        print(f"✅ Se actualizaron/insertaron {len(df)} registros en la tabla '{DESTINATION_TABLE_NAME}'.")
        print("✨ ¡Proceso ETL completado exitosamente!")

    except Exception as e:
        print(f"❌ Ocurrió un error durante el proceso ETL: {e}")

    finally:
        # Cerrar las conexiones
        if source_engine:
            source_engine.dispose()
        if dest_engine:
            dest_engine.dispose()
        print("🔌 Conexiones a las bases de datos cerradas.")

# Ejecutar la función principal
if __name__ == "__main__":
    run_etl()
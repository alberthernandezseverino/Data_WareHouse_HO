# 🏪 Data Warehouse HO
### Proyecto de Business Intelligence para Empresa de Retail Multiagencia

![SQL Server](https://img.shields.io/badge/SQL_Server-CC2927?style=flat&logo=microsoftsqlserver&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=flat&logo=postgresql&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=flat&logo=python&logoColor=white)
![Power BI](https://img.shields.io/badge/Power_BI-F2C811?style=flat&logo=powerbi&logoColor=black)

---

## 📌 Descripción

Solución integral de Data Warehousing diseñada para centralizar y analizar datos de una empresa de retail que opera con múltiples agencias. Integra datos de ventas, inventarios, presupuestos y catálogos de productos en un repositorio analítico unificado, habilitando la toma de decisiones estratégicas a través de dashboards en Power BI.

---

## 🏗️ Arquitectura

```
┌─────────────────────────────┐
│   SQL Server  (Fuente)      │  ← Datos transaccionales por agencia
└────────────┬────────────────┘
             │  Extracción
             ▼
┌─────────────────────────────┐
│   Python ETL  (Integración) │  ← Transformación y limpieza de datos
└────────────┬────────────────┘
             │  Carga
             ▼
┌─────────────────────────────┐
│   PostgreSQL  (DWH)         │  ← Modelo dimensional (esquema estrella)
└────────────┬────────────────┘
             │  Consulta
             ▼
┌─────────────────────────────┐
│   Power BI  (Reportería)    │  ← Dashboards y KPIs de negocio
└─────────────────────────────┘
```

---

## 🗂️ Estructura del Repositorio

```
Data_WareHouse_HO/
│
├── Etl/                        # Scripts Python de los procesos ETL
│
├── Sql/                        # Scripts de base de datos
│   ├── *.sql  (T-SQL)          # Vistas y procedimientos en SQL Server
│   ├── *.sql  (PL/pgSQL)       # DDL y lógica del DWH en PostgreSQL
│   └── *.bat                   # Scripts de automatización (Windows)
│
├── HO_VENTAS.pbix              # Reporte Power BI (dashboards de ventas)
├── MER.pgerd                   # Modelo Entidad-Relación (pgAdmin ERD)
│
├── log_mov_ventas.txt          # Log ETL — Movimientos de ventas
├── log_Presupuesto.txt         # Log ETL — Presupuesto comercial
├── log_existencias.txt         # Log ETL — Existencias / Stock
├── log_bodegas.txt             # Log ETL — Bodegas
├── log_items.txt               # Log ETL — Catálogo de ítems
└── log_co.txt                  # Log ETL — Órdenes / Compras
```

---

## 🧱 Modelo de Datos

El Data Warehouse está implementado sobre PostgreSQL con un **esquema estrella**:

**Tablas de Hechos**
| Tabla | Descripción |
|---|---|
| `FACT_MOV_VENTAS` | Transacciones de venta por agencia y período |
| `FACT_PRESUPUESTO` | Metas comerciales y presupuesto por agencia |
| `FACT_EXISTENCIAS` | Stock disponible por ítem y bodega |

**Tablas de Dimensiones**
| Tabla | Descripción |
|---|---|
| `DIM_ITEMS` | Catálogo de productos y referencias |
| `DIM_BODEGAS` | Bodegas y puntos de almacenamiento |
| `DIM_TIEMPO` | Dimensión temporal (día, mes, trimestre, año) |
| `DIM_AGENCIA` | Agencias y canales de venta |

> El diagrama completo del modelo se encuentra en [`MER.pgerd`](./MER.pgerd), editable con pgAdmin 4.

---

## ⚙️ Procesos ETL

Cada pipeline extrae datos desde SQL Server, aplica transformaciones y carga en PostgreSQL. Los resultados se registran en archivos de log.

| Script ETL | Log generado | Dominio |
|---|---|---|
| `etl_mov_ventas.py` | `log_mov_ventas.txt` | Ventas |
| `etl_presupuesto.py` | `log_Presupuesto.txt` | Comercial |
| `etl_existencias.py` | `log_existencias.txt` | Inventario |
| `etl_bodegas.py` | `log_bodegas.txt` | Logística |
| `etl_items.py` | `log_items.txt` | Catálogo |
| `etl_co.py` | `log_co.txt` | Compras |

**Flujo de cada ETL:**
1. Conexión a SQL Server via `pyodbc` / `SQLAlchemy`
2. Extracción con queries parametrizadas por rango de fechas
3. Transformación: limpieza, normalización y cálculo de llaves
4. Carga incremental en PostgreSQL
5. Registro de resultado en archivo de log

---

## 🚀 Configuración y Ejecución

### Prerrequisitos

- Python 3.8+
- SQL Server (fuente)
- PostgreSQL 13+ (destino)
- Power BI Desktop
- pgAdmin 4+ (para visualizar el MER)

### Instalación de dependencias

```bash
pip install pyodbc psycopg2-binary pandas sqlalchemy
```

### Configurar conexiones

Crear un archivo `.env` o editar las variables de conexión en los scripts ETL:

```env
# SQL Server (fuente)
SQL_SERVER=<host>
SQL_DB=<database>
SQL_USER=<usuario>
SQL_PWD=<contraseña>

# PostgreSQL (DWH)
PG_HOST=<host>
PG_PORT=5432
PG_DB=<database>
PG_USER=<usuario>
PG_PWD=<contraseña>
```

### Ejecutar un ETL

```bash
cd Etl/
python etl_mov_ventas.py
```

### Ejecución automatizada (Windows)

```bash
# Ejecutar todos los ETL en secuencia
run_all_etl.bat
```

---

## 📊 Reportería Power BI

El archivo `HO_VENTAS.pbix` contiene los dashboards de análisis de ventas:

- 📈 Ventas reales vs. Presupuesto por agencia y período
- 📦 Análisis de inventario: stock por bodega e ítem
- 🏪 Indicadores de cumplimiento por agencia y canal
- 📅 Evolución temporal de ventas (diaria, mensual, anual)
- 🔍 Comparativas y tendencias de productos

> Se conecta directamente al DWH PostgreSQL. Se recomienda usar un usuario de solo lectura para reportería.

---

## 🛠️ Stack Tecnológico

| Capa | Tecnología | Rol |
|---|---|---|
| Fuente | SQL Server | Base de datos transaccional de origen |
| Integración | Python (86.5%) | Procesos ETL |
| Data Warehouse | PostgreSQL | Almacén dimensional analítico |
| SQL Fuente | T-SQL (9%) | Vistas y procedimientos en SQL Server |
| SQL DWH | PL/pgSQL (2.8%) | DDL y lógica en PostgreSQL |
| Automatización | Batchfile (1.7%) | Orquestación en Windows |
| Visualización | Power BI | Dashboards y reportes |

---

## 📄 Licencia

Este proyecto es de uso interno. Para más información, contactar al autor del repositorio.

---

*Desarrollado por [@alberthernandezseverino](https://github.com/alberthernandezseverino)*

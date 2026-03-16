CREATE TABLE fact_ventas (
    id_fact SERIAL PRIMARY KEY,
    id_documento INT,
    fecha_rm DATE,
	fecha_doc DATE,
	periodo int,
	anio int,
	mes int,
    fecha_ts_creacion TIMESTAMP,
    fecha_ts_aprobacion TIMESTAMP,
    usuario_creacion VARCHAR(100),
	id_tiempo INT, 
    id_co VARCHAR(10),
    id_prefijo_documento VARCHAR(10),
    consec_documento INT,
    id_cond_pago VARCHAR(10),

    id_cod_cliente VARCHAR(50),
    id_cod_vendedor INT,
	
    id_cod_item INT,
	id_plan VARCHAR(10),
    id_marca VARCHAR(10),
	 
    id_cod_bodega VARCHAR(10),
    id_unidad_medida VARCHAR(10),
    id_lista_precio VARCHAR(10),

    cantidad NUMERIC(18,4),
	peso NUMERIC(18,4),
    vlr_costo_prom_uni NUMERIC(18,4),
	vlr_costo_prom NUMERIC(18,4),
    precio_uni_lista NUMERIC(18,4),
    vlr_bruto NUMERIC(18,4),
    tasa NUMERIC(6,2),
    vlr_dscto_linea NUMERIC(18,4),
    vlr_precio_venta_uni NUMERIC(18,4),
    vlr_subtotal NUMERIC(18,4),
    vlr_neto NUMERIC(18,4),
    utilidad NUMERIC(18,4),
    margen NUMERIC(12,2)
);

CREATE TABLE dim_cliente (
    id_cod_cliente VARCHAR(50) PRIMARY KEY,
    descripcion_cliente VARCHAR(255)
);


CREATE TABLE dim_vendedor (
    id_cod_vendedor INT PRIMARY KEY,
    descripcion_vendedor VARCHAR(255)
);

CREATE TABLE dim_item (
    id_cod_item INT PRIMARY KEY,
    ref_item VARCHAR(50),
    descripcion_item VARCHAR(255)
);

CREATE TABLE dim_bodega (
    id_cod_bodega VARCHAR(10) PRIMARY KEY,
    descripcion_bodega VARCHAR(255)
);

CREATE TABLE dim_documento (
    id_documento INT PRIMARY KEY,
    fecha_ts_creacion TIMESTAMP,
    fecha_ts_aprobacion TIMESTAMP,
    usuario_creacion VARCHAR(100),
    id_prefijo_documento VARCHAR(10),
    consec_documento INT,
    id_cond_pago VARCHAR(10)
);

CREATE TABLE dim_co (
    id_co VARCHAR(10) PRIMARY KEY,
    descripcion_co VARCHAR(255)
);

CREATE TABLE dim_fecha (
    fecha DATE PRIMARY KEY,
    anio INT,
    mes INT,
    dia INT,
    nombre_dia VARCHAR(20),
    trimestre INT
);


CREATE TABLE dim_plan (
    id_plan VARCHAR(10) PRIMARY KEY,
    descripcion_plan TEXT
);

CREATE TABLE dim_marca (
    id_marca VARCHAR(10) PRIMARY KEY,
    descripcion_marca TEXT
);

-- Relaciones

ALTER TABLE fact_ventas
ADD CONSTRAINT fk_cliente FOREIGN KEY (id_cod_cliente) REFERENCES dim_cliente(id_cod_cliente),
ADD CONSTRAINT fk_vendedor FOREIGN KEY (id_cod_vendedor) REFERENCES dim_vendedor(id_cod_vendedor),
ADD CONSTRAINT fk_item FOREIGN KEY (id_cod_item) REFERENCES dim_item(id_cod_item),
ADD CONSTRAINT fk_bodega FOREIGN KEY (id_cod_bodega) REFERENCES dim_bodega(id_cod_bodega),
ADD CONSTRAINT fk_documento FOREIGN KEY (id_documento) REFERENCES dim_documento(id_documento),
ADD CONSTRAINT fk_co FOREIGN KEY (id_co) REFERENCES dim_co(id_co),
ADD CONSTRAINT fk_marca FOREIGN KEY (id_marca) REFERENCES dim_marca(id_marca),
ADD CONSTRAINT fk_plan FOREIGN KEY (id_plan) REFERENCES dim_plan(id_plan),
ADD CONSTRAINT fk_fact_ventas_tiempo FOREIGN KEY (id_tiempo) REFERENCES dim_tiempo(id_tiempo)


--Indices

-- Índice para análisis por fecha documento
CREATE INDEX idx_fact_ventas_fecha_doc ON fact_ventas(fecha_doc);

-- Índice para análisis por tiempo
CREATE INDEX idx_fact_ventas_fecha_tiempo ON fact_ventas(id_tiempo);

-- Índice para análisis por periodo
CREATE INDEX idx_fact_ventas_fecha_periodo ON fact_ventas(periodo);

-- Índice para análisis por año
CREATE INDEX idx_fact_ventas_fecha_anio ON fact_ventas(anio);

-- Índice para análisis por mes
CREATE INDEX idx_fact_ventas_fecha_mes ON fact_ventas(mes);

-- Índice por cliente
CREATE INDEX idx_fact_ventas_cliente ON fact_ventas(id_cod_cliente);

-- Índice por vendedor
CREATE INDEX idx_fact_ventas_vendedor ON fact_ventas(id_cod_vendedor);

-- Índice por producto
CREATE INDEX idx_fact_ventas_item ON fact_ventas(id_cod_item);

-- Índice por bodega
CREATE INDEX idx_fact_ventas_bodega ON fact_ventas(id_cod_bodega);

-- Índice por documento
CREATE INDEX idx_fact_ventas_documento ON fact_ventas(id_documento);

-- Índice por centro operativo
CREATE INDEX idx_fact_ventas_co ON fact_ventas(id_co);

-- Índice por plan
CREATE INDEX idx_fact_ventas_plan ON fact_ventas(id_plan);

-- Índice por marca
CREATE INDEX idx_fact_ventas_marca ON fact_ventas(id_marca);

-- Índice compuesto (para filtros frecuentes de análisis)
CREATE INDEX idx_fact_ventas_fecha_cliente_item
    ON fact_ventas(fecha_doc, id_cod_cliente, id_cod_item);

---dim de tiempo

CREATE TABLE dim_tiempo (
    id_tiempo SERIAL PRIMARY KEY,
    fecha_ts TIMESTAMP UNIQUE,

    fecha DATE,
    anio INT,
    mes INT,
    nombre_mes VARCHAR(15),
    dia INT,
    dia_semana INT,
    nombre_dia_semana VARCHAR(15),
    trimestre INT,
    semana_anio INT,

    hora INT,
    franja_horaria VARCHAR(20)  -- Ej: "Mañana", "Tarde", "Noche"
);

--poblar tabla de tiempo

DO $$
DECLARE
    ts TIMESTAMP := '2019-01-01 00:00:00';
    ts_end TIMESTAMP := '2030-01-01 00:00:00';
BEGIN
    WHILE ts < ts_end LOOP
        INSERT INTO dim_tiempo (
            fecha_ts,
            fecha,
            anio,
            mes,
            nombre_mes,
            dia,
            dia_semana,
            nombre_dia_semana,
            trimestre,
            semana_anio,
            hora,
            franja_horaria
        )
        VALUES (
            ts,
            DATE(ts),
            EXTRACT(YEAR FROM ts)::INT,
            EXTRACT(MONTH FROM ts)::INT,
            TO_CHAR(ts, 'TMMonth'),
            EXTRACT(DAY FROM ts)::INT,
            EXTRACT(DOW FROM ts)::INT,
            TO_CHAR(ts, 'TMDay'),
            EXTRACT(QUARTER FROM ts)::INT,
            EXTRACT(WEEK FROM ts)::INT,
            EXTRACT(HOUR FROM ts)::INT,
            CASE 
                WHEN EXTRACT(HOUR FROM ts) BETWEEN 6 AND 11 THEN 'Mañana'
                WHEN EXTRACT(HOUR FROM ts) BETWEEN 12 AND 17 THEN 'Tarde'
                ELSE 'Noche'
            END
        );
        ts := ts + INTERVAL '1 hour';
    END LOOP;
END$$;

--relacion con la tabla de tiempo
ALTER TABLE fact_ventas
ADD COLUMN id_tiempo INT,
ADD CONSTRAINT fk_fact_ventas_tiempo FOREIGN KEY (id_tiempo) REFERENCES dim_tiempo(id_tiempo);

---corecciones


ALTER TABLE fact_ventas DROP CONSTRAINT fk_cliente;

ALTER TABLE dim_cliente
ALTER COLUMN id_cod_cliente TYPE VARCHAR(50) USING id_cod_cliente::VARCHAR;


ALTER TABLE fact_ventas
ALTER COLUMN id_cod_cliente TYPE VARCHAR(50) USING id_cod_cliente::VARCHAR;


ALTER TABLE fact_ventas
ADD CONSTRAINT fk_cliente FOREIGN KEY (id_cod_cliente)
REFERENCES dim_cliente(id_cod_cliente);


--solucion al erro en el campo es NUMERIC(6, 2)

ALTER TABLE fact_ventas
ALTER COLUMN margen TYPE NUMERIC(12, 2);


--limpiar tablas tablas
--truncate table fact_ventas;

-- tabla de hechos para saldos_existencias

CREATE TABLE IF NOT EXISTS fact_saldos_existencias (
            periodo INTEGER,
            anio INTEGER,
            mes INTEGER,
			id_cod_co VARCHAR(10),
            id_cod_bodega VARCHAR(10),
            id_cod_item int,
            id_plan VARCHAR(10),
            id_marca VARCHAR(10),
            valor_compra NUMERIC(18, 2),
            cant_compra INTEGER,
            cant_fin INTEGER,
            costo_fin NUMERIC(18, 2),
            PRIMARY KEY(periodo, id_cod_co, id_cod_bodega, id_cod_item) -- Clave primaria compuesta
        );

-- Relaciones para fact_saldos_existencias

ALTER TABLE fact_saldos_existencias

ADD CONSTRAINT fk_item FOREIGN KEY (id_cod_item) REFERENCES dim_item(id_cod_item),
ADD CONSTRAINT fk_bodega FOREIGN KEY (id_cod_bodega) REFERENCES dim_bodega(id_cod_bodega),
ADD CONSTRAINT fk_co FOREIGN KEY (id_cod_co) REFERENCES dim_co(id_co),
ADD CONSTRAINT fk_marca FOREIGN KEY (id_marca) REFERENCES dim_marca(id_marca),
ADD CONSTRAINT fk_plan FOREIGN KEY (id_plan) REFERENCES dim_plan(id_plan)

--eliminar relaciones, ya que se presenta la situacion de  productos que nos tienen ventas, lo mismo bodegas.



--Indices para fact_saldos_existencias

-- Índice por producto
CREATE INDEX idx_fact_saldos_existencias_item ON fact_saldos_existencias(id_cod_item);
-- Índice por bodega
CREATE INDEX idx_fact_saldos_existencias_bodega ON fact_saldos_existencias(id_cod_bodega);
-- Índice por centro operativo
CREATE INDEX idx_fact_saldos_existencias_co ON fact_saldos_existencias(id_cod_co);
-- Índice por plan
CREATE INDEX idx_fact_saldos_existencias_plan ON fact_saldos_existencias(id_plan);
-- Índice por marca
CREATE INDEX idx_fact_saldos_existencias_marca ON fact_saldos_existencias(id_marca);

--tabla de presupuesto historico para medir cumplimiento del mimso por co y vendedor

CREATE TABLE IF NOT EXISTS fact_presupuesto (
			rowid INTEGER UNIQUE,
            periodo INTEGER,
            anio INTEGER,
            mes INTEGER,
			id_cod_co VARCHAR(10),
			id_cod_vendedor INT,
            presupuesto NUMERIC(18, 2),

            PRIMARY KEY(anio, mes, id_cod_co, id_cod_vendedor) -- Clave primaria compuesta
        );
--relaciones fact_presupuesto
ALTER TABLE fact_presupuesto

ADD CONSTRAINT fk_co FOREIGN KEY (id_cod_co) REFERENCES dim_co(id_co),
ADD CONSTRAINT fk_vendedor FOREIGN KEY (id_cod_vendedor) REFERENCES dim_vendedor(id_cod_vendedor)



-- Tabla principal de resultados para Power BI
CREATE TABLE IF NOT EXISTS bi_riesgo_cumplimiento (
  id                     SERIAL PRIMARY KEY,
  periodo                VARCHAR(6) NOT NULL,
  co                     INTEGER,
  agencia                TEXT,
  asesor                 TEXT,
  presupuesto_propuesto  NUMERIC,
  prob_cumplir           NUMERIC,        -- Probabilidad de cumplir meta
  prob_no_cumplir        NUMERIC,        -- 1 - prob_cumplir
  pred_no_cumple         BOOLEAN,        -- Clasificación con umbral
  riesgo                 TEXT,           -- Alto/Medio/Bajo por prob_no_cumplir
  modelo                 TEXT,           -- 'RF_bal_v1' (por ejemplo)
  umbral                 NUMERIC,        -- Umbral usado para pred_no_cumple
  auc                    NUMERIC,        -- AUC del último fold (validación)
  recall0                NUMERIC,        -- recall clase 0 (No cumple) en validación
  precision0             NUMERIC,        -- precision clase 0 en validación
  created_at             TIMESTAMPTZ DEFAULT now()
);

-- Índices útiles para Power BI y filtros
CREATE INDEX IF NOT EXISTS idx_bi_riesgo_periodo ON bi_riesgo_cumplimiento (periodo);
CREATE INDEX IF NOT EXISTS idx_bi_riesgo_co ON bi_riesgo_cumplimiento (co);
CREATE INDEX IF NOT EXISTS idx_bi_riesgo_agencia ON bi_riesgo_cumplimiento (agencia);

select * from public.bi_riesgo_cumplimiento;



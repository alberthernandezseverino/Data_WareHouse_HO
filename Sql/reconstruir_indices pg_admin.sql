-- =====================================================
-- ALTERNATIVA: Función que funciona en pgAdmin
-- =====================================================


CREATE OR REPLACE FUNCTION rebuild_all_indexes()
RETURNS TABLE(
    esquema text, 
    tabla text, 
    indice text, 
    estado text, 
    tiempo_ms bigint,
    mensaje text
) AS $$
DECLARE
    rec RECORD;
    inicio_tiempo timestamp;
    fin_tiempo timestamp;
    duracion_ms bigint;
BEGIN
    FOR rec IN 
        SELECT schemaname, tablename, indexname
        FROM pg_indexes 
        WHERE schemaname NOT IN ('information_schema', 'pg_catalog', 'pg_toast')
        ORDER BY schemaname, tablename, indexname
    LOOP
        BEGIN
            esquema := rec.schemaname;
            tabla := rec.tablename;
            indice := rec.indexname;
            
            inicio_tiempo := clock_timestamp();
            
            -- Usar REINDEX sin CONCURRENTLY para evitar problemas de transacción
            EXECUTE 'REINDEX INDEX ' || rec.schemaname || '.' || rec.indexname;
            
            fin_tiempo := clock_timestamp();
            duracion_ms := EXTRACT(EPOCH FROM (fin_tiempo - inicio_tiempo)) * 1000;
            
            estado := 'EXITOSO';
            tiempo_ms := duracion_ms;
            mensaje := 'Índice reconstruido correctamente en ' || duracion_ms || 'ms';
            
            RETURN NEXT;
            
        EXCEPTION WHEN OTHERS THEN
            fin_tiempo := clock_timestamp();
            duracion_ms := EXTRACT(EPOCH FROM (fin_tiempo - inicio_tiempo)) * 1000;
            
            estado := 'ERROR';
            tiempo_ms := duracion_ms;
            mensaje := 'ERROR: ' || SQLERRM;
            
            RETURN NEXT;
        END;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Ejecutar la función y ver resultados
SELECT * FROM rebuild_all_indexes();
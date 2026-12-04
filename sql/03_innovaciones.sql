-- RutasVenezuela - innovaciones (funcionalidades de valor agregado)
-- FVA-01 niveles y recompensas, FVA-02 pasaporte de colecciones, FVA-03 alertas por ruta.


-- Nombre de una ruta, sea fija o dinamica (lo usan las alertas, las vistas y los reportes)
CREATE FUNCTION fn_nombre_ruta(p_id_ruta INTEGER) RETURNS VARCHAR AS $$
    SELECT nombre_ruta FROM ruta_fija WHERE id_ruta = p_id_ruta
    UNION ALL
    SELECT nombre_ruta FROM ruta_dinamica WHERE id_ruta = p_id_ruta;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- ===== FVA-01: niveles y recompensas =====

-- Da al visitante cada nivel cuyos minimos ya cumple y que todavia no tiene
CREATE FUNCTION fn_actualizar_nivel(p_tipo VARCHAR, p_numero VARCHAR, p_fecha DATE) RETURNS VOID AS $$
DECLARE
    v_rutas INTEGER;
    v_hitos INTEGER;
BEGIN
    SELECT count(DISTINCT id_ruta) INTO v_rutas FROM recorrido
    WHERE tipo_documento = p_tipo AND numero_documento = p_numero AND completado;

    SELECT count(DISTINCT (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)) INTO v_hitos
    FROM visita WHERE tipo_documento = p_tipo AND numero_documento = p_numero;

    INSERT INTO alcanza (tipo_documento, numero_documento, nombre_nivel, fecha)
    SELECT p_tipo, p_numero, n.nombre_nivel, p_fecha
    FROM nivel n
    WHERE n.minimo_rutas <= v_rutas AND n.minimo_hitos <= v_hitos
      AND NOT EXISTS (SELECT 1 FROM alcanza a
                      WHERE a.tipo_documento = p_tipo AND a.numero_documento = p_numero
                        AND a.nombre_nivel = n.nombre_nivel);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Nivel actual: el de mayores minimos entre los alcanzados
CREATE FUNCTION fn_nivel_actual(p_tipo VARCHAR, p_numero VARCHAR) RETURNS VARCHAR AS $$
    SELECT n.nombre_nivel
    FROM alcanza a JOIN nivel n ON n.nombre_nivel = a.nombre_nivel
    WHERE a.tipo_documento = p_tipo AND a.numero_documento = p_numero
    ORDER BY n.minimo_rutas DESC, n.minimo_hitos DESC
    LIMIT 1;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

-- Descuento del nivel actual (0 si no tiene nivel); lo usa sp_comprar_credencial
CREATE FUNCTION fn_descuento_visitante(p_tipo VARCHAR, p_numero VARCHAR) RETURNS NUMERIC AS $$
    SELECT coalesce((SELECT porcentaje_descuento FROM nivel
                     WHERE nombre_nivel = fn_nivel_actual(p_tipo, p_numero)), 0);
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

CREATE FUNCTION tg_recorrido_nivel() RETURNS trigger AS $$
BEGIN
    IF NEW.completado THEN
        PERFORM fn_actualizar_nivel(NEW.tipo_documento, NEW.numero_documento, NEW.fecha_fin::date);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_recorrido_nivel AFTER INSERT OR UPDATE OF completado ON recorrido
FOR EACH ROW EXECUTE FUNCTION tg_recorrido_nivel();

CREATE FUNCTION tg_visita_nivel() RETURNS trigger AS $$
BEGIN
    PERFORM fn_actualizar_nivel(NEW.tipo_documento, NEW.numero_documento, NEW.fecha_hora::date);
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_visita_nivel AFTER INSERT ON visita
FOR EACH ROW EXECUTE FUNCTION tg_visita_nivel();


-- ===== FVA-02: pasaporte de colecciones =====

-- T6: toda coleccion tiene al menos dos hitos
CREATE FUNCTION tg_coleccion_minimo() RETURNS trigger AS $$
DECLARE
    v_coleccion VARCHAR;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_coleccion := OLD.nombre_coleccion;
    ELSE
        v_coleccion := NEW.nombre_coleccion;
    END IF;
    IF EXISTS (SELECT 1 FROM coleccion WHERE nombre_coleccion = v_coleccion)
       AND (SELECT count(*) FROM contiene WHERE nombre_coleccion = v_coleccion) < 2 THEN
        RAISE EXCEPTION 'T6: la coleccion % debe tener al menos dos hitos', v_coleccion;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE CONSTRAINT TRIGGER tg_coleccion_minimo AFTER INSERT ON coleccion
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_coleccion_minimo();

CREATE CONSTRAINT TRIGGER tg_coleccion_minimo_borrar AFTER DELETE OR UPDATE ON contiene
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_coleccion_minimo();

-- Al registrar una visita, revisa las colecciones que tienen ese hito.
-- Si el visitante ya visito todos sus hitos, gana la insignia (fila en completa).
CREATE FUNCTION tg_visita_coleccion() RETURNS trigger AS $$
DECLARE
    c_colecciones CURSOR FOR
        SELECT c.nombre_coleccion FROM contiene c
        WHERE (c.nombre_estado, c.nombre_municipio, c.nombre_parroquia, c.nombre_hito)
            = (NEW.nombre_estado, NEW.nombre_municipio, NEW.nombre_parroquia, NEW.nombre_hito);
    v_coleccion VARCHAR;
    v_faltan    INTEGER;
BEGIN
    OPEN c_colecciones;
    LOOP
        FETCH c_colecciones INTO v_coleccion;
        EXIT WHEN NOT FOUND;

        -- hitos de la coleccion que el visitante todavia no ha visitado
        SELECT count(*) INTO v_faltan
        FROM contiene c
        WHERE c.nombre_coleccion = v_coleccion
          AND NOT EXISTS (SELECT 1 FROM visita v
                          WHERE v.tipo_documento = NEW.tipo_documento AND v.numero_documento = NEW.numero_documento
                            AND (v.nombre_estado, v.nombre_municipio, v.nombre_parroquia, v.nombre_hito)
                              = (c.nombre_estado, c.nombre_municipio, c.nombre_parroquia, c.nombre_hito));

        IF v_faltan = 0 AND NOT EXISTS (SELECT 1 FROM completa
                                        WHERE tipo_documento = NEW.tipo_documento
                                          AND numero_documento = NEW.numero_documento
                                          AND nombre_coleccion = v_coleccion) THEN
            INSERT INTO completa VALUES (NEW.tipo_documento, NEW.numero_documento, v_coleccion, NEW.fecha_hora::date);
        END IF;
    END LOOP;
    CLOSE c_colecciones;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_visita_coleccion AFTER INSERT ON visita
FOR EACH ROW EXECUTE FUNCTION tg_visita_coleccion();


-- ===== FVA-03: alertas por ruta =====

-- Rutas afectadas por un elemento afectado (hito o via)
CREATE FUNCTION fn_rutas_afectadas(p_id_afectado INTEGER) RETURNS TABLE (id_ruta INTEGER) AS $$
    -- rutas que pasan por el hito afectado
    SELECT s.id_ruta FROM hito h JOIN secuencia s ON s.id_punto = h.id_punto
    WHERE h.id_afectado = p_id_afectado
    UNION
    -- rutas que pasan por hitos de la via afectada
    SELECT s.id_ruta FROM via v
    JOIN hito h ON h.id_via = v.id_via
    JOIN secuencia s ON s.id_punto = h.id_punto
    WHERE v.id_afectado = p_id_afectado
    UNION
    -- rutas que pasan por paradas de la via afectada
    SELECT s.id_ruta FROM via v
    JOIN parada_via pv ON pv.id_via = v.id_via
    JOIN parada p ON p.codigo_terminal = pv.codigo_terminal
    JOIN secuencia s ON s.id_punto = p.id_punto
    WHERE v.id_afectado = p_id_afectado;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

-- Cuando una incidencia queda confirmada, avisa a los visitantes que siguen las rutas afectadas
CREATE FUNCTION tg_incidencia_alerta() RETURNS trigger AS $$
DECLARE
    c_seguidores CURSOR FOR
        SELECT s.tipo_documento, s.numero_documento, s.id_ruta
        FROM sigue s
        WHERE s.id_ruta IN (SELECT id_ruta FROM fn_rutas_afectadas(NEW.id_afectado));
    v_seguidor RECORD;
BEGIN
    IF NEW.estado_verificacion <> 'confirmado'
       OR (TG_OP = 'UPDATE' AND OLD.estado_verificacion = 'confirmado') THEN
        RETURN NULL;
    END IF;

    FOR v_seguidor IN c_seguidores LOOP
        INSERT INTO notificacion (fecha_hora, mensaje, tipo_documento, numero_documento, numero_reporte)
        VALUES (NEW.fecha_hora_deteccion,
                'Incidencia de nivel ' || NEW.nivel_severidad || ' en la ruta ' || fn_nombre_ruta(v_seguidor.id_ruta)
                    || ': ' || left(NEW.narrativa, 150),
                v_seguidor.tipo_documento, v_seguidor.numero_documento, NEW.numero_reporte);
    END LOOP;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_incidencia_alerta AFTER INSERT OR UPDATE OF estado_verificacion ON incidencia
FOR EACH ROW EXECUTE FUNCTION tg_incidencia_alerta();

-- RutasVenezuela - consultas del enunciado (CON-01 a CON-07)
-- Cada consulta es una funcion que recibe los filtros y devuelve una tabla.


-- Distancia en metros entre dos coordenadas (formula de haversine, sin extensiones)
CREATE FUNCTION fn_distancia(p_lat1 NUMERIC, p_lon1 NUMERIC, p_lat2 NUMERIC, p_lon2 NUMERIC) RETURNS NUMERIC AS $$
    SELECT round((6371000 * 2 * asin(sqrt(
        power(sin(radians(p_lat2 - p_lat1) / 2), 2) +
        cos(radians(p_lat1)) * cos(radians(p_lat2)) * power(sin(radians(p_lon2 - p_lon1) / 2), 2)
    )))::numeric, 1);
$$ LANGUAGE sql IMMUTABLE;


-- CON-01: ficha del hito
CREATE FUNCTION fn_ficha_hito(p_id_hito INTEGER)
RETURNS TABLE (hito VARCHAR, ubicacion TEXT, estado_operativo VARCHAR, libre_acceso TEXT, conservacion VARCHAR,
               altura_m NUMERIC, categorias TEXT, horarios TEXT, eventos_vigentes TEXT, calificacion NUMERIC,
               evaluaciones BIGINT) AS $$
    SELECT h.nombre_hito,
           h.nombre_parroquia || ', ' || h.nombre_municipio || ', ' || h.nombre_estado,
           h.estado_operativo,
           CASE WHEN h.libre_acceso THEN 'sí' ELSE 'no' END,
           h.estado_conservacion,
           h.altura_estructura,
           (SELECT string_agg(c.nombre, ', ') FROM hito_categoria hc JOIN categoria c USING (id_categoria)
            WHERE (hc.nombre_estado, hc.nombre_municipio, hc.nombre_parroquia, hc.nombre_hito)
                = (h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito)),
           (SELECT string_agg(hh.dia || ' ' || to_char(hh.hora_apertura, 'HH24:MI') || '-' || to_char(hh.hora_cierre, 'HH24:MI'), ', '
                              ORDER BY array_position(ARRAY['lunes','martes','miércoles','jueves','viernes','sábado','domingo'], hh.dia::text))
            FROM hito_horario hh
            WHERE (hh.nombre_estado, hh.nombre_municipio, hh.nombre_parroquia, hh.nombre_hito)
                = (h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito)),
           (SELECT string_agg(e.nombre || ' (' || e.fecha_inicio || ' al ' || e.fecha_fin || ')', '; ')
            FROM evento_temporal e
            WHERE (e.nombre_estado, e.nombre_municipio, e.nombre_parroquia, e.nombre_hito)
                = (h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito)
              AND e.fecha_fin >= CURRENT_DATE),
           (SELECT round(avg(calificacion), 1) FROM evaluacion WHERE id_evaluable = h.id_evaluable),
           (SELECT count(*) FROM evaluacion WHERE id_evaluable = h.id_evaluable)
    FROM hito h
    WHERE h.id_evaluable = p_id_hito;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

-- CON-01: rutas (fijas o dinamicas) donde aparece el hito
CREATE FUNCTION fn_rutas_del_hito(p_id_hito INTEGER)
RETURNS TABLE (id_ruta INTEGER, ruta VARCHAR, tipo TEXT, orden INTEGER) AS $$
    SELECT s.id_ruta, fn_nombre_ruta(s.id_ruta),
           CASE WHEN EXISTS (SELECT 1 FROM ruta_fija f WHERE f.id_ruta = s.id_ruta) THEN 'fija' ELSE 'dinámica' END,
           s.secuencia_numerica
    FROM hito h JOIN secuencia s ON s.id_punto = h.id_punto
    WHERE h.id_evaluable = p_id_hito
    ORDER BY 2;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- CON-02: rutas de un estado (y opcionalmente un municipio) que tengan una categoria
CREATE FUNCTION fn_rutas_por_zona(p_estado VARCHAR, p_municipio VARCHAR, p_id_categoria INTEGER)
RETURNS TABLE (id_ruta INTEGER, ruta VARCHAR, tipo TEXT, municipio VARCHAR, dificultad VARCHAR,
               duracion_min INTEGER, categorias TEXT, calificacion NUMERIC) AS $$
    SELECT r.id, r.ruta, r.tipo, r.municipio, r.dificultad, r.duracion_min, r.categorias, r.calificacion
    FROM v_rutas r
    WHERE r.estado = p_estado
      AND (p_municipio IS NULL OR r.municipio = p_municipio)
      AND (p_id_categoria IS NULL OR EXISTS (SELECT 1 FROM ruta_categoria rc
                                             WHERE rc.id_ruta = r.id AND rc.id_categoria = p_id_categoria))
    ORDER BY r.calificacion DESC NULLS LAST, r.ruta;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- CON-03: servicios de una tipologia cerca de los puntos de una ruta, y el tiempo estimado para llegar
-- desde el punto de partida (p_desde = numero del punto en la secuencia; 1 = el inicio)
CREATE FUNCTION fn_servicios_en_ruta(p_id_ruta INTEGER, p_tipologia VARCHAR, p_radio_m NUMERIC, p_desde INTEGER DEFAULT 1)
RETURNS TABLE (servicio VARCHAR, comercio VARCHAR, punto_cercano VARCHAR, orden INTEGER,
               distancia_m NUMERIC, minutos_estimados BIGINT) AS $$
    WITH puntos AS (
        SELECT s.secuencia_numerica, s.tiempo_desde_anterior,
               coalesce(h.nombre_hito, p.nombre) AS nombre,
               coalesce(h.latitud, p.latitud) AS lat, coalesce(h.longitud, p.longitud) AS lon
        FROM secuencia s
        LEFT JOIN hito h ON h.id_punto = s.id_punto
        LEFT JOIN parada p ON p.id_punto = s.id_punto
        WHERE s.id_ruta = p_id_ruta
    ),
    cercanos AS (
        -- para cada servicio, el punto de la ruta mas cercano a su comercio
        SELECT DISTINCT ON (sv.nombre_servicio)
               sv.nombre_servicio, c.razon_social, pt.nombre, pt.secuencia_numerica,
               fn_distancia(c.latitud, c.longitud, pt.lat, pt.lon) AS distancia
        FROM servicio sv
        JOIN comercio c ON c.rif = sv.rif_comercio
        CROSS JOIN puntos pt
        WHERE sv.tipologia = p_tipologia AND pt.secuencia_numerica >= p_desde
        ORDER BY sv.nombre_servicio, fn_distancia(c.latitud, c.longitud, pt.lat, pt.lon)
    )
    SELECT ce.nombre_servicio, ce.razon_social, ce.nombre, ce.secuencia_numerica, ce.distancia,
           (SELECT coalesce(sum(pt.tiempo_desde_anterior), 0) FROM puntos pt
            WHERE pt.secuencia_numerica > p_desde AND pt.secuencia_numerica <= ce.secuencia_numerica)
    FROM cercanos ce
    WHERE ce.distancia <= p_radio_m
    ORDER BY 6, 5;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- CON-04: evaluaciones de una ruta, con los promedios
CREATE FUNCTION fn_evaluaciones_ruta(p_id_ruta INTEGER)
RETURNS TABLE (fecha DATE, calificacion INTEGER, seguridad INTEGER, opinion VARCHAR, marca TEXT,
               promedio_calificacion NUMERIC, promedio_seguridad NUMERIC) AS $$
    SELECT e.fecha_emision, e.calificacion, e.indice_seguridad_percibida, e.opinion_textual,
           CASE WHEN e.marca_verificacion THEN 'verificada' ELSE 'no verificada' END,
           round(avg(e.calificacion) OVER (), 1), round(avg(e.indice_seguridad_percibida) OVER (), 1)
    FROM evaluacion e JOIN ruta_turistica t ON t.id_evaluable = e.id_evaluable
    WHERE t.id_ruta = p_id_ruta
    ORDER BY e.fecha_emision DESC;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- CON-05: recursos 3D de los hitos cercanos a la posicion del visitante
-- (se devuelve un punto de anclaje si el visitante esta dentro de su radio de activacion)
CREATE FUNCTION fn_recursos_cercanos(p_latitud NUMERIC, p_longitud NUMERIC)
RETURNS TABLE (hito VARCHAR, recurso_3d VARCHAR, distancia_m NUMERIC, azimut NUMERIC, inclinacion NUMERIC,
               rotacion NUMERIC, escala NUMERIC, altitud_suelo NUMERIC) AS $$
    SELECT a.nombre_hito, a.id_recurso_3d, fn_distancia(p_latitud, p_longitud, a.latitud, a.longitud),
           a.azimut, a.inclinacion, a.rotacion, a.escala_visualizacion, a.altitud_suelo
    FROM punto_anclaje a
    WHERE fn_distancia(p_latitud, p_longitud, a.latitud, a.longitud) <= a.radio_activacion
    ORDER BY 3;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- CON-06: paradas de una ruta y si sirven para transbordo
-- (activa, con al menos una via que no este en cierre total y sin incidencias confirmadas activas)
CREATE FUNCTION fn_paradas_ruta(p_id_ruta INTEGER)
RETURNS TABLE (orden INTEGER, parada VARCHAR, modalidad VARCHAR, estado VARCHAR, vias_operativas TEXT,
               apta_transbordo TEXT) AS $$
    SELECT s.secuencia_numerica, p.nombre, p.modalidad_transporte, p.estado_disponibilidad,
           (SELECT string_agg(v.nombre_tramo, ', ') FROM parada_via pv JOIN via v ON v.id_via = pv.id_via
            WHERE pv.codigo_terminal = p.codigo_terminal AND v.estado <> 'cierre total'
              AND NOT EXISTS (SELECT 1 FROM incidencia i WHERE i.id_afectado = v.id_afectado
                              AND i.estado_operativo = 'activo' AND i.estado_verificacion = 'confirmado')),
           CASE WHEN p.estado_disponibilidad = 'activa' AND EXISTS (
                    SELECT 1 FROM parada_via pv JOIN via v ON v.id_via = pv.id_via
                    WHERE pv.codigo_terminal = p.codigo_terminal AND v.estado <> 'cierre total'
                      AND NOT EXISTS (SELECT 1 FROM incidencia i WHERE i.id_afectado = v.id_afectado
                                      AND i.estado_operativo = 'activo' AND i.estado_verificacion = 'confirmado'))
                THEN 'sí' ELSE 'no' END
    FROM secuencia s JOIN parada p ON p.id_punto = s.id_punto
    WHERE s.id_ruta = p_id_ruta
    ORDER BY 1;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- CON-07 (b): experiencias vigentes de una ruta. La parte (a), validar y canjear, es sp_canjear_credencial.
CREATE FUNCTION fn_experiencias_vigentes(p_id_ruta INTEGER)
RETURNS TABLE (experiencia VARCHAR, comercio VARCHAR, guia VARCHAR, precio NUMERIC, descuento NUMERIC,
               cupo INTEGER, hasta DATE, incluye TEXT) AS $$
    SELECT e.titulo_representativo, c.razon_social, e.registro_turistico_nacional, e.precio_total,
           e.porcentaje_descuento, e.cupo_maximo, e.fecha_vencimiento,
           concat_ws(', ',
               (SELECT string_agg(eh.nombre_hito, ', ') FROM experiencia_hito eh
                WHERE (eh.titulo_representativo, eh.fecha_activacion) = (e.titulo_representativo, e.fecha_activacion)),
               (SELECT string_agg(es.nombre_servicio, ', ') FROM experiencia_servicio es
                WHERE (es.titulo_representativo, es.fecha_activacion) = (e.titulo_representativo, e.fecha_activacion)))
    FROM experiencia e JOIN comercio c ON c.rif = e.rif_comercio
    WHERE e.id_ruta = p_id_ruta AND CURRENT_DATE BETWEEN e.fecha_activacion AND e.fecha_vencimiento
    ORDER BY e.fecha_vencimiento;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

-- CON-07 (a): datos de una credencial antes de canjearla
CREATE FUNCTION fn_ver_credencial(p_codigo VARCHAR)
RETURNS TABLE (codigo VARCHAR, visitante TEXT, destino VARCHAR, programada TIMESTAMP, beneficiarios INTEGER,
               estado VARCHAR, se_puede_canjear TEXT) AS $$
    SELECT c.codigo_verificacion, v.nombres || ' ' || v.apellidos, coalesce(c.nombre_hito, c.nombre_servicio),
           c.fecha_hora_programada, c.cantidad_beneficiarios, c.estado_pase,
           CASE WHEN c.estado_pase <> 'emitido' THEN 'no, está ' || c.estado_pase
                WHEN c.fecha_hora_programada::date <> CURRENT_DATE THEN 'no, es para el ' || c.fecha_hora_programada::date
                ELSE 'sí' END
    FROM credencial c JOIN visitante v USING (tipo_documento, numero_documento)
    WHERE c.codigo_verificacion = p_codigo;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- R11: incidencias activas cuya fecha (o prorroga) ya vencio, para que la institucion las cierre o prorrogue
CREATE FUNCTION fn_incidencias_vencidas()
RETURNS TABLE (numero_reporte INTEGER, afectado VARCHAR, severidad VARCHAR, verificacion VARCHAR,
               debia_resolverse DATE, dias_vencida INTEGER) AS $$
    SELECT i.id, i.afectado, i.severidad, i.verificacion, i.resolver_antes_de, CURRENT_DATE - i.resolver_antes_de
    FROM v_incidencias i
    WHERE i.estado = 'activo' AND i.resolver_antes_de < CURRENT_DATE
    ORDER BY 6 DESC;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- CON-01: evaluaciones de un hito, con los promedios
CREATE FUNCTION fn_evaluaciones_hito(p_id_hito INTEGER)
RETURNS TABLE (fecha DATE, calificacion INTEGER, seguridad INTEGER, opinion VARCHAR, marca TEXT,
               promedio_calificacion NUMERIC, promedio_seguridad NUMERIC) AS $$
    SELECT e.fecha_emision, e.calificacion, e.indice_seguridad_percibida, e.opinion_textual,
           CASE WHEN e.marca_verificacion THEN 'verificada' ELSE 'no verificada' END,
           round(avg(e.calificacion) OVER (), 1), round(avg(e.indice_seguridad_percibida) OVER (), 1)
    FROM evaluacion e
    WHERE e.id_evaluable = p_id_hito
    ORDER BY e.fecha_emision DESC;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

-- Puntos de una ruta en orden, con el tiempo y la distancia acumulados
CREATE FUNCTION fn_secuencia_ruta(p_id_ruta INTEGER)
RETURNS TABLE (orden INTEGER, punto VARCHAR, tipo TEXT, minutos INTEGER, km NUMERIC,
               minutos_acumulados BIGINT, km_acumulados NUMERIC) AS $$
    SELECT s.secuencia_numerica, coalesce(h.nombre_hito, p.nombre),
           CASE WHEN h.id_punto IS NOT NULL THEN 'hito' ELSE 'parada' END,
           s.tiempo_desde_anterior, s.distancia,
           sum(s.tiempo_desde_anterior) OVER (ORDER BY s.secuencia_numerica),
           sum(s.distancia) OVER (ORDER BY s.secuencia_numerica)
    FROM secuencia s
    LEFT JOIN hito h ON h.id_punto = s.id_punto
    LEFT JOIN parada p ON p.id_punto = s.id_punto
    WHERE s.id_ruta = p_id_ruta
    ORDER BY 1;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

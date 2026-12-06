-- RutasVenezuela - reportes (REP-01 a REP-06)
-- Son reportes nativos de la app web: cada funcion hace todo el calculo y la app solo dibuja la tabla.
-- Los filtros que no se usan se mandan en NULL.


-- REP-01: afluencia por hito y por mes, con la variacion respecto al mes anterior
CREATE FUNCTION fn_rep_afluencia(p_estado VARCHAR, p_municipio VARCHAR, p_id_categoria INTEGER, p_desde DATE, p_hasta DATE)
RETURNS TABLE (hito VARCHAR, municipio VARCHAR, conservacion VARCHAR, mes TEXT, visitas BIGINT, variacion BIGINT) AS $$
    WITH por_mes AS (
        SELECT h.nombre_hito, h.nombre_municipio, h.estado_conservacion,
               date_trunc('month', v.fecha_hora) AS mes, count(*) AS visitas
        FROM visita v JOIN hito h USING (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
        WHERE (p_estado IS NULL OR h.nombre_estado = p_estado)
          AND (p_municipio IS NULL OR h.nombre_municipio = p_municipio)
          AND (p_id_categoria IS NULL OR EXISTS (
                  SELECT 1 FROM hito_categoria hc
                  WHERE (hc.nombre_estado, hc.nombre_municipio, hc.nombre_parroquia, hc.nombre_hito)
                      = (h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito)
                    AND hc.id_categoria = p_id_categoria))
          AND (p_desde IS NULL OR v.fecha_hora::date >= p_desde)
          AND (p_hasta IS NULL OR v.fecha_hora::date <= p_hasta)
        GROUP BY 1, 2, 3, 4
    )
    SELECT nombre_hito, nombre_municipio, estado_conservacion, to_char(mes, 'YYYY-MM'), visitas,
           visitas - lag(visitas) OVER (PARTITION BY nombre_hito ORDER BY mes)
    FROM por_mes
    ORDER BY nombre_hito, mes;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- REP-02: incidencias por municipio (si es un hito) o por tramo (si es una via)
CREATE FUNCTION fn_rep_incidencias(p_estado VARCHAR, p_municipio VARCHAR, p_severidad VARCHAR, p_estado_operativo VARCHAR,
                                   p_verificacion VARCHAR, p_desde DATE, p_hasta DATE)
RETURNS TABLE (zona VARCHAR, numero_reporte INTEGER, afectado VARCHAR, severidad VARCHAR, estado VARCHAR,
               verificacion VARCHAR, detectada TIMESTAMP, cerrada DATE, dias_resolucion INTEGER, prorroga TEXT) AS $$
    SELECT coalesce(h.nombre_municipio, 'Tramo: ' || v.nombre_tramo), i.numero_reporte,
           coalesce(h.nombre_hito, v.nombre_tramo), i.nivel_severidad, i.estado_operativo, i.estado_verificacion,
           i.fecha_hora_deteccion, i.fecha_cierre, i.fecha_cierre - i.fecha_hora_deteccion::date,
           CASE WHEN i.fecha_prorroga IS NULL THEN 'no' ELSE 'sí, hasta ' || i.fecha_prorroga END
    FROM incidencia i
    LEFT JOIN hito h ON h.id_afectado = i.id_afectado
    LEFT JOIN via v ON v.id_afectado = i.id_afectado
    WHERE (p_estado IS NULL OR h.nombre_estado = p_estado
           OR EXISTS (SELECT 1 FROM hito x WHERE x.id_via = v.id_via AND x.nombre_estado = p_estado))
      AND (p_municipio IS NULL OR h.nombre_municipio = p_municipio
           OR EXISTS (SELECT 1 FROM hito x WHERE x.id_via = v.id_via AND x.nombre_municipio = p_municipio))
      AND (p_severidad IS NULL OR i.nivel_severidad = p_severidad)
      AND (p_estado_operativo IS NULL OR i.estado_operativo = p_estado_operativo)
      AND (p_verificacion IS NULL OR i.estado_verificacion = p_verificacion)
      AND (p_desde IS NULL OR i.fecha_hora_deteccion::date >= p_desde)
      AND (p_hasta IS NULL OR i.fecha_hora_deteccion::date <= p_hasta)
    ORDER BY 1, i.fecha_hora_deteccion;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- REP-03: credenciales por servicio de un comercio
CREATE FUNCTION fn_rep_comercio(p_rif VARCHAR, p_servicio VARCHAR, p_estado_pase VARCHAR, p_desde DATE, p_hasta DATE)
RETURNS TABLE (servicio VARCHAR, emitidas BIGINT, canjeadas BIGINT, beneficiarios BIGINT, monto_total NUMERIC) AS $$
    SELECT s.nombre_servicio, count(c.codigo_verificacion),
           count(c.codigo_verificacion) FILTER (WHERE c.estado_pase = 'canjeado'),
           coalesce(sum(c.cantidad_beneficiarios), 0), coalesce(sum(c.monto_abonado), 0)
    FROM servicio s
    LEFT JOIN credencial c ON c.nombre_servicio = s.nombre_servicio
         AND (p_estado_pase IS NULL OR c.estado_pase = p_estado_pase)
         AND (p_desde IS NULL OR c.fecha_hora_programada::date >= p_desde)
         AND (p_hasta IS NULL OR c.fecha_hora_programada::date <= p_hasta)
    WHERE s.rif_comercio = p_rif AND (p_servicio IS NULL OR s.nombre_servicio = p_servicio)
    GROUP BY s.nombre_servicio
    ORDER BY 5 DESC;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

-- REP-03: experiencias del comercio
CREATE FUNCTION fn_rep_comercio_experiencias(p_rif VARCHAR)
RETURNS TABLE (experiencia VARCHAR, desde DATE, hasta DATE, vigente TEXT, precio NUMERIC, cupo INTEGER, descuento NUMERIC) AS $$
    SELECT e.titulo_representativo, e.fecha_activacion, e.fecha_vencimiento,
           CASE WHEN CURRENT_DATE BETWEEN e.fecha_activacion AND e.fecha_vencimiento THEN 'sí' ELSE 'no' END,
           e.precio_total, e.cupo_maximo, e.porcentaje_descuento
    FROM experiencia e
    WHERE e.rif_comercio = p_rif
    ORDER BY e.fecha_activacion DESC;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- REP-04: experiencias del guia, con su ocupacion
-- Supuesto del equipo: el cupo usado son los beneficiarios de las credenciales canjeadas por ese guia
-- durante la vigencia de la experiencia (CREDENCIAL no apunta a EXPERIENCIA).
CREATE FUNCTION fn_rep_guia(p_registro VARCHAR, p_id_ruta INTEGER, p_vigencia VARCHAR, p_desde DATE, p_hasta DATE)
RETURNS TABLE (experiencia VARCHAR, ruta VARCHAR, desde DATE, hasta DATE, cupo INTEGER, cupo_usado BIGINT,
               ocupacion_pct NUMERIC, calificacion_ruta NUMERIC, evaluaciones_ruta BIGINT) AS $$
    SELECT e.titulo_representativo, fn_nombre_ruta(e.id_ruta), e.fecha_activacion, e.fecha_vencimiento, e.cupo_maximo,
           u.usado, round(100.0 * u.usado / e.cupo_maximo, 1),
           (SELECT round(avg(ev.calificacion), 1) FROM evaluacion ev JOIN ruta_turistica t ON t.id_evaluable = ev.id_evaluable
            WHERE t.id_ruta = e.id_ruta),
           (SELECT count(*) FROM evaluacion ev JOIN ruta_turistica t ON t.id_evaluable = ev.id_evaluable
            WHERE t.id_ruta = e.id_ruta)
    FROM experiencia e
    JOIN guia g ON (g.registro_turistico_nacional, g.codigo_licencia) = (e.registro_turistico_nacional, e.codigo_licencia)
    CROSS JOIN LATERAL (
        SELECT coalesce(sum(c.cantidad_beneficiarios), 0) AS usado FROM credencial c
        WHERE c.id_validador = g.id_validador AND c.estado_pase = 'canjeado'
          AND c.fecha_hora_canje::date BETWEEN e.fecha_activacion AND e.fecha_vencimiento
    ) u
    WHERE e.registro_turistico_nacional = p_registro
      AND (p_id_ruta IS NULL OR e.id_ruta = p_id_ruta)
      AND (p_vigencia IS NULL
           OR (p_vigencia = 'vigente' AND CURRENT_DATE BETWEEN e.fecha_activacion AND e.fecha_vencimiento)
           OR (p_vigencia = 'vencida' AND e.fecha_vencimiento < CURRENT_DATE))
      AND (p_desde IS NULL OR e.fecha_vencimiento >= p_desde)
      AND (p_hasta IS NULL OR e.fecha_activacion <= p_hasta)
    ORDER BY e.fecha_activacion DESC;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- REP-05: historial del visitante (recorridos y visitas)
CREATE FUNCTION fn_rep_historial(p_tipo VARCHAR, p_numero VARCHAR, p_clase VARCHAR, p_completado BOOLEAN,
                                 p_desde DATE, p_hasta DATE)
RETURNS TABLE (fecha TIMESTAMP, clase TEXT, lugar VARCHAR, detalle TEXT) AS $$
    SELECT r.fecha_inicio, 'recorrido', fn_nombre_ruta(r.id_ruta),
           CASE WHEN r.completado THEN 'completado el ' || to_char(r.fecha_fin, 'YYYY-MM-DD HH24:MI')
                WHEN r.fecha_fin IS NULL THEN 'en curso' ELSE 'no completado' END
    FROM recorrido r
    WHERE r.tipo_documento = p_tipo AND r.numero_documento = p_numero
      AND (p_clase IS NULL OR p_clase = 'recorrido')
      AND (p_completado IS NULL OR r.completado = p_completado)
      AND (p_desde IS NULL OR r.fecha_inicio::date >= p_desde)
      AND (p_hasta IS NULL OR r.fecha_inicio::date <= p_hasta)
    UNION ALL
    SELECT v.fecha_hora, 'visita', v.nombre_hito, v.nombre_municipio || ', ' || v.nombre_estado
    FROM visita v
    WHERE v.tipo_documento = p_tipo AND v.numero_documento = p_numero
      AND (p_clase IS NULL OR p_clase = 'visita')
      AND p_completado IS NULL
      AND (p_desde IS NULL OR v.fecha_hora::date >= p_desde)
      AND (p_hasta IS NULL OR v.fecha_hora::date <= p_hasta)
    ORDER BY 1 DESC;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

-- REP-05: progreso del visitante (nivel, insignias y totales)
CREATE FUNCTION fn_rep_progreso(p_tipo VARCHAR, p_numero VARCHAR)
RETURNS TABLE (visitante TEXT, nivel_actual VARCHAR, nivel_desde DATE, descuento NUMERIC, insignias TEXT,
               rutas_completadas BIGINT, hitos_visitados BIGINT) AS $$
    SELECT v.nombres || ' ' || v.apellidos,
           fn_nivel_actual(p_tipo, p_numero),
           (SELECT a.fecha FROM alcanza a WHERE a.tipo_documento = p_tipo AND a.numero_documento = p_numero
              AND a.nombre_nivel = fn_nivel_actual(p_tipo, p_numero)),
           fn_descuento_visitante(p_tipo, p_numero),
           (SELECT string_agg(c.nombre_coleccion || ' (' || cp.fecha || ')', ', ')
            FROM completa cp JOIN coleccion c USING (nombre_coleccion)
            WHERE cp.tipo_documento = p_tipo AND cp.numero_documento = p_numero),
           (SELECT count(DISTINCT r.id_ruta) FROM recorrido r
            WHERE r.tipo_documento = p_tipo AND r.numero_documento = p_numero AND r.completado),
           (SELECT count(DISTINCT (vi.nombre_estado, vi.nombre_municipio, vi.nombre_parroquia, vi.nombre_hito)) FROM visita vi
            WHERE vi.tipo_documento = p_tipo AND vi.numero_documento = p_numero)
    FROM visitante v
    WHERE v.tipo_documento = p_tipo AND v.numero_documento = p_numero;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- REP-06: rutas mejor evaluadas, con su posicion dentro del municipio
CREATE FUNCTION fn_rep_mejores_rutas(p_estado VARCHAR, p_municipio VARCHAR, p_id_categoria INTEGER, p_tipo VARCHAR,
                                     p_minimo INTEGER, p_desde DATE, p_hasta DATE)
RETURNS TABLE (posicion BIGINT, ruta VARCHAR, tipo TEXT, estado VARCHAR, municipio VARCHAR, categorias TEXT, calificacion NUMERIC,
               seguridad NUMERIC, evaluaciones BIGINT, verificadas_pct NUMERIC) AS $$
    WITH datos AS (
        SELECT r.ruta, r.tipo, r.estado, r.municipio, r.categorias,
               round(avg(e.calificacion), 2) AS calificacion,
               round(avg(e.indice_seguridad_percibida), 2) AS seguridad,
               count(*) AS evaluaciones,
               round(100.0 * count(*) FILTER (WHERE e.marca_verificacion) / count(*), 1) AS verificadas
        FROM v_rutas r JOIN evaluacion e ON e.id_evaluable = r.id_evaluable
        WHERE (p_estado IS NULL OR r.estado = p_estado)
          AND (p_municipio IS NULL OR r.municipio = p_municipio)
          AND (p_tipo IS NULL OR r.tipo = p_tipo)
          AND (p_id_categoria IS NULL OR EXISTS (SELECT 1 FROM ruta_categoria rc
                                                 WHERE rc.id_ruta = r.id AND rc.id_categoria = p_id_categoria))
          AND (p_desde IS NULL OR e.fecha_emision >= p_desde)
          AND (p_hasta IS NULL OR e.fecha_emision <= p_hasta)
        GROUP BY r.ruta, r.tipo, r.estado, r.municipio, r.categorias
        HAVING count(*) >= coalesce(p_minimo, 1)
    )
    SELECT rank() OVER (PARTITION BY estado, municipio ORDER BY calificacion DESC), ruta, tipo, estado, municipio,
           categorias, calificacion, seguridad, evaluaciones, verificadas
    FROM datos
    ORDER BY estado, municipio, 1;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- Panel de indicadores de la pagina de inicio (numeros generales, sin datos de personas)
CREATE FUNCTION fn_indicadores() RETURNS TABLE (indicador TEXT, valor TEXT) AS $$
    SELECT 'Hitos', count(*)::text FROM hito
    UNION ALL SELECT 'Rutas turísticas', count(*)::text FROM ruta_turistica
    UNION ALL SELECT 'Paradas activas', count(*)::text FROM parada WHERE estado_disponibilidad = 'activa'
    UNION ALL SELECT 'Visitantes registrados', count(*)::text FROM visitante
    UNION ALL SELECT 'Visitas registradas', count(*)::text FROM visita
    UNION ALL SELECT 'Credenciales canjeadas', count(*)::text FROM credencial WHERE estado_pase = 'canjeado'
    UNION ALL SELECT 'Incidencias activas', count(*)::text FROM incidencia WHERE estado_operativo = 'activo'
    UNION ALL SELECT 'Evaluaciones verificadas',
              coalesce(round(100.0 * count(*) FILTER (WHERE marca_verificacion) / nullif(count(*), 0)), 0) || ' %'
              FROM evaluacion;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;

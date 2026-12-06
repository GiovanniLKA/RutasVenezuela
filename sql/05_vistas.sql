-- RutasVenezuela - vistas de los listados y funcion de paginado, busqueda y orden
-- Cada tabla que muestra la app es una de estas vistas. La app no consulta las vistas directo:
-- llama a fn_tabla, que busca, ordena y pagina dentro de la base.
-- Cada rol recibe SELECT solo sobre sus vistas (09_seguridad.sql).


-- Usuario que inicio sesion en la app (la app lo guarda al abrir la conexion con set_config)
CREATE FUNCTION fn_usuario_actual() RETURNS INTEGER AS $$
    SELECT nullif(current_setting('rv.id_usuario', true), '')::integer;
$$ LANGUAGE sql STABLE;

-- Promedio de calificaciones de una ruta o hito
CREATE FUNCTION fn_promedio(p_id_evaluable INTEGER) RETURNS NUMERIC AS $$
    SELECT round(avg(calificacion), 1) FROM evaluacion WHERE id_evaluable = p_id_evaluable;
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- Listado generico: busca en todas las columnas, ordena por la columna pedida y pagina.
-- p_orden nulo = ordenar por la primera columna (fn_columnas, mas abajo).
CREATE FUNCTION fn_tabla(
    p_vista  VARCHAR,
    p_buscar VARCHAR,
    p_orden  VARCHAR,
    p_desc   BOOLEAN,
    p_pagina INTEGER,
    p_tamano INTEGER
) RETURNS TABLE (fila JSON, total BIGINT) AS $$
BEGIN
    IF NOT has_table_privilege(p_vista, 'SELECT') THEN
        RAISE EXCEPTION 'No tiene permiso para ver %', p_vista;
    END IF;
    RETURN QUERY EXECUTE format(
        'SELECT row_to_json(v), count(*) OVER () FROM %I v
         WHERE v::text ILIKE $1
         ORDER BY v.%s %s NULLS LAST
         LIMIT $2 OFFSET $3',
        p_vista, quote_ident(coalesce(p_orden, (SELECT columna FROM fn_columnas(p_vista) LIMIT 1))),
        CASE WHEN p_desc THEN 'DESC' ELSE 'ASC' END)
    USING '%' || coalesce(p_buscar, '') || '%', p_tamano, (greatest(p_pagina, 1) - 1) * p_tamano;
END;
$$ LANGUAGE plpgsql;

-- Lo mismo, pero sobre el resultado de una consulta o reporte (una funcion que devuelve una tabla).
-- Los argumentos llegan como texto y PostgreSQL los convierte al tipo de cada parametro.
-- Sin columna de orden se respeta el orden en que la funcion devuelve las filas (WITH ORDINALITY).
-- Corre con los permisos de quien llama: si no tiene EXECUTE sobre esa funcion, falla.
CREATE FUNCTION fn_tabla_funcion(
    p_funcion    VARCHAR,
    p_argumentos TEXT[],
    p_buscar     VARCHAR,
    p_orden      VARCHAR,
    p_desc       BOOLEAN,
    p_pagina     INTEGER,
    p_tamano     INTEGER
) RETURNS TABLE (fila JSON, total BIGINT) AS $$
DECLARE
    v_argumentos TEXT;
BEGIN
    SELECT string_agg(quote_nullable(a), ', ' ORDER BY n) INTO v_argumentos
    FROM unnest(p_argumentos) WITH ORDINALITY AS t(a, n);

    RETURN QUERY EXECUTE format(
        'SELECT (to_jsonb(f) - ''ordinality'')::json, count(*) OVER () FROM %I(%s) WITH ORDINALITY f
         WHERE f::text ILIKE $1
         ORDER BY f.%s %s NULLS LAST
         LIMIT $2 OFFSET $3',
        p_funcion, coalesce(v_argumentos, ''),
        quote_ident(coalesce(p_orden, 'ordinality')),
        CASE WHEN p_desc THEN 'DESC' ELSE 'ASC' END)
    USING '%' || coalesce(p_buscar, '') || '%', p_tamano, (greatest(p_pagina, 1) - 1) * p_tamano;
END;
$$ LANGUAGE plpgsql;

-- Columnas de una vista o de una funcion que devuelve tabla, en orden
-- (la app las usa para dibujar los encabezados aunque no haya filas)
CREATE FUNCTION fn_columnas(p_nombre VARCHAR) RETURNS TABLE (columna VARCHAR) AS $$
    SELECT column_name::varchar FROM (
        SELECT c.column_name, c.ordinal_position AS posicion FROM information_schema.columns c
        WHERE c.table_schema = 'public' AND c.table_name = p_nombre
        UNION ALL
        SELECT t.nombre, t.posicion FROM pg_proc p,
               unnest(p.proargnames, p.proargmodes::text[]) WITH ORDINALITY AS t(nombre, modo, posicion)
        WHERE p.proname = p_nombre AND t.modo = 't'
    ) x
    ORDER BY posicion;
$$ LANGUAGE sql STABLE;

-- Valores permitidos de una columna, sacados de su CHECK de dominio (DOM_tabla__columna).
-- Asi la app arma sus listas desplegables sin repetir los dominios.
CREATE FUNCTION fn_opciones(p_tabla VARCHAR, p_columna VARCHAR) RETURNS TABLE (valor TEXT) AS $$
    SELECT m[1]
    FROM pg_constraint c, regexp_matches(pg_get_constraintdef(c.oid), '''([^'']+)''', 'g') AS m
    WHERE c.conname = lower('dom_' || p_tabla || '__' || p_columna);
$$ LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public;


-- ===== Catalogo (lo ve cualquiera) =====

CREATE VIEW v_hitos AS
SELECT h.id_evaluable AS id, h.nombre_hito AS hito, h.nombre_estado AS estado, h.nombre_municipio AS municipio,
       h.nombre_parroquia AS parroquia, h.estado_operativo, CASE WHEN h.libre_acceso THEN 'sí' ELSE 'no' END AS libre_acceso,
       h.estado_conservacion AS conservacion,
       (SELECT string_agg(c.nombre, ', ' ORDER BY c.nombre) FROM hito_categoria hc
        JOIN categoria c ON c.id_categoria = hc.id_categoria
        WHERE (hc.nombre_estado, hc.nombre_municipio, hc.nombre_parroquia, hc.nombre_hito)
            = (h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito)) AS categorias,
       fn_promedio(h.id_evaluable) AS calificacion
FROM hito h;

CREATE VIEW v_rutas AS
SELECT t.id_ruta AS id, coalesce(f.nombre_ruta, d.nombre_ruta) AS ruta,
       CASE WHEN f.id_ruta IS NOT NULL THEN 'fija' ELSE 'dinámica' END AS tipo,
       coalesce(f.nombre_estado, d.nombre_estado) AS estado, coalesce(f.nombre_municipio, d.nombre_municipio) AS municipio,
       t.duracion_estimada AS duracion_min, t.mejor_horario_inicio AS mejor_horario, t.nivel_dificultad AS dificultad,
       (SELECT string_agg(c.nombre, ', ' ORDER BY c.nombre) FROM ruta_categoria rc
        JOIN categoria c ON c.id_categoria = rc.id_categoria WHERE rc.id_ruta = t.id_ruta) AS categorias,
       (SELECT count(*) FROM secuencia s WHERE s.id_ruta = t.id_ruta) AS puntos,
       fn_promedio(t.id_evaluable) AS calificacion,
       t.id_evaluable
FROM ruta_turistica t
LEFT JOIN ruta_fija f ON f.id_ruta = t.id_ruta
LEFT JOIN ruta_dinamica d ON d.id_ruta = t.id_ruta;

-- Puntos de una ruta en orden (hito o parada)
CREATE VIEW v_secuencias AS
SELECT s.id_ruta, fn_nombre_ruta(s.id_ruta) AS ruta, s.secuencia_numerica AS orden,
       coalesce(h.nombre_hito, p.nombre) AS punto, CASE WHEN h.id_punto IS NOT NULL THEN 'hito' ELSE 'parada' END AS tipo,
       s.tiempo_desde_anterior AS minutos, s.distancia AS km
FROM secuencia s
LEFT JOIN hito h ON h.id_punto = s.id_punto
LEFT JOIN parada p ON p.id_punto = s.id_punto;

-- Puntos que se pueden usar para armar rutas
CREATE VIEW v_puntos AS
SELECT h.id_punto AS id, 'Hito: ' || h.nombre_hito AS punto, h.nombre_estado AS estado, h.nombre_municipio AS municipio
FROM hito h WHERE h.id_punto IS NOT NULL
UNION ALL
SELECT p.id_punto, 'Parada: ' || p.nombre, NULL, NULL
FROM parada p WHERE p.id_punto IS NOT NULL;

CREATE VIEW v_paradas AS
SELECT p.codigo_terminal AS id, p.nombre AS parada, p.modalidad_transporte AS modalidad, p.estado_disponibilidad AS estado,
       p.tarifa_basica AS tarifa, p.hora_apertura AS abre, p.hora_cierre AS cierra, p.frecuencia_promedio AS frecuencia_min,
       (SELECT string_agg(v.nombre_tramo || ' (' || v.estado || ')', ', ') FROM parada_via pv
        JOIN via v ON v.id_via = pv.id_via WHERE pv.codigo_terminal = p.codigo_terminal) AS vias
FROM parada p;

CREATE VIEW v_vias AS
SELECT v.id_via AS id, v.nombre_tramo AS tramo, v.tipo, v.estado, v.condiciones_terreno AS condiciones,
       (SELECT string_agg(m.modo_recorrido, ', ') FROM via_modo m WHERE m.id_via = v.id_via) AS modos,
       v.id_afectado
FROM via v;

CREATE VIEW v_categorias AS
SELECT c.id_categoria AS id, c.nombre AS categoria,
       (SELECT count(*) FROM hito_categoria hc WHERE hc.id_categoria = c.id_categoria) AS hitos,
       (SELECT count(*) FROM ruta_categoria rc WHERE rc.id_categoria = c.id_categoria) AS rutas
FROM categoria c;

CREATE VIEW v_eventos AS
SELECT e.id_evento AS id, e.nombre AS evento, e.nombre_hito AS hito, e.nombre_municipio AS municipio,
       e.fecha_inicio AS inicio, e.fecha_fin AS fin
FROM evento_temporal e;

CREATE VIEW v_servicios AS
SELECT s.nombre_servicio AS id, s.tipologia, c.razon_social AS comercio, c.hora_apertura AS abre, c.hora_cierre AS cierra
FROM servicio s JOIN comercio c ON c.rif = s.rif_comercio;

CREATE VIEW v_experiencias_vigentes AS
SELECT e.titulo_representativo AS experiencia, fn_nombre_ruta(e.id_ruta) AS ruta, c.razon_social AS comercio,
       e.precio_total AS precio, e.porcentaje_descuento AS descuento, e.cupo_maximo AS cupo,
       e.fecha_activacion AS desde, e.fecha_vencimiento AS hasta, e.codigo_promocional AS codigo
FROM experiencia e JOIN comercio c ON c.rif = e.rif_comercio
WHERE CURRENT_DATE BETWEEN e.fecha_activacion AND e.fecha_vencimiento;

CREATE VIEW v_evaluaciones AS
SELECT ev.codigo_resena AS id, coalesce(h.nombre_hito, fn_nombre_ruta(t.id_ruta)) AS evaluado,
       CASE WHEN h.id_evaluable IS NOT NULL THEN 'hito' ELSE 'ruta' END AS tipo,
       ev.calificacion, ev.indice_seguridad_percibida AS seguridad, ev.opinion_textual AS opinion,
       ev.fecha_emision AS fecha, CASE WHEN ev.marca_verificacion THEN 'verificada' ELSE 'no verificada' END AS marca
FROM evaluacion ev
LEFT JOIN hito h ON h.id_evaluable = ev.id_evaluable
LEFT JOIN ruta_turistica t ON t.id_evaluable = ev.id_evaluable;


-- Hitos y vias que pueden tener incidencias
CREATE VIEW v_afectados AS
SELECT h.id_afectado AS id, 'Hito: ' || h.nombre_hito AS afectado, h.nombre_municipio AS municipio FROM hito h
UNION ALL
SELECT v.id_afectado, 'Vía: ' || v.nombre_tramo, NULL FROM via v;


-- Lo que se puede evaluar: hitos y rutas (con su id_evaluable)
CREATE VIEW v_evaluables AS
SELECT h.id_evaluable AS id, 'Hito: ' || h.nombre_hito AS evaluable FROM hito h
UNION ALL
SELECT t.id_evaluable, 'Ruta: ' || fn_nombre_ruta(t.id_ruta) FROM ruta_turistica t;

CREATE VIEW v_comercios AS
SELECT c.rif AS id, c.razon_social AS comercio, c.categoria_comercial AS categoria, c.hora_apertura AS abre,
       c.hora_cierre AS cierra
FROM comercio c;

CREATE VIEW v_guias AS
SELECT g.registro_turistico_nacional AS id, g.codigo_licencia AS licencia, g.zona_geografica_asignada AS zona,
       g.anios_trayectoria AS anios, g.tarifa_horaria AS tarifa,
       (SELECT string_agg(i.idioma, ', ') FROM guia_idioma i
        WHERE (i.registro_turistico_nacional, i.codigo_licencia) = (g.registro_turistico_nacional, g.codigo_licencia)) AS idiomas
FROM guia g;


-- ===== Administracion =====

CREATE VIEW v_territorio AS
SELECT p.nombre_estado AS estado, p.nombre_municipio AS municipio, p.nombre_parroquia AS parroquia,
       (SELECT count(*) FROM hito h WHERE (h.nombre_estado, h.nombre_municipio, h.nombre_parroquia)
                                        = (p.nombre_estado, p.nombre_municipio, p.nombre_parroquia)) AS hitos
FROM parroquia p;

CREATE VIEW v_puntos_anclaje AS
SELECT a.id_anclaje AS id, a.nombre_hito AS hito, a.id_recurso_3d AS recurso_3d, a.latitud, a.longitud,
       a.azimut, a.radio_activacion AS radio_m
FROM punto_anclaje a;

CREATE VIEW v_usuarios AS
SELECT id_usuario AS id, 'visitante' AS actor, tipo_documento || ' ' || numero_documento AS identificador,
       nombres || ' ' || apellidos AS nombre FROM visitante
UNION ALL
SELECT id_usuario, 'guía', registro_turistico_nacional, zona_geografica_asignada FROM guia
UNION ALL
SELECT id_usuario, 'comercio', rif, razon_social FROM comercio
UNION ALL
SELECT id_usuario, 'institución', rif, denominacion_oficial FROM institucion
UNION ALL
SELECT id_usuario, 'administrador', usuario, nombre FROM administrador;

CREATE VIEW v_niveles AS
SELECT n.nombre_nivel AS id, n.minimo_rutas, n.minimo_hitos, n.porcentaje_descuento AS descuento,
       (SELECT count(*) FROM alcanza a WHERE a.nombre_nivel = n.nombre_nivel) AS visitantes
FROM nivel n;

CREATE VIEW v_colecciones AS
SELECT c.nombre_coleccion AS id, c.descripcion, i.denominacion_oficial AS institucion,
       (SELECT string_agg(ct.nombre_hito, ', ') FROM contiene ct WHERE ct.nombre_coleccion = c.nombre_coleccion) AS hitos,
       (SELECT count(*) FROM completa cp WHERE cp.nombre_coleccion = c.nombre_coleccion) AS completada_por
FROM coleccion c JOIN institucion i ON i.rif = c.rif_institucion;

CREATE VIEW v_incidencias AS
SELECT i.numero_reporte AS id, coalesce(h.nombre_hito, v.nombre_tramo) AS afectado,
       CASE WHEN h.id_afectado IS NOT NULL THEN 'hito' ELSE 'vía' END AS tipo,
       i.nivel_severidad AS severidad, i.estado_operativo AS estado, i.estado_verificacion AS verificacion,
       i.fecha_hora_deteccion AS detectada, coalesce(i.fecha_prorroga, i.fecha_estimada_resolucion) AS resolver_antes_de,
       i.fecha_cierre AS cerrada, i.narrativa
FROM incidencia i
LEFT JOIN hito h ON h.id_afectado = i.id_afectado
LEFT JOIN via v ON v.id_afectado = i.id_afectado;

CREATE VIEW v_credenciales AS
SELECT c.codigo_verificacion AS id, v.nombres || ' ' || v.apellidos AS visitante,
       coalesce(c.nombre_hito, c.nombre_servicio) AS destino, c.fecha_hora_programada AS programada,
       c.cantidad_beneficiarios AS beneficiarios, c.monto_abonado AS monto, c.estado_pase AS estado,
       c.fecha_hora_canje AS canjeada
FROM credencial c JOIN visitante v USING (tipo_documento, numero_documento);

CREATE VIEW v_experiencias AS
SELECT e.titulo_representativo AS experiencia, e.fecha_activacion AS desde, e.fecha_vencimiento AS hasta,
       fn_nombre_ruta(e.id_ruta) AS ruta, c.razon_social AS comercio, e.registro_turistico_nacional AS guia,
       e.precio_total AS precio, e.cupo_maximo AS cupo, e.porcentaje_descuento AS descuento
FROM experiencia e JOIN comercio c ON c.rif = e.rif_comercio;


-- ===== Lo de cada usuario (filtran por el usuario que inicio sesion) =====

CREATE VIEW v_mis_credenciales AS
SELECT c.codigo_verificacion AS id, coalesce(c.nombre_hito, c.nombre_servicio) AS destino,
       c.fecha_hora_programada AS programada, c.cantidad_beneficiarios AS beneficiarios,
       c.monto_abonado AS monto, c.estado_pase AS estado, c.fecha_hora_canje AS canjeada
FROM credencial c JOIN visitante v USING (tipo_documento, numero_documento)
WHERE v.id_usuario = fn_usuario_actual();

CREATE VIEW v_mis_recorridos AS
SELECT r.fecha_inicio AS id, fn_nombre_ruta(r.id_ruta) AS ruta, r.fecha_fin AS fin,
       CASE WHEN r.completado THEN 'sí' ELSE 'no' END AS completado
FROM recorrido r JOIN visitante v USING (tipo_documento, numero_documento)
WHERE v.id_usuario = fn_usuario_actual();

CREATE VIEW v_mis_visitas AS
SELECT vi.fecha_hora AS fecha, vi.nombre_hito AS hito, vi.nombre_municipio AS municipio
FROM visita vi JOIN visitante v USING (tipo_documento, numero_documento)
WHERE v.id_usuario = fn_usuario_actual();

CREATE VIEW v_mis_evaluaciones AS
SELECT e.id, e.evaluado, e.tipo, e.calificacion, e.seguridad, e.opinion, e.fecha, e.marca
FROM v_evaluaciones e
JOIN evaluacion ev ON ev.codigo_resena = e.id
JOIN visitante v ON (v.tipo_documento, v.numero_documento) = (ev.tipo_documento, ev.numero_documento)
WHERE v.id_usuario = fn_usuario_actual();

CREATE VIEW v_mis_notificaciones AS
SELECT n.id_notificacion AS id, n.fecha_hora AS fecha, n.mensaje, CASE WHEN n.leida THEN 'sí' ELSE 'no' END AS leida
FROM notificacion n JOIN visitante v USING (tipo_documento, numero_documento)
WHERE v.id_usuario = fn_usuario_actual();

CREATE VIEW v_mis_rutas_seguidas AS
SELECT s.id_ruta AS id, fn_nombre_ruta(s.id_ruta) AS ruta, s.fecha_suscripcion AS desde
FROM sigue s JOIN visitante v USING (tipo_documento, numero_documento)
WHERE v.id_usuario = fn_usuario_actual();

CREATE VIEW v_mis_incidencias AS
SELECT i.* FROM v_incidencias i JOIN incidencia x ON x.numero_reporte = i.id
WHERE x.id_usuario_genera = fn_usuario_actual();

CREATE VIEW v_mis_experiencias AS
SELECT e.* FROM v_experiencias e
JOIN experiencia x ON (x.titulo_representativo, x.fecha_activacion) = (e.experiencia, e.desde)
LEFT JOIN guia g ON (g.registro_turistico_nacional, g.codigo_licencia) = (x.registro_turistico_nacional, x.codigo_licencia)
LEFT JOIN comercio c ON c.rif = x.rif_comercio
WHERE g.id_usuario = fn_usuario_actual() OR c.id_usuario = fn_usuario_actual();

CREATE VIEW v_mis_servicios AS
SELECT s.nombre_servicio AS id, s.tipologia,
       (SELECT count(*) FROM credencial cr WHERE cr.nombre_servicio = s.nombre_servicio) AS credenciales
FROM servicio s JOIN comercio c ON c.rif = s.rif_comercio
WHERE c.id_usuario = fn_usuario_actual();

-- Credenciales que puede canjear un guia o un comercio
CREATE VIEW v_credenciales_por_canjear AS
SELECT c.id, c.visitante, c.destino, c.programada, c.beneficiarios, c.estado
FROM v_credenciales c
WHERE c.estado = 'emitido';

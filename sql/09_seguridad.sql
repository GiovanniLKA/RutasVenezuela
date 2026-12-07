-- RutasVenezuela - seguridad: roles, cuentas de usuario, privilegios de sistema y de objeto
-- Ningun rol tiene permisos sobre las tablas. Leen con SELECT sobre sus vistas y escriben
-- con EXECUTE sobre sus procedimientos (que son SECURITY DEFINER).


-- ===== Inicio de sesion (lo usa la app antes de saber quien es el usuario) =====

-- p_actor: visitante, guia, comercio, institucion o administrador.
-- p_identificador: numero de documento, registro turistico, RIF, RIF o usuario, segun el actor.
-- Devuelve lo que la app necesita para llamar a los procedimientos de ese usuario.
CREATE FUNCTION fn_iniciar_sesion(p_actor VARCHAR, p_identificador VARCHAR, p_contrasena VARCHAR)
RETURNS TABLE (id_usuario INTEGER, actor VARCHAR, nombre TEXT, clave1 VARCHAR, clave2 VARCHAR, id_validador INTEGER) AS $$
DECLARE
    v_filas INTEGER;
BEGIN
    IF p_actor = 'visitante' THEN
        RETURN QUERY SELECT v.id_usuario, p_actor, (v.nombres || ' ' || v.apellidos)::text, v.tipo_documento, v.numero_documento, NULL::integer
                     FROM visitante v JOIN usuario u USING (id_usuario)
                     WHERE v.numero_documento = p_identificador AND u.contrasena = fn_cifrar(p_contrasena);
    ELSIF p_actor = 'guia' THEN
        RETURN QUERY SELECT g.id_usuario, p_actor, ('Guía ' || g.registro_turistico_nacional)::text, g.registro_turistico_nacional, g.codigo_licencia, g.id_validador
                     FROM guia g JOIN usuario u USING (id_usuario)
                     WHERE g.registro_turistico_nacional = p_identificador AND u.contrasena = fn_cifrar(p_contrasena);
    ELSIF p_actor = 'comercio' THEN
        RETURN QUERY SELECT c.id_usuario, p_actor, c.razon_social::text, c.rif, NULL::varchar, c.id_validador
                     FROM comercio c JOIN usuario u USING (id_usuario)
                     WHERE c.rif = p_identificador AND u.contrasena = fn_cifrar(p_contrasena);
    ELSIF p_actor = 'institucion' THEN
        RETURN QUERY SELECT i.id_usuario, p_actor, i.denominacion_oficial::text, i.rif, NULL::varchar, NULL::integer
                     FROM institucion i JOIN usuario u USING (id_usuario)
                     WHERE i.rif = p_identificador AND u.contrasena = fn_cifrar(p_contrasena);
    ELSIF p_actor = 'administrador' THEN
        RETURN QUERY SELECT a.id_usuario, p_actor, a.nombre::text, a.usuario, NULL::varchar, NULL::integer
                     FROM administrador a JOIN usuario u USING (id_usuario)
                     WHERE a.usuario = p_identificador AND u.contrasena = fn_cifrar(p_contrasena);
    END IF;
    GET DIAGNOSTICS v_filas = ROW_COUNT;
    IF v_filas = 0 THEN
        RAISE EXCEPTION 'Usuario o contrasena incorrectos';
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Se quitan los permisos que PostgreSQL da por defecto a todos (PUBLIC) =====

DO $$
BEGIN
    EXECUTE format('REVOKE ALL ON DATABASE %I FROM PUBLIC', current_database());
END;
$$;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;
REVOKE EXECUTE ON ALL PROCEDURES IN SCHEMA public FROM PUBLIC;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;


-- ===== Roles (uno por actor y uno para quien no ha iniciado sesion) =====

-- Si quedaron de una instalacion anterior (por ejemplo, si se borro la base sin 98_borrar_tablas.sql),
-- se borran antes de crearlos otra vez.
DROP USER IF EXISTS app_publico, app_visitante, app_guia, app_comercio, app_institucion, app_administrador, app_tareas;
DROP ROLE IF EXISTS rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador, rol_publico;

CREATE ROLE rol_publico NOLOGIN;
CREATE ROLE rol_visitante NOLOGIN IN ROLE rol_publico;
CREATE ROLE rol_guia NOLOGIN IN ROLE rol_publico;
CREATE ROLE rol_comercio NOLOGIN IN ROLE rol_publico;
CREATE ROLE rol_institucion NOLOGIN IN ROLE rol_publico;
CREATE ROLE rol_administrador NOLOGIN IN ROLE rol_publico;

GRANT USAGE ON SCHEMA public TO rol_publico;


-- ===== rol_publico: catalogo, consultas, inicio de sesion y registro =====

GRANT SELECT ON v_hitos, v_rutas, v_secuencias, v_puntos, v_paradas, v_vias, v_categorias, v_eventos,
                v_servicios, v_experiencias_vigentes, v_evaluaciones, v_afectados, v_evaluables, v_comercios, v_guias,
                v_editar_servicio
TO rol_publico;

GRANT EXECUTE ON FUNCTION fn_tabla, fn_tabla_funcion, fn_columnas, fn_opciones, fn_usuario_actual, fn_nombre_ruta,
                          fn_promedio, fn_distancia, fn_iniciar_sesion, fn_ficha_hito, fn_rutas_del_hito,
                          fn_evaluaciones_hito, fn_secuencia_ruta, fn_rutas_por_zona, fn_servicios_en_ruta,
                          fn_evaluaciones_ruta, fn_recursos_cercanos, fn_paradas_ruta, fn_experiencias_vigentes,
                          fn_indicadores, fn_fila, fn_explicar_error
TO rol_publico;

GRANT EXECUTE ON PROCEDURE sp_registrar_visitante TO rol_publico;


-- ===== rol_visitante =====

GRANT SELECT ON v_mis_credenciales, v_mis_recorridos, v_mis_visitas, v_mis_evaluaciones, v_mis_notificaciones,
                v_mis_rutas_seguidas, v_mis_incidencias, v_editar_evaluacion, v_mis_datos_visitante
TO rol_visitante;

GRANT EXECUTE ON PROCEDURE sp_crear_ruta_dinamica, sp_iniciar_recorrido, sp_terminar_recorrido, sp_registrar_visita,
                           sp_evaluar, sp_modificar_evaluacion, sp_eliminar_evaluacion,
                           sp_comprar_credencial, sp_cancelar_credencial, sp_reportar_incidencia,
                           sp_seguir_ruta, sp_dejar_de_seguir, sp_marcar_leida,
                           sp_modificar_visitante, sp_cambiar_contrasena
TO rol_visitante;

GRANT EXECUTE ON FUNCTION fn_rep_historial, fn_rep_progreso, fn_nivel_actual, fn_descuento_visitante TO rol_visitante;


-- ===== rol_guia =====

GRANT SELECT ON v_mis_experiencias, v_credenciales_por_canjear, v_mis_incidencias, v_editar_experiencia,
                v_mis_datos_guia
TO rol_guia;

GRANT EXECUTE ON PROCEDURE sp_adscribir_guia, sp_quitar_adscripcion, sp_crear_experiencia, sp_modificar_experiencia,
                           sp_eliminar_experiencia, sp_canjear_credencial, sp_reportar_incidencia,
                           sp_modificar_guia, sp_cambiar_contrasena
TO rol_guia;

GRANT EXECUTE ON FUNCTION fn_ver_credencial, fn_rep_guia TO rol_guia;


-- ===== rol_comercio =====

GRANT SELECT ON v_mis_servicios, v_mis_experiencias, v_credenciales_por_canjear, v_editar_experiencia,
                v_mis_datos_comercio
TO rol_comercio;

GRANT EXECUTE ON PROCEDURE sp_crear_servicio, sp_modificar_servicio, sp_eliminar_servicio, sp_crear_experiencia,
                           sp_modificar_experiencia, sp_eliminar_experiencia, sp_canjear_credencial,
                           sp_modificar_comercio, sp_cambiar_contrasena
TO rol_comercio;

GRANT EXECUTE ON FUNCTION fn_ver_credencial, fn_rep_comercio, fn_rep_comercio_experiencias TO rol_comercio;


-- ===== rol_institucion =====

GRANT SELECT ON v_incidencias, v_colecciones, v_mis_incidencias, v_editar_incidencia, v_mis_datos_institucion
TO rol_institucion;

GRANT EXECUTE ON PROCEDURE sp_reportar_incidencia, sp_validar_incidencia, sp_prorrogar_incidencia,
                           sp_cerrar_incidencia, sp_modificar_incidencia, sp_crear_coleccion, sp_eliminar_coleccion,
                           sp_modificar_institucion, sp_cambiar_contrasena
TO rol_institucion;

GRANT EXECUTE ON FUNCTION fn_incidencias_vencidas, fn_rep_afluencia, fn_rep_incidencias, fn_rep_mejores_rutas
TO rol_institucion;


-- ===== rol_administrador: todo el catalogo, los usuarios y los reportes =====

GRANT SELECT ON ALL TABLES IN SCHEMA public TO rol_administrador;
REVOKE SELECT ON usuario FROM rol_administrador;   -- ni el administrador ve las contrasenas cifradas
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA public TO rol_administrador;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO rol_administrador;


-- ===== Cuentas de usuario de la base (una por rol) =====
-- Privilegios de sistema: solo pueden conectarse (LOGIN y CONNECT); no crean bases, roles ni tablas.

CREATE USER app_publico PASSWORD 'publico123' NOSUPERUSER NOCREATEDB NOCREATEROLE IN ROLE rol_publico;
CREATE USER app_visitante PASSWORD 'visitante123' NOSUPERUSER NOCREATEDB NOCREATEROLE IN ROLE rol_visitante;
CREATE USER app_guia PASSWORD 'guia123' NOSUPERUSER NOCREATEDB NOCREATEROLE IN ROLE rol_guia;
CREATE USER app_comercio PASSWORD 'comercio123' NOSUPERUSER NOCREATEDB NOCREATEROLE IN ROLE rol_comercio;
CREATE USER app_institucion PASSWORD 'institucion123' NOSUPERUSER NOCREATEDB NOCREATEROLE IN ROLE rol_institucion;
CREATE USER app_administrador PASSWORD 'administrador123' NOSUPERUSER NOCREATEDB NOCREATEROLE IN ROLE rol_administrador;

-- Cuenta de la tarea programada: solo puede correr sp_tareas_diarias
CREATE USER app_tareas PASSWORD 'tareas123' NOSUPERUSER NOCREATEDB NOCREATEROLE;
GRANT USAGE ON SCHEMA public TO app_tareas;
GRANT EXECUTE ON PROCEDURE sp_tareas_diarias TO app_tareas;

DO $$
BEGIN
    EXECUTE format('GRANT CONNECT ON DATABASE %I TO app_publico, app_visitante, app_guia, app_comercio, app_institucion, app_administrador, app_tareas',
                   current_database());
END;
$$;


-- ===== Ejemplo de REVOKE para la defensa =====
-- Quitarle al visitante el permiso de comprar credenciales, probar que falla y devolverselo:
-- REVOKE EXECUTE ON PROCEDURE sp_comprar_credencial FROM rol_visitante;
-- GRANT EXECUTE ON PROCEDURE sp_comprar_credencial TO rol_visitante;

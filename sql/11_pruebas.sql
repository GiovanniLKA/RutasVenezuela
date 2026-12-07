-- RutasVenezuela - pruebas de los triggers, procedimientos y funciones
-- Se corre despues de 10_datos.sql. Cada prueba muestra OK o FALLO y deshace lo que hizo,
-- asi los datos de prueba quedan igual. Los numeros (ids) son los que deja 10_datos.sql.
--   psql -U postgres -d rutasvenezuela -f sql/11_pruebas.sql
--   pgAdmin: Query Tool sobre la base rutasvenezuela, abrir este archivo y ejecutar (F5); los OK y FALLO salen en la pestana Messages


-- Dos procedimientos de ayuda, temporales (pg_temp se borra al cerrar la sesion).
-- SET CONSTRAINTS ALL IMMEDIATE hace que los triggers diferidos se revisen ya, dentro de la prueba.

-- La sentencia debe ser rechazada por la base
CREATE OR REPLACE PROCEDURE pg_temp.debe_fallar(p_regla TEXT, p_sql TEXT) AS $$
BEGIN
    BEGIN
        EXECUTE p_sql;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE NOTICE 'FALLO  %: la base lo dejo pasar', p_regla;
        RAISE EXCEPTION 'deshacer';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM <> 'deshacer' THEN
            RAISE NOTICE 'OK     % -> %', p_regla, SQLERRM;
        END IF;
    END;
    SET CONSTRAINTS ALL DEFERRED;
END;
$$ LANGUAGE plpgsql;

-- La sentencia debe funcionar y despues la consulta p_verificar debe dar verdadero
CREATE OR REPLACE PROCEDURE pg_temp.debe_funcionar(p_regla TEXT, p_sql TEXT, p_verificar TEXT) AS $$
DECLARE
    v_bien BOOLEAN;
BEGIN
    BEGIN
        EXECUTE p_sql;
        SET CONSTRAINTS ALL IMMEDIATE;
        EXECUTE p_verificar INTO v_bien;
        IF v_bien THEN
            RAISE NOTICE 'OK     %', p_regla;
        ELSE
            RAISE NOTICE 'FALLO  %: no hizo lo esperado', p_regla;
        END IF;
        RAISE EXCEPTION 'deshacer';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM <> 'deshacer' THEN
            RAISE NOTICE 'FALLO  % -> %', p_regla, SQLERRM;
        END IF;
    END;
    SET CONSTRAINTS ALL DEFERRED;
END;
$$ LANGUAGE plpgsql;


DO $$ BEGIN RAISE NOTICE '===== Restricciones con CHECK (01_tablas.sql) ====='; END $$;

CALL pg_temp.debe_fallar('D  dominio del tipo de via', $q$
    UPDATE via SET tipo = 'autopista' WHERE id_via = 1 $q$);
CALL pg_temp.debe_fallar('D19  descuento del nivel entre 0 y 100', $q$
    CALL sp_crear_nivel('Leyenda', 8, 20, 150) $q$);
CALL pg_temp.debe_fallar('R1  vencimiento de la experiencia despues de la activacion', $q$
    UPDATE experiencia SET fecha_vencimiento = fecha_activacion - 1 WHERE titulo_representativo = 'Sabores de Falcón' $q$);
CALL pg_temp.debe_fallar('R7  apertura antes del cierre', $q$
    UPDATE parada SET hora_cierre = '05:00' WHERE codigo_terminal = 'MET-L1-CAP' $q$);
CALL pg_temp.debe_fallar('R8  prorroga sin justificacion', $q$
    UPDATE incidencia SET fecha_prorroga = '2027-06-01', justificacion_prorroga = NULL WHERE numero_reporte = 2 $q$);
CALL pg_temp.debe_fallar('R12  una evaluacion por visitante y ruta', $q$
    CALL sp_evaluar('cédula', '18456789', 22, 1, 1, 'otra vez') $q$);
CALL pg_temp.debe_fallar('R13  credencial de hito y de servicio a la vez', $q$
    CALL sp_comprar_credencial('cédula', '18456789', '2027-01-10 10:00', 1, 5, 1, 'Almuerzo falconiano') $q$);
CALL pg_temp.debe_fallar('R15  fin del evento antes del inicio', $q$
    CALL sp_crear_evento('Evento malo', '2027-01-10', '2027-01-01', 1) $q$);
CALL pg_temp.debe_fallar('R19  recorrido completado sin fecha de fin', $q$
    UPDATE recorrido SET completado = true, fecha_fin = NULL WHERE numero_documento = '15678901' $q$);
CALL pg_temp.debe_fallar('R20  el primer punto con tiempo 0', $q$
    UPDATE secuencia SET tiempo_desde_anterior = 5 WHERE id_ruta = 1 AND secuencia_numerica = 1 $q$);


DO $$ BEGIN RAISE NOTICE '===== Triggers (02_triggers.sql) ====='; END $$;

CALL pg_temp.debe_fallar('T1  estado sin municipios', $q$
    INSERT INTO estado VALUES ('Zulia') $q$);
CALL pg_temp.debe_fallar('T2  municipio sin parroquias', $q$
    INSERT INTO municipio VALUES ('Falcón', 'Carirubana') $q$);
CALL pg_temp.debe_fallar('T3  hito sin categoria', $q$
    CALL sp_crear_hito('Mérida', 'Libertador', 'Milla', 'Hito sin categoría', 'disponible', true, 'buena',
                       8.6, -71.1, 1600, NULL, 1, ARRAY[]::int[], NULL, NULL, NULL) $q$);
CALL pg_temp.debe_fallar('T4  categoria sin hitos', $q$
    CALL sp_crear_categoria('Gastronómico', NULL) $q$);
CALL pg_temp.debe_fallar('R18  hito de libre acceso con horarios', $q$
    CALL sp_crear_hito('Mérida', 'Libertador', 'Milla', 'Hito malo', 'disponible', true, 'buena', 8.6, -71.1, 1600, NULL, 1,
                       ARRAY[1], ARRAY['lunes'], ARRAY['08:00']::time[], ARRAY['12:00']::time[]) $q$);
CALL pg_temp.debe_fallar('T14  parada sin vias', $q$
    CALL sp_crear_parada('BUS-PRUEBA', 'Parada de prueba', 'autobús', 0.5, 'accesible', 8.6, -71.1, 1600, '06:00', '20:00',
                         'activa', 10, 50, true, true, false, false, false, false, ARRAY[]::int[]) $q$);
CALL pg_temp.debe_fallar('R6  parada activa con todas sus vias cerradas', $q$
    UPDATE parada SET estado_disponibilidad = 'activa' WHERE codigo_terminal = 'MET-L1-BA' $q$);
CALL pg_temp.debe_fallar('T5  ruta con un solo punto', $q$
    CALL sp_crear_ruta_fija('Mérida', 'Libertador', 'Ruta mala', 30, '08:00', 'bajo', ARRAY[1], ARRAY[1], ARRAY[0], ARRAY[0]) $q$);
CALL pg_temp.debe_fallar('R4  secuencia con un hueco', $q$
    UPDATE secuencia SET secuencia_numerica = 9 WHERE id_ruta = 1 AND secuencia_numerica = 5 $q$);
CALL pg_temp.debe_fallar('T15  ruta sin categorias', $q$
    CALL sp_crear_ruta_fija('Mérida', 'Libertador', 'Ruta mala', 30, '08:00', 'bajo', ARRAY[]::int[], ARRAY[1, 2], ARRAY[0, 5], ARRAY[0, 1]) $q$);
CALL pg_temp.debe_fallar('R5  el primer hito fuera del municipio de origen', $q$
    CALL sp_crear_ruta_fija('Falcón', 'Miranda', 'Ruta mala', 30, '08:00', 'bajo', ARRAY[1], ARRAY[1, 2], ARRAY[0, 5], ARRAY[0, 1]) $q$);
CALL pg_temp.debe_fallar('R2  hito de la experiencia que no esta en su ruta', $q$
    CALL sp_modificar_experiencia('Sabores de Falcón', '2026-11-20', 'x', 20, 25, 0, '2027-04-30', NULL, ARRAY[1], ARRAY['Almuerzo falconiano']) $q$);
CALL pg_temp.debe_fallar('R3  experiencia sin hitos ni servicios', $q$
    CALL sp_modificar_experiencia('Sabores de Falcón', '2026-11-20', 'x', 20, 25, 0, '2027-04-30', NULL, NULL, NULL) $q$);
CALL pg_temp.debe_fallar('R14  canje fuera del horario del hito', $q$
    DO $d$ DECLARE c VARCHAR; BEGIN
        CALL sp_comprar_credencial('cédula', '15678901', '2026-12-15 07:00', 1, 5, 13, NULL, c);
        CALL sp_canjear_credencial(c, 2, '2026-12-15 07:00');
    END $d$ $q$);
CALL pg_temp.debe_fallar('R14  canje en un dia distinto al programado', $q$
    DO $d$ DECLARE c VARCHAR; BEGIN
        CALL sp_comprar_credencial('cédula', '15678901', '2026-12-15 10:00', 1, 5, 13, NULL, c);
        CALL sp_canjear_credencial(c, 2, '2026-12-16 10:00');
    END $d$ $q$);
CALL pg_temp.debe_fallar('R14  canjear dos veces la misma credencial', $q$
    DO $d$ DECLARE c VARCHAR; BEGIN
        CALL sp_comprar_credencial('cédula', '15678901', '2026-12-15 10:00', 1, 5, 13, NULL, c);
        CALL sp_canjear_credencial(c, 2, '2026-12-15 10:00');
        CALL sp_canjear_credencial(c, 2, '2026-12-15 10:30');
    END $d$ $q$);
CALL pg_temp.debe_fallar('R9  el administrador no reporta incidencias', $q$
    CALL sp_reportar_incidencia(23, 1, '2026-11-30 10:00', '2026-12-05', 'prueba', 'bajo') $q$);
CALL pg_temp.debe_funcionar('R10  la incidencia de un visitante nace preliminar', $q$
    CALL sp_reportar_incidencia(1, 1, '2026-11-30 10:00', '2026-12-05', 'Prueba de visitante', 'bajo') $q$, $q$
    SELECT estado_verificacion = 'preliminar' FROM incidencia WHERE narrativa = 'Prueba de visitante' $q$);
CALL pg_temp.debe_fallar('R10  confirmarla sin que la valide una institucion', $q$
    UPDATE incidencia SET estado_verificacion = 'confirmado' WHERE numero_reporte = 4 $q$);
CALL pg_temp.debe_funcionar('R17  la incidencia de una institucion nace confirmada', $q$
    CALL sp_reportar_incidencia(21, 1, '2026-11-30 10:00', '2026-12-05', 'Prueba de institución', 'bajo') $q$, $q$
    SELECT estado_verificacion = 'confirmado' FROM incidencia WHERE narrativa = 'Prueba de institución' $q$);
CALL pg_temp.debe_fallar('R16  la cierra una institucion que no la valido ni la genero', $q$
    CALL sp_cerrar_incidencia(2, 'G-20000203-6') $q$);
CALL pg_temp.debe_funcionar('R16  la cierra la institucion que la valido', $q$
    CALL sp_cerrar_incidencia(2, 'G-20000102-3') $q$, $q$
    SELECT estado_operativo = 'resuelto' FROM incidencia WHERE numero_reporte = 2 $q$);
CALL pg_temp.debe_funcionar('Marca de verificacion: verdadera si visito el hito antes de evaluar', $q$
    CALL sp_evaluar('cédula', '12345678', 1, 5, 5, 'Prueba con visita', '2026-11-30') $q$, $q$
    SELECT marca_verificacion FROM evaluacion WHERE opinion_textual = 'Prueba con visita' $q$);
CALL pg_temp.debe_funcionar('Marca de verificacion: falsa si nunca lo visito', $q$
    CALL sp_evaluar('cédula', '12345678', 19, 3, 3, 'Prueba sin visita', '2026-11-30') $q$, $q$
    SELECT NOT marca_verificacion FROM evaluacion WHERE opinion_textual = 'Prueba sin visita' $q$);
CALL pg_temp.debe_fallar('T7  un punto de itinerario no es hito y parada a la vez', $q$
    UPDATE parada SET id_punto = 1 WHERE codigo_terminal = 'MET-L1-CAP' $q$);
CALL pg_temp.debe_fallar('T9  un validador no es guia y comercio a la vez', $q$
    UPDATE comercio SET id_validador = 1 WHERE rif = 'J-30123456-7' $q$);
CALL pg_temp.debe_fallar('T12  un usuario no es dos actores a la vez', $q$
    UPDATE guia SET id_usuario = 1 WHERE registro_turistico_nacional = 'RTN-MER-0001' $q$);


DO $$ BEGIN RAISE NOTICE '===== Innovaciones (03_innovaciones.sql) ====='; END $$;

CALL pg_temp.debe_fallar('T6  coleccion con un solo hito', $q$
    CALL sp_crear_coleccion('Colección mala', 'x', 'x.png', 'G-20000001-0', ARRAY[1]) $q$);
CALL pg_temp.debe_funcionar('FVA-01  el visitante sube de nivel al completar rutas y visitar hitos', $q$
    DO $d$ BEGIN
        CALL sp_iniciar_recorrido('cédula', '12345678', 1, '2026-11-29 08:00');
        CALL sp_registrar_visita('cédula', '12345678', 4, '2026-11-29 09:00');
        CALL sp_terminar_recorrido('cédula', '12345678', '2026-11-29 08:00', true, '2026-11-29 10:00');
    END $d$ $q$, $q$
    SELECT EXISTS (SELECT 1 FROM alcanza WHERE numero_documento = '12345678' AND nombre_nivel = 'Explorador') $q$);
CALL pg_temp.debe_funcionar('FVA-02  al visitar el ultimo hito de una coleccion gana la insignia', $q$
    DO $d$ BEGIN
        CALL sp_registrar_visita('pasaporte', 'DE7654321', 3, '2026-11-29 10:00');
    END $d$ $q$, $q$
    SELECT EXISTS (SELECT 1 FROM completa WHERE numero_documento = 'DE7654321' AND nombre_coleccion = 'Andes merideños') $q$);
CALL pg_temp.debe_funcionar('FVA-03  una incidencia confirmada avisa a quien sigue la ruta', $q$
    CALL sp_validar_incidencia(6, 'G-20000203-6') $q$, $q$
    SELECT EXISTS (SELECT 1 FROM notificacion WHERE numero_reporte = 6 AND numero_documento = '27345678') $q$);
CALL pg_temp.debe_funcionar('FVA-01  la compra aplica el descuento del nivel (Viajero, 10%)', $q$
    CALL sp_comprar_credencial('cédula', '18456789', '2027-03-01 10:00', 1, 100, 1, NULL) $q$, $q$
    SELECT monto_abonado = 90 FROM credencial WHERE numero_documento = '18456789' AND fecha_hora_programada = '2027-03-01 10:00' $q$);


DO $$ BEGIN RAISE NOTICE '===== Procedimientos de modificacion y borrado (04_procedimientos.sql) ====='; END $$;

CALL pg_temp.debe_funcionar('sp_modificar_hito cambia los datos y reemplaza categorias y horarios', $q$
    CALL sp_modificar_hito(2, 'en restauración', false, 'regular', 8.5978, -71.1442, 1605, 42, 1, ARRAY[2],
                           ARRAY['domingo'], ARRAY['07:00']::time[], ARRAY['12:00']::time[]) $q$, $q$
    SELECT (SELECT estado_operativo = 'en restauración' FROM hito WHERE id_evaluable = 2)
       AND (SELECT count(*) = 1 FROM hito_horario WHERE nombre_hito = 'Catedral Basílica de Mérida') $q$);
CALL pg_temp.debe_fallar('sp_eliminar_hito no borra un hito que esta en uso', $q$
    CALL sp_eliminar_hito(1) $q$);
CALL pg_temp.debe_funcionar('sp_eliminar_hito borra un hito sin uso (y sus filas de categoria)', $q$
    DO $d$ DECLARE v INTEGER; BEGIN
        CALL sp_crear_hito('Falcón', 'Colina', 'La Vela de Coro', 'Hito de prueba', 'disponible', true, 'buena',
                           11.46, -69.56, 3, NULL, 13, ARRAY[1], NULL, NULL, NULL, v);
        CALL sp_eliminar_hito(v);
    END $d$ $q$, $q$
    SELECT NOT EXISTS (SELECT 1 FROM hito WHERE nombre_hito = 'Hito de prueba') $q$);
CALL pg_temp.debe_funcionar('sp_cancelar_credencial deja la credencial cancelada', $q$
    DO $d$ DECLARE c VARCHAR; BEGIN
        CALL sp_comprar_credencial('cédula', '18456789', '2027-04-01 10:00', 1, 5, 1, NULL, c);
        CALL sp_cancelar_credencial(c);
    END $d$ $q$, $q$
    SELECT estado_pase = 'cancelado' FROM credencial WHERE fecha_hora_programada = '2027-04-01 10:00' $q$);
CALL pg_temp.debe_funcionar('sp_modificar_parada cambia las vias de la parada', $q$
    CALL sp_modificar_parada('MET-L1-LH', 'Metro La Hoyada', 'metro', 0.50, 'accesible con ascensor', 10.502, -66.911, 905,
                             '05:30', '23:00', 'activa', 4, 1100, true, true, true, true, false, false, ARRAY[7, 8]) $q$, $q$
    SELECT count(*) = 2 FROM parada_via WHERE codigo_terminal = 'MET-L1-LH' $q$);
CALL pg_temp.debe_funcionar('sp_tareas_diarias vence las credenciales cuyo dia ya paso', $q$
    DO $d$ DECLARE c VARCHAR; BEGIN
        CALL sp_comprar_credencial('cédula', '18456789', '2026-11-01 10:00', 1, 5, 1, NULL, c);
        CALL sp_tareas_diarias();
    END $d$ $q$, $q$
    SELECT estado_pase = 'vencido' FROM credencial WHERE fecha_hora_programada = '2026-11-01 10:00' AND numero_documento = '18456789' $q$);


DO $$ BEGIN RAISE NOTICE '===== Consultas y reportes (06_consultas.sql y 07_reportes.sql) ====='; END $$;
DO $$ BEGIN RAISE NOTICE 'Cada una debe devolver filas con los datos de prueba.'; END $$;

SELECT 'CON-01 ficha del hito' AS funcion, count(*) AS filas FROM fn_ficha_hito(2)
UNION ALL SELECT 'CON-01 rutas del hito', count(*) FROM fn_rutas_del_hito(1)
UNION ALL SELECT 'CON-01 evaluaciones del hito', count(*) FROM fn_evaluaciones_hito(2)
UNION ALL SELECT 'CON-02 rutas por zona', count(*) FROM fn_rutas_por_zona('Mérida', NULL, NULL)
UNION ALL SELECT 'CON-03 servicios en la ruta', count(*) FROM fn_servicios_en_ruta(1, 'gastronomía', 1000)
UNION ALL SELECT 'CON-04 evaluaciones de la ruta', count(*) FROM fn_evaluaciones_ruta(1)
UNION ALL SELECT 'CON-05 recursos 3D cercanos', count(*) FROM fn_recursos_cercanos(8.59801, -71.14501)
UNION ALL SELECT 'CON-06 paradas de la ruta', count(*) FROM fn_paradas_ruta(4)
UNION ALL SELECT 'CON-07 experiencias vigentes', count(*) FROM fn_experiencias_vigentes(1)
UNION ALL SELECT 'R11 incidencias vencidas', count(*) FROM fn_incidencias_vencidas()
UNION ALL SELECT 'REP-01 afluencia por hito', count(*) FROM fn_rep_afluencia(NULL, NULL, NULL, NULL, NULL)
UNION ALL SELECT 'REP-02 incidencias', count(*) FROM fn_rep_incidencias(NULL, NULL, NULL, NULL, NULL, NULL, NULL)
UNION ALL SELECT 'REP-03 credenciales del comercio', count(*) FROM fn_rep_comercio('J-30123456-7', NULL, NULL, NULL, NULL)
UNION ALL SELECT 'REP-03 experiencias del comercio', count(*) FROM fn_rep_comercio_experiencias('J-30123456-7')
UNION ALL SELECT 'REP-04 experiencias del guia', count(*) FROM fn_rep_guia('RTN-MER-0001', NULL, NULL, NULL, NULL)
UNION ALL SELECT 'REP-05 historial del visitante', count(*) FROM fn_rep_historial('cédula', '18456789', NULL, NULL, NULL, NULL)
UNION ALL SELECT 'REP-05 progreso del visitante', count(*) FROM fn_rep_progreso('cédula', '18456789')
UNION ALL SELECT 'REP-06 rutas mejor evaluadas', count(*) FROM fn_rep_mejores_rutas(NULL, NULL, NULL, NULL, 1, NULL, NULL);


DO $$ BEGIN RAISE NOTICE '===== Seguridad (09_seguridad.sql) ====='; END $$;

SET ROLE app_visitante;
CALL pg_temp.debe_fallar('Un visitante no puede leer las tablas directamente', $q$
    SELECT * FROM usuario $q$);
CALL pg_temp.debe_fallar('Un visitante no puede insertar sin pasar por un procedimiento', $q$
    INSERT INTO sigue VALUES ('cédula', '18456789', 3, CURRENT_DATE) $q$);
CALL pg_temp.debe_fallar('Un visitante no puede validar incidencias (eso es de las instituciones)', $q$
    CALL sp_validar_incidencia(4, 'G-20000001-0') $q$);
CALL pg_temp.debe_funcionar('Un visitante si puede seguir una ruta con su procedimiento', $q$
    CALL sp_seguir_ruta('cédula', '18456789', 3) $q$, $q$
    SELECT true $q$);
RESET ROLE;

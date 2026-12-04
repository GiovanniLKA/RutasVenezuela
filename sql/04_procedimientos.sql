-- RutasVenezuela - procedimientos almacenados (altas, cambios y bajas) y funciones de apoyo
-- La app nunca escribe en las tablas: llama a estos procedimientos con CALL.
-- Cada CALL es una transaccion: si algo falla no queda nada a medias.
-- Las listas (categorias, horarios, puntos...) se reciben como arreglos.
-- En los parametros, un hito ya creado se indica con su id_evaluable, que es unico para cada hito.
-- Cada hito y cada parada recibe su punto de itinerario al crearse, para poder usarlo en rutas.


-- ===== Funciones de apoyo =====

-- Cifra una contrasena con sha256 (viene con PostgreSQL, sin extensiones)
CREATE FUNCTION fn_cifrar(p_texto VARCHAR) RETURNS VARCHAR AS $$
    SELECT encode(sha256(convert_to(p_texto, 'UTF8')), 'hex');
$$ LANGUAGE sql IMMUTABLE;

-- Busca un hito por su id_evaluable; da error si no existe
CREATE FUNCTION fn_hito(p_id_evaluable INTEGER) RETURNS hito AS $$
DECLARE
    v_hito hito%ROWTYPE;
BEGIN
    SELECT * INTO v_hito FROM hito WHERE id_evaluable = p_id_evaluable;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe un hito con id %', p_id_evaluable;
    END IF;
    RETURN v_hito;
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public;


-- ===== Territorio (T1 y T2: se crean juntos) =====

CREATE PROCEDURE sp_crear_estado(
    p_estado     VARCHAR,
    p_municipio  VARCHAR,
    p_parroquias VARCHAR[]
) AS $$
BEGIN
    INSERT INTO estado VALUES (p_estado);
    CALL sp_crear_municipio(p_estado, p_municipio, p_parroquias);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_crear_municipio(
    p_estado     VARCHAR,
    p_municipio  VARCHAR,
    p_parroquias VARCHAR[]
) AS $$
BEGIN
    INSERT INTO municipio VALUES (p_estado, p_municipio);
    INSERT INTO parroquia SELECT p_estado, p_municipio, unnest(p_parroquias);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_crear_parroquia(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR) AS $$
BEGIN
    INSERT INTO parroquia VALUES (p_estado, p_municipio, p_parroquia);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_parroquia(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR) AS $$
BEGIN
    DELETE FROM parroquia
    WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_parroquia = p_parroquia;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_municipio(p_estado VARCHAR, p_municipio VARCHAR) AS $$
BEGIN
    DELETE FROM parroquia WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio;
    DELETE FROM municipio WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_estado(p_estado VARCHAR) AS $$
BEGIN
    DELETE FROM parroquia WHERE nombre_estado = p_estado;
    DELETE FROM municipio WHERE nombre_estado = p_estado;
    DELETE FROM estado WHERE nombre_estado = p_estado;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Vias =====

CREATE PROCEDURE sp_crear_via(
    p_nombre_tramo VARCHAR,
    p_tipo         VARCHAR,
    p_condiciones  VARCHAR,
    p_estado       VARCHAR,
    p_elev_inicio  NUMERIC,
    p_elev_fin     NUMERIC,
    p_modos        VARCHAR[],
    INOUT p_id_via INTEGER DEFAULT NULL
) AS $$
DECLARE
    v_afectado INTEGER;
BEGIN
    INSERT INTO elemento_afectado DEFAULT VALUES RETURNING id_afectado INTO v_afectado;
    INSERT INTO via (nombre_tramo, tipo, condiciones_terreno, estado, elevacion_inicio, elevacion_fin, id_afectado)
    VALUES (p_nombre_tramo, p_tipo, p_condiciones, p_estado, p_elev_inicio, p_elev_fin, v_afectado)
    RETURNING id_via INTO p_id_via;
    INSERT INTO via_modo SELECT p_id_via, unnest(p_modos);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_via(
    p_id_via       INTEGER,
    p_nombre_tramo VARCHAR,
    p_tipo         VARCHAR,
    p_condiciones  VARCHAR,
    p_estado       VARCHAR,
    p_elev_inicio  NUMERIC,
    p_elev_fin     NUMERIC,
    p_modos        VARCHAR[]
) AS $$
BEGIN
    UPDATE via SET nombre_tramo = p_nombre_tramo, tipo = p_tipo, condiciones_terreno = p_condiciones,
                   estado = p_estado, elevacion_inicio = p_elev_inicio, elevacion_fin = p_elev_fin
    WHERE id_via = p_id_via;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe la via %', p_id_via;
    END IF;
    DELETE FROM via_modo WHERE id_via = p_id_via;
    INSERT INTO via_modo SELECT p_id_via, unnest(p_modos);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_via(p_id_via INTEGER) AS $$
DECLARE
    v_afectado INTEGER;
BEGIN
    DELETE FROM via WHERE id_via = p_id_via RETURNING id_afectado INTO v_afectado;
    DELETE FROM elemento_afectado WHERE id_afectado = v_afectado;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Hitos (T3 y R18: categorias y horarios van en la misma llamada) =====

CREATE PROCEDURE sp_crear_hito(
    p_estado       VARCHAR,
    p_municipio    VARCHAR,
    p_parroquia    VARCHAR,
    p_nombre       VARCHAR,
    p_operativo    VARCHAR,
    p_libre_acceso BOOLEAN,
    p_conservacion VARCHAR,
    p_latitud      NUMERIC,
    p_longitud     NUMERIC,
    p_elevacion    NUMERIC,
    p_altura       NUMERIC,
    p_id_via       INTEGER,
    p_categorias   INTEGER[],
    p_dias         VARCHAR[],
    p_aperturas    TIME[],
    p_cierres      TIME[],
    INOUT p_id_hito INTEGER DEFAULT NULL
) AS $$
DECLARE
    v_afectado INTEGER;
    v_punto    INTEGER;
    i          INTEGER;
BEGIN
    INSERT INTO elemento_evaluable DEFAULT VALUES RETURNING id_evaluable INTO p_id_hito;
    INSERT INTO elemento_afectado DEFAULT VALUES RETURNING id_afectado INTO v_afectado;
    INSERT INTO punto_itinerario DEFAULT VALUES RETURNING id_punto INTO v_punto;

    INSERT INTO hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, estado_operativo,
                      libre_acceso, estado_conservacion, latitud, longitud, elevacion, altura_estructura,
                      id_via, id_punto, id_evaluable, id_afectado)
    VALUES (p_estado, p_municipio, p_parroquia, p_nombre, p_operativo, p_libre_acceso, p_conservacion,
            p_latitud, p_longitud, p_elevacion, p_altura, p_id_via, v_punto, p_id_hito, v_afectado);

    INSERT INTO hito_categoria SELECT p_estado, p_municipio, p_parroquia, p_nombre, unnest(p_categorias);

    FOR i IN 1 .. coalesce(array_length(p_dias, 1), 0) LOOP
        INSERT INTO hito_horario VALUES (p_estado, p_municipio, p_parroquia, p_nombre,
                                         p_dias[i], p_aperturas[i], p_cierres[i]);
    END LOOP;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Cambia los datos del hito y reemplaza sus categorias y horarios (la clave no cambia)
CREATE PROCEDURE sp_modificar_hito(
    p_id_hito      INTEGER,
    p_operativo    VARCHAR,
    p_libre_acceso BOOLEAN,
    p_conservacion VARCHAR,
    p_latitud      NUMERIC,
    p_longitud     NUMERIC,
    p_elevacion    NUMERIC,
    p_altura       NUMERIC,
    p_id_via       INTEGER,
    p_categorias   INTEGER[],
    p_dias         VARCHAR[],
    p_aperturas    TIME[],
    p_cierres      TIME[]
) AS $$
DECLARE
    v_hito hito%ROWTYPE;
    i      INTEGER;
BEGIN
    v_hito := fn_hito(p_id_hito);

    UPDATE hito SET estado_operativo = p_operativo, libre_acceso = p_libre_acceso,
                    estado_conservacion = p_conservacion, latitud = p_latitud, longitud = p_longitud,
                    elevacion = p_elevacion, altura_estructura = p_altura, id_via = p_id_via
    WHERE id_evaluable = p_id_hito;

    DELETE FROM hito_categoria
    WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
        = (v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito);
    INSERT INTO hito_categoria
    SELECT v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito, unnest(p_categorias);

    DELETE FROM hito_horario
    WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
        = (v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito);
    FOR i IN 1 .. coalesce(array_length(p_dias, 1), 0) LOOP
        INSERT INTO hito_horario VALUES (v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia,
                                         v_hito.nombre_hito, p_dias[i], p_aperturas[i], p_cierres[i]);
    END LOOP;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Borra el hito y sus filas de categoria. Si esta en una ruta, tiene visitas o evaluaciones,
-- las claves foraneas no lo dejan borrar.
CREATE PROCEDURE sp_eliminar_hito(p_id_hito INTEGER) AS $$
DECLARE
    v_hito hito%ROWTYPE;
BEGIN
    v_hito := fn_hito(p_id_hito);
    DELETE FROM hito WHERE id_evaluable = p_id_hito;
    DELETE FROM elemento_evaluable WHERE id_evaluable = v_hito.id_evaluable;
    DELETE FROM elemento_afectado WHERE id_afectado = v_hito.id_afectado;
    DELETE FROM punto_itinerario WHERE id_punto = v_hito.id_punto;
EXCEPTION
    WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'No se puede borrar el hito %: esta en uso (rutas, visitas, evaluaciones, credenciales o incidencias)',
            v_hito.nombre_hito;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Categorias (T4: una categoria nueva se asigna de una vez a un hito) =====

-- p_id_hito puede ir nulo solo si en la misma transaccion se crea un hito con esa categoria
-- (pasa con las primeras categorias, cuando todavia no hay hitos)
CREATE PROCEDURE sp_crear_categoria(
    p_nombre  VARCHAR,
    p_id_hito INTEGER,
    INOUT p_id_categoria INTEGER DEFAULT NULL
) AS $$
DECLARE
    v_hito hito%ROWTYPE;
BEGIN
    INSERT INTO categoria (nombre) VALUES (p_nombre) RETURNING id_categoria INTO p_id_categoria;
    IF p_id_hito IS NOT NULL THEN
        v_hito := fn_hito(p_id_hito);
        INSERT INTO hito_categoria
        VALUES (v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito, p_id_categoria);
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_categoria(p_id_categoria INTEGER, p_nombre VARCHAR) AS $$
BEGIN
    UPDATE categoria SET nombre = p_nombre WHERE id_categoria = p_id_categoria;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe la categoria %', p_id_categoria;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Quita la categoria de hitos y rutas y la borra (los triggers revisan que no queden sin categoria)
CREATE PROCEDURE sp_eliminar_categoria(p_id_categoria INTEGER) AS $$
BEGIN
    DELETE FROM hito_categoria WHERE id_categoria = p_id_categoria;
    DELETE FROM ruta_categoria WHERE id_categoria = p_id_categoria;
    DELETE FROM categoria WHERE id_categoria = p_id_categoria;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Eventos temporales y puntos de anclaje =====

CREATE PROCEDURE sp_crear_evento(
    p_nombre  VARCHAR,
    p_inicio  DATE,
    p_fin     DATE,
    p_id_hito INTEGER,
    INOUT p_id_evento INTEGER DEFAULT NULL
) AS $$
DECLARE
    v_hito hito%ROWTYPE;
BEGIN
    v_hito := fn_hito(p_id_hito);
    INSERT INTO evento_temporal (nombre, fecha_inicio, fecha_fin, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    VALUES (p_nombre, p_inicio, p_fin, v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito)
    RETURNING id_evento INTO p_id_evento;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_evento(p_id_evento INTEGER, p_nombre VARCHAR, p_inicio DATE, p_fin DATE) AS $$
BEGIN
    UPDATE evento_temporal SET nombre = p_nombre, fecha_inicio = p_inicio, fecha_fin = p_fin
    WHERE id_evento = p_id_evento;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe el evento %', p_id_evento;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_evento(p_id_evento INTEGER) AS $$
BEGIN
    DELETE FROM evento_temporal WHERE id_evento = p_id_evento;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_crear_punto_anclaje(
    p_latitud     NUMERIC,
    p_longitud    NUMERIC,
    p_altitud     NUMERIC,
    p_azimut      NUMERIC,
    p_inclinacion NUMERIC,
    p_rotacion    NUMERIC,
    p_recurso_3d  VARCHAR,
    p_radio       NUMERIC,
    p_escala      NUMERIC,
    p_id_hito     INTEGER,
    INOUT p_id_anclaje INTEGER DEFAULT NULL
) AS $$
DECLARE
    v_hito hito%ROWTYPE;
BEGIN
    v_hito := fn_hito(p_id_hito);
    INSERT INTO punto_anclaje (latitud, longitud, altitud_suelo, azimut, inclinacion, rotacion, id_recurso_3d,
                               radio_activacion, escala_visualizacion,
                               nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    VALUES (p_latitud, p_longitud, p_altitud, p_azimut, p_inclinacion, p_rotacion, p_recurso_3d, p_radio, p_escala,
            v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito)
    RETURNING id_anclaje INTO p_id_anclaje;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_punto_anclaje(
    p_id_anclaje  INTEGER,
    p_latitud     NUMERIC,
    p_longitud    NUMERIC,
    p_altitud     NUMERIC,
    p_azimut      NUMERIC,
    p_inclinacion NUMERIC,
    p_rotacion    NUMERIC,
    p_recurso_3d  VARCHAR,
    p_radio       NUMERIC,
    p_escala      NUMERIC
) AS $$
BEGIN
    UPDATE punto_anclaje SET latitud = p_latitud, longitud = p_longitud, altitud_suelo = p_altitud,
                             azimut = p_azimut, inclinacion = p_inclinacion, rotacion = p_rotacion,
                             id_recurso_3d = p_recurso_3d, radio_activacion = p_radio, escala_visualizacion = p_escala
    WHERE id_anclaje = p_id_anclaje;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe el punto de anclaje %', p_id_anclaje;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_punto_anclaje(p_id_anclaje INTEGER) AS $$
BEGIN
    DELETE FROM punto_anclaje WHERE id_anclaje = p_id_anclaje;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Paradas (T14: se crean con sus vias) =====

CREATE PROCEDURE sp_crear_parada(
    p_codigo          VARCHAR,
    p_nombre          VARCHAR,
    p_modalidad       VARCHAR,
    p_tarifa          NUMERIC,
    p_adecuacion      VARCHAR,
    p_latitud         NUMERIC,
    p_longitud        NUMERIC,
    p_elevacion       NUMERIC,
    p_apertura        TIME,
    p_cierre          TIME,
    p_estado          VARCHAR,
    p_frecuencia      INTEGER,
    p_aforo           INTEGER,
    p_techo           BOOLEAN,
    p_iluminacion     BOOLEAN,
    p_taquilla        BOOLEAN,
    p_vigilancia      BOOLEAN,
    p_estacionamiento BOOLEAN,
    p_bicicletas      BOOLEAN,
    p_vias            INTEGER[]
) AS $$
DECLARE
    v_punto INTEGER;
BEGIN
    INSERT INTO punto_itinerario DEFAULT VALUES RETURNING id_punto INTO v_punto;
    INSERT INTO parada VALUES (p_codigo, p_nombre, p_modalidad, p_tarifa, p_adecuacion, p_latitud, p_longitud,
                               p_elevacion, p_apertura, p_cierre, p_estado, p_frecuencia, p_aforo, p_techo,
                               p_iluminacion, p_taquilla, p_vigilancia, p_estacionamiento, p_bicicletas, v_punto);
    INSERT INTO parada_via SELECT p_codigo, unnest(p_vias);
    -- con las vias ya puestas se vuelve a revisar R6
    UPDATE parada SET estado_disponibilidad = p_estado WHERE codigo_terminal = p_codigo;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_parada(
    p_codigo          VARCHAR,
    p_nombre          VARCHAR,
    p_modalidad       VARCHAR,
    p_tarifa          NUMERIC,
    p_adecuacion      VARCHAR,
    p_latitud         NUMERIC,
    p_longitud        NUMERIC,
    p_elevacion       NUMERIC,
    p_apertura        TIME,
    p_cierre          TIME,
    p_estado          VARCHAR,
    p_frecuencia      INTEGER,
    p_aforo           INTEGER,
    p_techo           BOOLEAN,
    p_iluminacion     BOOLEAN,
    p_taquilla        BOOLEAN,
    p_vigilancia      BOOLEAN,
    p_estacionamiento BOOLEAN,
    p_bicicletas      BOOLEAN,
    p_vias            INTEGER[]
) AS $$
BEGIN
    DELETE FROM parada_via WHERE codigo_terminal = p_codigo;
    INSERT INTO parada_via SELECT p_codigo, unnest(p_vias);
    UPDATE parada SET nombre = p_nombre, modalidad_transporte = p_modalidad, tarifa_basica = p_tarifa,
                      nivel_adecuacion = p_adecuacion, latitud = p_latitud, longitud = p_longitud,
                      elevacion = p_elevacion, hora_apertura = p_apertura, hora_cierre = p_cierre,
                      estado_disponibilidad = p_estado, frecuencia_promedio = p_frecuencia,
                      capacidad_maxima_aforo = p_aforo, techo_marquesina = p_techo,
                      iluminacion_nocturna = p_iluminacion, taquilla = p_taquilla, vigilancia = p_vigilancia,
                      estacionamiento_transferencia = p_estacionamiento, resguardo_bicicletas = p_bicicletas
    WHERE codigo_terminal = p_codigo;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe la parada %', p_codigo;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_parada(p_codigo VARCHAR) AS $$
DECLARE
    v_punto INTEGER;
BEGIN
    DELETE FROM parada WHERE codigo_terminal = p_codigo RETURNING id_punto INTO v_punto;
    DELETE FROM punto_itinerario WHERE id_punto = v_punto;
EXCEPTION
    WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'No se puede borrar la parada %: forma parte de una ruta', p_codigo;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Hitos cercanos a una parada
CREATE PROCEDURE sp_agregar_hito_cercano(p_codigo VARCHAR, p_id_hito INTEGER) AS $$
DECLARE
    v_hito hito%ROWTYPE;
BEGIN
    v_hito := fn_hito(p_id_hito);
    INSERT INTO parada_hito
    VALUES (p_codigo, v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_quitar_hito_cercano(p_codigo VARCHAR, p_id_hito INTEGER) AS $$
DECLARE
    v_hito hito%ROWTYPE;
BEGIN
    v_hito := fn_hito(p_id_hito);
    DELETE FROM parada_hito
    WHERE codigo_terminal = p_codigo
      AND (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
        = (v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Rutas (T5, R4, T15: puntos y categorias van en la misma llamada) =====

-- Pone la secuencia de una ruta: los puntos se numeran 1, 2, 3... en el orden recibido
CREATE PROCEDURE sp_poner_secuencia(
    p_id_ruta    INTEGER,
    p_puntos     INTEGER[],
    p_tiempos    INTEGER[],
    p_distancias NUMERIC[]
) AS $$
DECLARE
    i INTEGER;
BEGIN
    DELETE FROM secuencia WHERE id_ruta = p_id_ruta;
    FOR i IN 1 .. coalesce(array_length(p_puntos, 1), 0) LOOP
        INSERT INTO secuencia VALUES (p_id_ruta, p_puntos[i], i, p_tiempos[i], p_distancias[i]);
    END LOOP;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_crear_ruta_fija(
    p_estado     VARCHAR,
    p_municipio  VARCHAR,
    p_nombre     VARCHAR,
    p_duracion   INTEGER,
    p_horario    TIME,
    p_dificultad VARCHAR,
    p_categorias INTEGER[],
    p_puntos     INTEGER[],
    p_tiempos    INTEGER[],
    p_distancias NUMERIC[],
    INOUT p_id_ruta INTEGER DEFAULT NULL
) AS $$
DECLARE
    v_evaluable INTEGER;
BEGIN
    INSERT INTO elemento_evaluable DEFAULT VALUES RETURNING id_evaluable INTO v_evaluable;
    INSERT INTO ruta_turistica (duracion_estimada, mejor_horario_inicio, nivel_dificultad, id_evaluable)
    VALUES (p_duracion, p_horario, p_dificultad, v_evaluable)
    RETURNING id_ruta INTO p_id_ruta;
    INSERT INTO ruta_fija VALUES (p_estado, p_municipio, p_nombre, p_id_ruta);
    INSERT INTO ruta_categoria SELECT p_id_ruta, unnest(p_categorias);
    CALL sp_poner_secuencia(p_id_ruta, p_puntos, p_tiempos, p_distancias);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_crear_ruta_dinamica(
    p_tipo         VARCHAR,
    p_numero       VARCHAR,
    p_estado       VARCHAR,
    p_municipio    VARCHAR,
    p_nombre       VARCHAR,
    p_duracion     INTEGER,
    p_horario      TIME,
    p_dificultad   VARCHAR,
    p_preferencias VARCHAR[],
    p_categorias   INTEGER[],
    p_puntos       INTEGER[],
    p_tiempos      INTEGER[],
    p_distancias   NUMERIC[],
    INOUT p_id_ruta INTEGER DEFAULT NULL
) AS $$
DECLARE
    v_evaluable INTEGER;
BEGIN
    INSERT INTO elemento_evaluable DEFAULT VALUES RETURNING id_evaluable INTO v_evaluable;
    INSERT INTO ruta_turistica (duracion_estimada, mejor_horario_inicio, nivel_dificultad, id_evaluable)
    VALUES (p_duracion, p_horario, p_dificultad, v_evaluable)
    RETURNING id_ruta INTO p_id_ruta;
    INSERT INTO ruta_dinamica VALUES (p_tipo, p_numero, p_estado, p_municipio, p_nombre, p_id_ruta);
    INSERT INTO ruta_dinamica_preferencia
    SELECT p_tipo, p_numero, p_estado, p_municipio, p_nombre, unnest(p_preferencias);
    INSERT INTO ruta_categoria SELECT p_id_ruta, unnest(p_categorias);
    CALL sp_poner_secuencia(p_id_ruta, p_puntos, p_tiempos, p_distancias);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Sirve para rutas fijas y dinamicas: cambia datos, categorias y puntos (el nombre y la zona no cambian)
CREATE PROCEDURE sp_modificar_ruta(
    p_id_ruta    INTEGER,
    p_duracion   INTEGER,
    p_horario    TIME,
    p_dificultad VARCHAR,
    p_categorias INTEGER[],
    p_puntos     INTEGER[],
    p_tiempos    INTEGER[],
    p_distancias NUMERIC[]
) AS $$
BEGIN
    UPDATE ruta_turistica SET duracion_estimada = p_duracion, mejor_horario_inicio = p_horario,
                              nivel_dificultad = p_dificultad
    WHERE id_ruta = p_id_ruta;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe la ruta %', p_id_ruta;
    END IF;
    DELETE FROM ruta_categoria WHERE id_ruta = p_id_ruta;
    INSERT INTO ruta_categoria SELECT p_id_ruta, unnest(p_categorias);
    CALL sp_poner_secuencia(p_id_ruta, p_puntos, p_tiempos, p_distancias);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_ruta(p_id_ruta INTEGER) AS $$
DECLARE
    v_evaluable INTEGER;
BEGIN
    DELETE FROM ruta_fija WHERE id_ruta = p_id_ruta;
    DELETE FROM ruta_dinamica WHERE id_ruta = p_id_ruta;   -- sus preferencias se borran en cascada
    DELETE FROM ruta_turistica WHERE id_ruta = p_id_ruta RETURNING id_evaluable INTO v_evaluable;
    DELETE FROM elemento_evaluable WHERE id_evaluable = v_evaluable;
EXCEPTION
    WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'No se puede borrar la ruta %: tiene experiencias, recorridos o evaluaciones', p_id_ruta;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Usuarios (la contrasena se guarda cifrada) =====

CREATE PROCEDURE sp_registrar_visitante(
    p_tipo          VARCHAR,
    p_numero        VARCHAR,
    p_nombres       VARCHAR,
    p_apellidos     VARCHAR,
    p_pais          VARCHAR,
    p_idioma        VARCHAR,
    p_telefono      VARCHAR,
    p_sangre        VARCHAR,
    p_accesibilidad VARCHAR[],
    p_contrasena    VARCHAR,
    INOUT p_id_usuario INTEGER DEFAULT NULL
) AS $$
BEGIN
    INSERT INTO usuario (contrasena) VALUES (fn_cifrar(p_contrasena)) RETURNING id_usuario INTO p_id_usuario;
    INSERT INTO visitante VALUES (p_tipo, p_numero, p_nombres, p_apellidos, p_pais, p_idioma,
                                  p_telefono, p_sangre, p_id_usuario);
    INSERT INTO visitante_accesibilidad SELECT p_tipo, p_numero, unnest(p_accesibilidad);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_visitante(
    p_tipo          VARCHAR,
    p_numero        VARCHAR,
    p_nombres       VARCHAR,
    p_apellidos     VARCHAR,
    p_pais          VARCHAR,
    p_idioma        VARCHAR,
    p_telefono      VARCHAR,
    p_sangre        VARCHAR,
    p_accesibilidad VARCHAR[]
) AS $$
BEGIN
    UPDATE visitante SET nombres = p_nombres, apellidos = p_apellidos, pais_origen = p_pais,
                         idioma_nativo = p_idioma, telefono_emergencia = p_telefono, grupo_sanguineo = p_sangre
    WHERE tipo_documento = p_tipo AND numero_documento = p_numero;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe el visitante % %', p_tipo, p_numero;
    END IF;
    DELETE FROM visitante_accesibilidad WHERE tipo_documento = p_tipo AND numero_documento = p_numero;
    INSERT INTO visitante_accesibilidad SELECT p_tipo, p_numero, unnest(p_accesibilidad);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_registrar_guia(
    p_registro       VARCHAR,
    p_licencia       VARCHAR,
    p_acreditacion   VARCHAR,
    p_anios          INTEGER,
    p_tarifa         NUMERIC,
    p_zona           VARCHAR,
    p_idiomas        VARCHAR[],
    p_especialidades VARCHAR[],
    p_contrasena     VARCHAR,
    INOUT p_id_usuario INTEGER DEFAULT NULL
) AS $$
DECLARE
    v_validador INTEGER;
BEGIN
    INSERT INTO usuario (contrasena) VALUES (fn_cifrar(p_contrasena)) RETURNING id_usuario INTO p_id_usuario;
    INSERT INTO validador DEFAULT VALUES RETURNING id_validador INTO v_validador;
    INSERT INTO guia VALUES (p_registro, p_licencia, p_acreditacion, p_anios, p_tarifa, p_zona,
                             p_id_usuario, v_validador);
    INSERT INTO guia_idioma SELECT p_registro, p_licencia, unnest(p_idiomas);
    INSERT INTO guia_especialidad SELECT p_registro, p_licencia, unnest(p_especialidades);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_guia(
    p_registro       VARCHAR,
    p_licencia       VARCHAR,
    p_acreditacion   VARCHAR,
    p_anios          INTEGER,
    p_tarifa         NUMERIC,
    p_zona           VARCHAR,
    p_idiomas        VARCHAR[],
    p_especialidades VARCHAR[]
) AS $$
BEGIN
    UPDATE guia SET acreditacion_oficial = p_acreditacion, anios_trayectoria = p_anios,
                    tarifa_horaria = p_tarifa, zona_geografica_asignada = p_zona
    WHERE registro_turistico_nacional = p_registro AND codigo_licencia = p_licencia;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe el guia %', p_registro;
    END IF;
    DELETE FROM guia_idioma WHERE registro_turistico_nacional = p_registro AND codigo_licencia = p_licencia;
    INSERT INTO guia_idioma SELECT p_registro, p_licencia, unnest(p_idiomas);
    DELETE FROM guia_especialidad WHERE registro_turistico_nacional = p_registro AND codigo_licencia = p_licencia;
    INSERT INTO guia_especialidad SELECT p_registro, p_licencia, unnest(p_especialidades);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_registrar_comercio(
    p_rif         VARCHAR,
    p_razon       VARCHAR,
    p_categoria   VARCHAR,
    p_aforo       INTEGER,
    p_permiso     VARCHAR,
    p_apertura    TIME,
    p_cierre      TIME,
    p_cuenta      VARCHAR,
    p_latitud     NUMERIC,
    p_longitud    NUMERIC,
    p_elevacion   NUMERIC,
    p_contrasena  VARCHAR,
    INOUT p_id_usuario INTEGER DEFAULT NULL
) AS $$
DECLARE
    v_validador INTEGER;
BEGIN
    INSERT INTO usuario (contrasena) VALUES (fn_cifrar(p_contrasena)) RETURNING id_usuario INTO p_id_usuario;
    INSERT INTO validador DEFAULT VALUES RETURNING id_validador INTO v_validador;
    INSERT INTO comercio VALUES (p_rif, p_razon, p_categoria, p_aforo, p_permiso, p_apertura, p_cierre,
                                 p_cuenta, p_latitud, p_longitud, p_elevacion, p_id_usuario, v_validador);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_comercio(
    p_rif         VARCHAR,
    p_razon       VARCHAR,
    p_categoria   VARCHAR,
    p_aforo       INTEGER,
    p_permiso     VARCHAR,
    p_apertura    TIME,
    p_cierre      TIME,
    p_cuenta      VARCHAR,
    p_latitud     NUMERIC,
    p_longitud    NUMERIC,
    p_elevacion   NUMERIC
) AS $$
BEGIN
    UPDATE comercio SET razon_social = p_razon, categoria_comercial = p_categoria, aforo_personas = p_aforo,
                        numero_permiso_sanitario = p_permiso, hora_apertura = p_apertura, hora_cierre = p_cierre,
                        cuenta_bancaria_institucional = p_cuenta, latitud = p_latitud, longitud = p_longitud,
                        elevacion = p_elevacion
    WHERE rif = p_rif;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe el comercio %', p_rif;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_registrar_institucion(
    p_rif          VARCHAR,
    p_denominacion VARCHAR,
    p_nivel        VARCHAR,
    p_funcionario  VARCHAR,
    p_decreto      VARCHAR,
    p_contrasena   VARCHAR,
    INOUT p_id_usuario INTEGER DEFAULT NULL
) AS $$
BEGIN
    INSERT INTO usuario (contrasena) VALUES (fn_cifrar(p_contrasena)) RETURNING id_usuario INTO p_id_usuario;
    INSERT INTO institucion VALUES (p_rif, p_denominacion, p_nivel, p_funcionario, p_decreto, p_id_usuario);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_institucion(
    p_rif          VARCHAR,
    p_denominacion VARCHAR,
    p_nivel        VARCHAR,
    p_funcionario  VARCHAR,
    p_decreto      VARCHAR
) AS $$
BEGIN
    UPDATE institucion SET denominacion_oficial = p_denominacion, nivel_territorial_competencia = p_nivel,
                           nombre_funcionario = p_funcionario, decreto_adscripcion = p_decreto
    WHERE rif = p_rif;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe la institucion %', p_rif;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_registrar_administrador(
    p_usuario    VARCHAR,
    p_nombre     VARCHAR,
    p_contrasena VARCHAR,
    INOUT p_id_usuario INTEGER DEFAULT NULL
) AS $$
BEGIN
    INSERT INTO usuario (contrasena) VALUES (fn_cifrar(p_contrasena)) RETURNING id_usuario INTO p_id_usuario;
    INSERT INTO administrador VALUES (p_usuario, p_nombre, p_id_usuario);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_administrador(p_usuario VARCHAR, p_nombre VARCHAR) AS $$
BEGIN
    UPDATE administrador SET nombre = p_nombre WHERE usuario = p_usuario;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe el administrador %', p_usuario;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_cambiar_contrasena(p_id_usuario INTEGER, p_actual VARCHAR, p_nueva VARCHAR) AS $$
BEGIN
    UPDATE usuario SET contrasena = fn_cifrar(p_nueva)
    WHERE id_usuario = p_id_usuario AND contrasena = fn_cifrar(p_actual);
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La contrasena actual no es correcta';
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Borra al usuario sea del tipo que sea (sus datos multivaluados se borran en cascada)
CREATE PROCEDURE sp_eliminar_usuario(p_id_usuario INTEGER) AS $$
DECLARE
    v_validador INTEGER;
BEGIN
    DELETE FROM visitante WHERE id_usuario = p_id_usuario;
    DELETE FROM guia WHERE id_usuario = p_id_usuario RETURNING id_validador INTO v_validador;
    IF v_validador IS NULL THEN
        DELETE FROM comercio WHERE id_usuario = p_id_usuario RETURNING id_validador INTO v_validador;
    END IF;
    DELETE FROM institucion WHERE id_usuario = p_id_usuario;
    DELETE FROM administrador WHERE id_usuario = p_id_usuario;
    DELETE FROM validador WHERE id_validador = v_validador;
    DELETE FROM usuario WHERE id_usuario = p_id_usuario;
EXCEPTION
    WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'No se puede borrar el usuario %: tiene movimientos registrados', p_id_usuario;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Servicios, experiencias y adscripcion de guias =====

CREATE PROCEDURE sp_crear_servicio(p_nombre VARCHAR, p_tipologia VARCHAR, p_rif VARCHAR) AS $$
BEGIN
    INSERT INTO servicio VALUES (p_nombre, p_tipologia, p_rif);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_servicio(p_nombre VARCHAR, p_tipologia VARCHAR) AS $$
BEGIN
    UPDATE servicio SET tipologia = p_tipologia WHERE nombre_servicio = p_nombre;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe el servicio %', p_nombre;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_servicio(p_nombre VARCHAR) AS $$
BEGIN
    DELETE FROM servicio WHERE nombre_servicio = p_nombre;
EXCEPTION
    WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'No se puede borrar el servicio %: esta en experiencias o credenciales', p_nombre;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Hitos y servicios de una experiencia (R2 y R3 los revisan los triggers)
CREATE PROCEDURE sp_poner_contenido_experiencia(
    p_titulo     VARCHAR,
    p_activacion DATE,
    p_hitos      INTEGER[],
    p_servicios  VARCHAR[]
) AS $$
BEGIN
    DELETE FROM experiencia_hito WHERE titulo_representativo = p_titulo AND fecha_activacion = p_activacion;
    DELETE FROM experiencia_servicio WHERE titulo_representativo = p_titulo AND fecha_activacion = p_activacion;
    INSERT INTO experiencia_hito
    SELECT p_titulo, p_activacion, h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito
    FROM hito h WHERE h.id_evaluable = ANY (p_hitos);
    INSERT INTO experiencia_servicio SELECT p_titulo, p_activacion, unnest(p_servicios);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_crear_experiencia(
    p_titulo      VARCHAR,
    p_activacion  DATE,
    p_descripcion VARCHAR,
    p_precio      NUMERIC,
    p_cupo        INTEGER,
    p_descuento   NUMERIC,
    p_vencimiento DATE,
    p_codigo      VARCHAR,
    p_rif         VARCHAR,
    p_registro    VARCHAR,
    p_licencia    VARCHAR,
    p_id_ruta     INTEGER,
    p_hitos       INTEGER[],
    p_servicios   VARCHAR[]
) AS $$
BEGIN
    INSERT INTO experiencia VALUES (p_titulo, p_activacion, p_descripcion, p_precio, p_cupo, p_descuento,
                                    p_vencimiento, p_codigo, p_rif, p_registro, p_licencia, p_id_ruta);
    CALL sp_poner_contenido_experiencia(p_titulo, p_activacion, p_hitos, p_servicios);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_experiencia(
    p_titulo      VARCHAR,
    p_activacion  DATE,
    p_descripcion VARCHAR,
    p_precio      NUMERIC,
    p_cupo        INTEGER,
    p_descuento   NUMERIC,
    p_vencimiento DATE,
    p_codigo      VARCHAR,
    p_hitos       INTEGER[],
    p_servicios   VARCHAR[]
) AS $$
BEGIN
    UPDATE experiencia SET descripcion = p_descripcion, precio_total = p_precio, cupo_maximo = p_cupo,
                           porcentaje_descuento = p_descuento, fecha_vencimiento = p_vencimiento,
                           codigo_promocional = p_codigo
    WHERE titulo_representativo = p_titulo AND fecha_activacion = p_activacion;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe la experiencia %', p_titulo;
    END IF;
    CALL sp_poner_contenido_experiencia(p_titulo, p_activacion, p_hitos, p_servicios);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_experiencia(p_titulo VARCHAR, p_activacion DATE) AS $$
BEGIN
    DELETE FROM experiencia WHERE titulo_representativo = p_titulo AND fecha_activacion = p_activacion;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_adscribir_guia(p_id_ruta INTEGER, p_registro VARCHAR, p_licencia VARCHAR) AS $$
BEGIN
    INSERT INTO adscripcion VALUES (p_id_ruta, p_registro, p_licencia);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_quitar_adscripcion(p_id_ruta INTEGER, p_registro VARCHAR, p_licencia VARCHAR) AS $$
BEGIN
    DELETE FROM adscripcion
    WHERE id_ruta = p_id_ruta AND registro_turistico_nacional = p_registro AND codigo_licencia = p_licencia;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Credenciales =====

-- Compra: genera el codigo, aplica el descuento del nivel del visitante (FVA-01) y queda 'emitido'.
-- Se indica un hito (p_id_hito) o un servicio (p_servicio), no los dos (R13).
CREATE PROCEDURE sp_comprar_credencial(
    p_tipo          VARCHAR,
    p_numero        VARCHAR,
    p_programada    TIMESTAMP,
    p_beneficiarios INTEGER,
    p_monto         NUMERIC,
    p_id_hito       INTEGER,
    p_servicio      VARCHAR,
    INOUT p_codigo  VARCHAR DEFAULT NULL
) AS $$
DECLARE
    v_hito hito%ROWTYPE;
    v_monto NUMERIC;
BEGIN
    IF p_id_hito IS NOT NULL THEN
        v_hito := fn_hito(p_id_hito);
    END IF;
    v_monto := round(p_monto * (1 - fn_descuento_visitante(p_tipo, p_numero) / 100), 2);

    -- codigo de verificacion al azar, sin repetir
    LOOP
        p_codigo := 'CR-' || upper(substr(md5(random()::text), 1, 10));
        EXIT WHEN NOT EXISTS (SELECT 1 FROM credencial WHERE codigo_verificacion = p_codigo);
    END LOOP;

    INSERT INTO credencial (codigo_verificacion, fecha_hora_programada, monto_abonado, cantidad_beneficiarios,
                            estado_pase, tipo_documento, numero_documento,
                            nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, nombre_servicio)
    VALUES (p_codigo, p_programada, v_monto, p_beneficiarios, 'emitido', p_tipo, p_numero,
            v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito, p_servicio);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Canje (CON-07): solo si esta emitida; el trigger revisa el horario (R14)
CREATE PROCEDURE sp_canjear_credencial(
    p_codigo       VARCHAR,
    p_id_validador INTEGER,
    p_fecha_hora   TIMESTAMP DEFAULT localtimestamp
) AS $$
DECLARE
    v_estado VARCHAR;
BEGIN
    SELECT estado_pase INTO v_estado FROM credencial WHERE codigo_verificacion = p_codigo;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe la credencial %', p_codigo;
    ELSIF v_estado <> 'emitido' THEN
        RAISE EXCEPTION 'La credencial % no se puede canjear porque esta %', p_codigo, v_estado;
    END IF;
    UPDATE credencial SET estado_pase = 'canjeado', fecha_hora_canje = p_fecha_hora, id_validador = p_id_validador
    WHERE codigo_verificacion = p_codigo;
EXCEPTION
    WHEN check_violation THEN
        RAISE EXCEPTION 'R14: la credencial % solo se puede canjear el dia programado', p_codigo;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_cancelar_credencial(p_codigo VARCHAR) AS $$
BEGIN
    UPDATE credencial SET estado_pase = 'cancelado'
    WHERE codigo_verificacion = p_codigo AND estado_pase = 'emitido';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Solo se puede cancelar una credencial emitida';
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Las emitidas cuyo dia ya paso quedan vencidas
CREATE PROCEDURE sp_vencer_credenciales() AS $$
BEGIN
    UPDATE credencial SET estado_pase = 'vencido'
    WHERE estado_pase = 'emitido' AND fecha_hora_programada::date < CURRENT_DATE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- Tarea programada (corre todos los dias, ver tareas/programar_tarea.bat):
-- lo que depende de la fecha de hoy y no puede ser un CHECK ni un trigger.
CREATE PROCEDURE sp_tareas_diarias() AS $$
DECLARE
    v_incidencia RECORD;
BEGIN
    -- credenciales emitidas cuyo dia ya paso
    CALL sp_vencer_credenciales();

    -- R11: incidencias activas cuya fecha (o prorroga) ya vencio; quedan en el registro de la tarea
    -- y en fn_incidencias_vencidas para que la institucion las cierre o las prorrogue
    FOR v_incidencia IN SELECT * FROM fn_incidencias_vencidas() LOOP
        RAISE NOTICE 'Incidencia % (%) vencida hace % dias sin cerrarse',
            v_incidencia.numero_reporte, v_incidencia.afectado, v_incidencia.dias_vencida;
    END LOOP;
    RAISE NOTICE 'Tareas diarias de % terminadas', CURRENT_DATE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Recorridos y visitas (los triggers de FVA-01 y FVA-02 se disparan solos) =====

CREATE PROCEDURE sp_iniciar_recorrido(
    p_tipo    VARCHAR,
    p_numero  VARCHAR,
    p_id_ruta INTEGER,
    p_inicio  TIMESTAMP DEFAULT localtimestamp
) AS $$
BEGIN
    INSERT INTO recorrido (tipo_documento, numero_documento, fecha_inicio, id_ruta)
    VALUES (p_tipo, p_numero, p_inicio, p_id_ruta);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_terminar_recorrido(
    p_tipo       VARCHAR,
    p_numero     VARCHAR,
    p_inicio     TIMESTAMP,
    p_completado BOOLEAN,
    p_fin        TIMESTAMP DEFAULT localtimestamp
) AS $$
BEGIN
    UPDATE recorrido SET fecha_fin = p_fin, completado = p_completado
    WHERE tipo_documento = p_tipo AND numero_documento = p_numero AND fecha_inicio = p_inicio;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe ese recorrido';
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_registrar_visita(
    p_tipo       VARCHAR,
    p_numero     VARCHAR,
    p_id_hito    INTEGER,
    p_fecha_hora TIMESTAMP DEFAULT localtimestamp
) AS $$
DECLARE
    v_hito hito%ROWTYPE;
BEGIN
    v_hito := fn_hito(p_id_hito);
    INSERT INTO visita VALUES (p_tipo, p_numero, p_fecha_hora,
                               v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Evaluaciones =====

-- p_id_evaluable es el de la ruta o el hito evaluado. La marca de verificacion la pone el trigger.
CREATE PROCEDURE sp_evaluar(
    p_tipo         VARCHAR,
    p_numero       VARCHAR,
    p_id_evaluable INTEGER,
    p_calificacion INTEGER,
    p_seguridad    INTEGER,
    p_opinion      VARCHAR,
    p_fecha        DATE DEFAULT CURRENT_DATE,
    INOUT p_codigo INTEGER DEFAULT NULL
) AS $$
BEGIN
    INSERT INTO evaluacion (calificacion, indice_seguridad_percibida, fecha_emision, opinion_textual,
                            tipo_documento, numero_documento, id_evaluable)
    VALUES (p_calificacion, p_seguridad, p_fecha, p_opinion, p_tipo, p_numero, p_id_evaluable)
    RETURNING codigo_resena INTO p_codigo;
EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'R12: el visitante ya evaluo esta ruta o este hito';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_evaluacion(
    p_codigo       INTEGER,
    p_calificacion INTEGER,
    p_seguridad    INTEGER,
    p_opinion      VARCHAR
) AS $$
BEGIN
    UPDATE evaluacion SET calificacion = p_calificacion, indice_seguridad_percibida = p_seguridad,
                          opinion_textual = p_opinion
    WHERE codigo_resena = p_codigo;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe la evaluacion %', p_codigo;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_evaluacion(p_codigo INTEGER) AS $$
BEGIN
    DELETE FROM evaluacion WHERE codigo_resena = p_codigo;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Incidencias (el estado inicial lo ponen los triggers R10 y R17) =====

CREATE PROCEDURE sp_reportar_incidencia(
    p_id_usuario  INTEGER,
    p_id_afectado INTEGER,
    p_deteccion   TIMESTAMP,
    p_estimada    DATE,
    p_narrativa   VARCHAR,
    p_severidad   VARCHAR,
    INOUT p_numero INTEGER DEFAULT NULL
) AS $$
BEGIN
    INSERT INTO incidencia (fecha_hora_deteccion, fecha_estimada_resolucion, narrativa, nivel_severidad,
                            id_afectado, id_usuario_genera)
    VALUES (p_deteccion, p_estimada, p_narrativa, p_severidad, p_id_afectado, p_id_usuario)
    RETURNING numero_reporte INTO p_numero;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_incidencia(
    p_numero    INTEGER,
    p_estimada  DATE,
    p_narrativa VARCHAR,
    p_severidad VARCHAR
) AS $$
BEGIN
    UPDATE incidencia SET fecha_estimada_resolucion = p_estimada, narrativa = p_narrativa,
                          nivel_severidad = p_severidad
    WHERE numero_reporte = p_numero AND estado_operativo = 'activo';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe una incidencia activa con el numero %', p_numero;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- R10: una institucion la valida y queda confirmada (FVA-03 avisa a los seguidores)
CREATE PROCEDURE sp_validar_incidencia(p_numero INTEGER, p_rif VARCHAR) AS $$
BEGIN
    UPDATE incidencia SET rif_valida = p_rif, estado_verificacion = 'confirmado'
    WHERE numero_reporte = p_numero AND estado_verificacion = 'preliminar';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La incidencia % no existe o ya esta confirmada', p_numero;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_prorrogar_incidencia(p_numero INTEGER, p_fecha DATE, p_justificacion VARCHAR) AS $$
BEGIN
    UPDATE incidencia SET fecha_prorroga = p_fecha, justificacion_prorroga = p_justificacion
    WHERE numero_reporte = p_numero AND estado_operativo = 'activo';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe una incidencia activa con el numero %', p_numero;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- R11 y R16: la cierra una institucion (la que la valido o la genero)
CREATE PROCEDURE sp_cerrar_incidencia(p_numero INTEGER, p_rif VARCHAR, p_fecha DATE DEFAULT CURRENT_DATE) AS $$
BEGIN
    UPDATE incidencia SET estado_operativo = 'resuelto', rif_cierra = p_rif, fecha_cierre = p_fecha
    WHERE numero_reporte = p_numero AND estado_operativo = 'activo';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe una incidencia activa con el numero %', p_numero;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_incidencia(p_numero INTEGER) AS $$
BEGIN
    DELETE FROM incidencia WHERE numero_reporte = p_numero;   -- sus notificaciones se borran en cascada
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;


-- ===== Innovaciones =====

CREATE PROCEDURE sp_crear_nivel(p_nombre VARCHAR, p_rutas INTEGER, p_hitos INTEGER, p_descuento NUMERIC) AS $$
BEGIN
    INSERT INTO nivel VALUES (p_nombre, p_rutas, p_hitos, p_descuento);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_modificar_nivel(p_nombre VARCHAR, p_rutas INTEGER, p_hitos INTEGER, p_descuento NUMERIC) AS $$
BEGIN
    UPDATE nivel SET minimo_rutas = p_rutas, minimo_hitos = p_hitos, porcentaje_descuento = p_descuento
    WHERE nombre_nivel = p_nombre;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe el nivel %', p_nombre;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_nivel(p_nombre VARCHAR) AS $$
BEGIN
    DELETE FROM nivel WHERE nombre_nivel = p_nombre;
EXCEPTION
    WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'No se puede borrar el nivel %: ya hay visitantes que lo alcanzaron', p_nombre;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- T6: la coleccion se crea con sus hitos
CREATE PROCEDURE sp_crear_coleccion(
    p_nombre      VARCHAR,
    p_descripcion VARCHAR,
    p_insignia    VARCHAR,
    p_rif         VARCHAR,
    p_hitos       INTEGER[]
) AS $$
BEGIN
    INSERT INTO coleccion VALUES (p_nombre, p_descripcion, p_insignia, p_rif);
    INSERT INTO contiene
    SELECT p_nombre, h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito
    FROM hito h WHERE h.id_evaluable = ANY (p_hitos);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_eliminar_coleccion(p_nombre VARCHAR) AS $$
BEGIN
    DELETE FROM coleccion WHERE nombre_coleccion = p_nombre;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_seguir_ruta(p_tipo VARCHAR, p_numero VARCHAR, p_id_ruta INTEGER) AS $$
BEGIN
    INSERT INTO sigue (tipo_documento, numero_documento, id_ruta) VALUES (p_tipo, p_numero, p_id_ruta);
EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'Ya sigues esta ruta';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_dejar_de_seguir(p_tipo VARCHAR, p_numero VARCHAR, p_id_ruta INTEGER) AS $$
BEGIN
    DELETE FROM sigue WHERE tipo_documento = p_tipo AND numero_documento = p_numero AND id_ruta = p_id_ruta;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE PROCEDURE sp_marcar_leida(p_id_notificacion INTEGER) AS $$
BEGIN
    UPDATE notificacion SET leida = true WHERE id_notificacion = p_id_notificacion;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

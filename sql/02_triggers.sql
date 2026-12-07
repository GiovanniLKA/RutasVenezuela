-- RutasVenezuela - triggers de las restricciones que no caben en un CHECK
-- Cada funcion de trigger se llama igual que su trigger.
-- Los triggers "diferidos" (CONSTRAINT TRIGGER ... DEFERRABLE INITIALLY DEFERRED) se revisan
-- al hacer COMMIT, asi se pueden insertar juntos el padre y sus hijos minimos.
-- Todos son SECURITY DEFINER porque los procedimientos los llaman usuarios sin permisos sobre las tablas.


-- ===== Territorio =====

-- T1: todo estado tiene al menos un municipio
CREATE FUNCTION tg_estado_minimo() RETURNS trigger AS $$
DECLARE
    v_estado VARCHAR;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_estado := OLD.nombre_estado;
    ELSE
        v_estado := NEW.nombre_estado;
    END IF;
    IF EXISTS (SELECT 1 FROM estado WHERE nombre_estado = v_estado)
       AND NOT EXISTS (SELECT 1 FROM municipio WHERE nombre_estado = v_estado) THEN
        RAISE EXCEPTION 'T1: el estado % debe tener al menos un municipio', v_estado;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE CONSTRAINT TRIGGER tg_estado_minimo AFTER INSERT ON estado
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_estado_minimo();

CREATE CONSTRAINT TRIGGER tg_estado_minimo_borrar AFTER DELETE OR UPDATE ON municipio
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_estado_minimo();

-- T2: todo municipio tiene al menos una parroquia
CREATE FUNCTION tg_municipio_minimo() RETURNS trigger AS $$
DECLARE
    v_estado    VARCHAR;
    v_municipio VARCHAR;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_estado := OLD.nombre_estado;
        v_municipio := OLD.nombre_municipio;
    ELSE
        v_estado := NEW.nombre_estado;
        v_municipio := NEW.nombre_municipio;
    END IF;
    IF EXISTS (SELECT 1 FROM municipio WHERE nombre_estado = v_estado AND nombre_municipio = v_municipio)
       AND NOT EXISTS (SELECT 1 FROM parroquia WHERE nombre_estado = v_estado AND nombre_municipio = v_municipio) THEN
        RAISE EXCEPTION 'T2: el municipio % debe tener al menos una parroquia', v_municipio;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE CONSTRAINT TRIGGER tg_municipio_minimo AFTER INSERT ON municipio
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_municipio_minimo();

CREATE CONSTRAINT TRIGGER tg_municipio_minimo_borrar AFTER DELETE OR UPDATE ON parroquia
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_municipio_minimo();


-- ===== Hitos y categorias =====

-- T3 y R18: todo hito tiene categoria; libre acceso <=> no tiene horarios
CREATE FUNCTION tg_hito_minimos() RETURNS trigger AS $$
DECLARE
    v_hito hito%ROWTYPE;
BEGIN
    IF TG_OP = 'DELETE' THEN
        SELECT * INTO v_hito FROM hito
        WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
            = (OLD.nombre_estado, OLD.nombre_municipio, OLD.nombre_parroquia, OLD.nombre_hito);
    ELSE
        SELECT * INTO v_hito FROM hito
        WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
            = (NEW.nombre_estado, NEW.nombre_municipio, NEW.nombre_parroquia, NEW.nombre_hito);
    END IF;
    IF NOT FOUND THEN
        RETURN NULL;   -- el hito ya se borro
    END IF;

    IF NOT EXISTS (SELECT 1 FROM hito_categoria c
                   WHERE (c.nombre_estado, c.nombre_municipio, c.nombre_parroquia, c.nombre_hito)
                       = (v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito)) THEN
        RAISE EXCEPTION 'T3: el hito % debe tener al menos una categoria', v_hito.nombre_hito;
    END IF;

    IF v_hito.libre_acceso = EXISTS (SELECT 1 FROM hito_horario h
                   WHERE (h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito)
                       = (v_hito.nombre_estado, v_hito.nombre_municipio, v_hito.nombre_parroquia, v_hito.nombre_hito)) THEN
        RAISE EXCEPTION 'R18: el hito % es de libre acceso y tiene horarios, o no lo es y no tiene ninguno', v_hito.nombre_hito;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE CONSTRAINT TRIGGER tg_hito_minimos AFTER INSERT OR UPDATE OF libre_acceso ON hito
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_hito_minimos();

CREATE CONSTRAINT TRIGGER tg_hito_minimos_categoria AFTER DELETE OR UPDATE ON hito_categoria
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_hito_minimos();

CREATE CONSTRAINT TRIGGER tg_hito_minimos_horario AFTER INSERT OR DELETE ON hito_horario
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_hito_minimos();

-- T4: toda categoria tiene al menos un hito
CREATE FUNCTION tg_categoria_minimo() RETURNS trigger AS $$
DECLARE
    v_categoria INTEGER;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_categoria := OLD.id_categoria;
    ELSE
        v_categoria := NEW.id_categoria;
    END IF;
    IF EXISTS (SELECT 1 FROM categoria WHERE id_categoria = v_categoria)
       AND NOT EXISTS (SELECT 1 FROM hito_categoria WHERE id_categoria = v_categoria) THEN
        RAISE EXCEPTION 'T4: la categoria % debe estar asignada al menos a un hito', v_categoria;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE CONSTRAINT TRIGGER tg_categoria_minimo AFTER INSERT ON categoria
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_categoria_minimo();

CREATE CONSTRAINT TRIGGER tg_categoria_minimo_borrar AFTER DELETE OR UPDATE ON hito_categoria
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_categoria_minimo();


-- ===== Paradas =====

-- T14: toda parada esta en al menos una via
CREATE FUNCTION tg_parada_minimo() RETURNS trigger AS $$
DECLARE
    v_codigo VARCHAR;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_codigo := OLD.codigo_terminal;
    ELSE
        v_codigo := NEW.codigo_terminal;
    END IF;
    IF EXISTS (SELECT 1 FROM parada WHERE codigo_terminal = v_codigo)
       AND NOT EXISTS (SELECT 1 FROM parada_via WHERE codigo_terminal = v_codigo) THEN
        RAISE EXCEPTION 'T14: la parada % debe estar en al menos una via', v_codigo;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE CONSTRAINT TRIGGER tg_parada_minimo AFTER INSERT ON parada
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_parada_minimo();

CREATE CONSTRAINT TRIGGER tg_parada_minimo_borrar AFTER DELETE OR UPDATE ON parada_via
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_parada_minimo();

-- R6: una parada no puede quedar 'activa' (ofrecerse para transbordo) si todas sus vias tienen cierre total
CREATE FUNCTION tg_parada_vias_cerradas() RETURNS trigger AS $$
BEGIN
    IF NEW.estado_disponibilidad = 'activa'
       AND EXISTS (SELECT 1 FROM parada_via WHERE codigo_terminal = NEW.codigo_terminal)
       AND NOT EXISTS (SELECT 1 FROM parada_via pv JOIN via v ON v.id_via = pv.id_via
                       WHERE pv.codigo_terminal = NEW.codigo_terminal AND v.estado <> 'cierre total') THEN
        RAISE EXCEPTION 'R6: la parada % no puede estar activa porque todas sus vias tienen cierre total', NEW.codigo_terminal;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_parada_vias_cerradas BEFORE INSERT OR UPDATE OF estado_disponibilidad ON parada
FOR EACH ROW EXECUTE FUNCTION tg_parada_vias_cerradas();


-- ===== Rutas =====

-- T5, R4 y T15: la ruta tiene al menos 2 puntos, numerados 1, 2, 3... sin huecos, y al menos una categoria
CREATE FUNCTION tg_ruta_minimos() RETURNS trigger AS $$
DECLARE
    v_ruta    INTEGER;
    v_puntos  INTEGER;
    v_mayor   INTEGER;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_ruta := OLD.id_ruta;
    ELSE
        v_ruta := NEW.id_ruta;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM ruta_turistica WHERE id_ruta = v_ruta) THEN
        RETURN NULL;   -- la ruta ya se borro
    END IF;

    SELECT count(*), max(secuencia_numerica) INTO v_puntos, v_mayor
    FROM secuencia WHERE id_ruta = v_ruta;

    IF v_puntos < 2 THEN
        RAISE EXCEPTION 'T5: la ruta % debe tener al menos dos puntos en su secuencia', v_ruta;
    END IF;
    IF v_mayor <> v_puntos THEN
        RAISE EXCEPTION 'R4: la secuencia de la ruta % debe ser consecutiva desde 1', v_ruta;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM ruta_categoria WHERE id_ruta = v_ruta) THEN
        RAISE EXCEPTION 'T15: la ruta % debe tener al menos una categoria', v_ruta;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE CONSTRAINT TRIGGER tg_ruta_minimos AFTER INSERT ON ruta_turistica
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_ruta_minimos();

CREATE CONSTRAINT TRIGGER tg_ruta_minimos_secuencia AFTER INSERT OR UPDATE OR DELETE ON secuencia
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_ruta_minimos();

CREATE CONSTRAINT TRIGGER tg_ruta_minimos_categoria AFTER DELETE OR UPDATE ON ruta_categoria
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_ruta_minimos();

-- R5: si el primer punto de la ruta es un hito, debe estar en el municipio de origen de la ruta
CREATE FUNCTION tg_secuencia_origen() RETURNS trigger AS $$
DECLARE
    v_hito_estado    VARCHAR;
    v_hito_municipio VARCHAR;
    v_ruta_estado    VARCHAR;
    v_ruta_municipio VARCHAR;
BEGIN
    IF NEW.secuencia_numerica <> 1 THEN
        RETURN NEW;
    END IF;

    SELECT nombre_estado, nombre_municipio INTO v_hito_estado, v_hito_municipio
    FROM hito WHERE id_punto = NEW.id_punto;
    IF NOT FOUND THEN
        RETURN NEW;   -- el primer punto es una parada
    END IF;

    SELECT nombre_estado, nombre_municipio INTO v_ruta_estado, v_ruta_municipio
    FROM (SELECT id_ruta, nombre_estado, nombre_municipio FROM ruta_fija
          UNION ALL
          SELECT id_ruta, nombre_estado, nombre_municipio FROM ruta_dinamica) r
    WHERE r.id_ruta = NEW.id_ruta;

    IF (v_hito_estado, v_hito_municipio) IS DISTINCT FROM (v_ruta_estado, v_ruta_municipio) THEN
        RAISE EXCEPTION 'R5: el primer hito de la ruta debe estar en su municipio de origen (%)', v_ruta_municipio;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_secuencia_origen BEFORE INSERT OR UPDATE ON secuencia
FOR EACH ROW EXECUTE FUNCTION tg_secuencia_origen();


-- ===== Experiencias =====

-- R2: los hitos de una experiencia deben estar en la secuencia de su ruta
CREATE FUNCTION tg_experiencia_hito_ruta() RETURNS trigger AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM experiencia e
        JOIN hito h ON (h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito)
                     = (NEW.nombre_estado, NEW.nombre_municipio, NEW.nombre_parroquia, NEW.nombre_hito)
        JOIN secuencia s ON s.id_ruta = e.id_ruta AND s.id_punto = h.id_punto
        WHERE (e.titulo_representativo, e.fecha_activacion) = (NEW.titulo_representativo, NEW.fecha_activacion)
    ) THEN
        RAISE EXCEPTION 'R2: el hito % no esta en la ruta de la experiencia', NEW.nombre_hito;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_experiencia_hito_ruta BEFORE INSERT OR UPDATE ON experiencia_hito
FOR EACH ROW EXECUTE FUNCTION tg_experiencia_hito_ruta();

-- R3: toda experiencia incluye al menos un hito o un servicio
CREATE FUNCTION tg_experiencia_minimo() RETURNS trigger AS $$
DECLARE
    v_titulo VARCHAR;
    v_fecha  DATE;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_titulo := OLD.titulo_representativo;
        v_fecha := OLD.fecha_activacion;
    ELSE
        v_titulo := NEW.titulo_representativo;
        v_fecha := NEW.fecha_activacion;
    END IF;
    IF EXISTS (SELECT 1 FROM experiencia WHERE titulo_representativo = v_titulo AND fecha_activacion = v_fecha)
       AND NOT EXISTS (SELECT 1 FROM experiencia_hito WHERE titulo_representativo = v_titulo AND fecha_activacion = v_fecha)
       AND NOT EXISTS (SELECT 1 FROM experiencia_servicio WHERE titulo_representativo = v_titulo AND fecha_activacion = v_fecha) THEN
        RAISE EXCEPTION 'R3: la experiencia % debe incluir al menos un hito o un servicio', v_titulo;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE CONSTRAINT TRIGGER tg_experiencia_minimo AFTER INSERT ON experiencia
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_experiencia_minimo();

CREATE CONSTRAINT TRIGGER tg_experiencia_minimo_hito AFTER DELETE OR UPDATE ON experiencia_hito
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_experiencia_minimo();

CREATE CONSTRAINT TRIGGER tg_experiencia_minimo_servicio AFTER DELETE OR UPDATE ON experiencia_servicio
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tg_experiencia_minimo();


-- ===== Credenciales =====

-- R14: el canje se hace dentro del horario del hito (si no es de libre acceso) o del comercio del servicio
CREATE FUNCTION tg_credencial_horario() RETURNS trigger AS $$
DECLARE
    v_dia     VARCHAR;
    v_hora    TIME;
    v_libre   BOOLEAN;
BEGIN
    IF NEW.estado_pase <> 'canjeado' OR (TG_OP = 'UPDATE' AND OLD.estado_pase = 'canjeado') THEN
        RETURN NEW;
    END IF;
    IF TG_OP = 'UPDATE' AND OLD.estado_pase <> 'emitido' THEN
        RAISE EXCEPTION 'R14: solo se puede canjear una credencial emitida (esta %)', OLD.estado_pase;
    END IF;

    v_dia := (ARRAY['lunes','martes','miércoles','jueves','viernes','sábado','domingo'])[extract(isodow FROM NEW.fecha_hora_canje)];
    v_hora := NEW.fecha_hora_canje::time;

    IF NEW.nombre_hito IS NOT NULL THEN
        SELECT libre_acceso INTO v_libre FROM hito
        WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
            = (NEW.nombre_estado, NEW.nombre_municipio, NEW.nombre_parroquia, NEW.nombre_hito);
        IF NOT v_libre AND NOT EXISTS (
            SELECT 1 FROM hito_horario
            WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
                = (NEW.nombre_estado, NEW.nombre_municipio, NEW.nombre_parroquia, NEW.nombre_hito)
              AND dia = v_dia AND v_hora BETWEEN hora_apertura AND hora_cierre) THEN
            RAISE EXCEPTION 'R14: el hito % no esta abierto el % a las %', NEW.nombre_hito, v_dia, to_char(v_hora, 'HH24:MI');
        END IF;
    ELSE
        IF NOT EXISTS (
            SELECT 1 FROM servicio s JOIN comercio c ON c.rif = s.rif_comercio
            WHERE s.nombre_servicio = NEW.nombre_servicio
              AND v_hora BETWEEN c.hora_apertura AND c.hora_cierre) THEN
            RAISE EXCEPTION 'R14: el comercio del servicio % no esta abierto a las %', NEW.nombre_servicio, to_char(v_hora, 'HH24:MI');
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_credencial_horario BEFORE INSERT OR UPDATE ON credencial
FOR EACH ROW EXECUTE FUNCTION tg_credencial_horario();


-- ===== Incidencias =====

-- R9: solo un visitante, un guia o una institucion generan incidencias
CREATE FUNCTION tg_incidencia_generador() RETURNS trigger AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM visitante WHERE id_usuario = NEW.id_usuario_genera)
       AND NOT EXISTS (SELECT 1 FROM guia WHERE id_usuario = NEW.id_usuario_genera)
       AND NOT EXISTS (SELECT 1 FROM institucion WHERE id_usuario = NEW.id_usuario_genera) THEN
        RAISE EXCEPTION 'R9: solo un visitante, un guia o una institucion pueden reportar incidencias';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_incidencia_generador BEFORE INSERT OR UPDATE OF id_usuario_genera ON incidencia
FOR EACH ROW EXECUTE FUNCTION tg_incidencia_generador();

-- R10 y R17: la de visitante o guia nace preliminar y solo se confirma si una institucion la valida;
-- la de una institucion nace confirmada
CREATE FUNCTION tg_incidencia_verificacion() RETURNS trigger AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF EXISTS (SELECT 1 FROM institucion WHERE id_usuario = NEW.id_usuario_genera) THEN
            NEW.estado_verificacion := 'confirmado';
        ELSE
            NEW.estado_verificacion := 'preliminar';
        END IF;
    ELSIF NEW.estado_verificacion = 'confirmado' AND OLD.estado_verificacion = 'preliminar'
          AND NEW.rif_valida IS NULL THEN
        RAISE EXCEPTION 'R10: la incidencia % solo se confirma si la valida una institucion', NEW.numero_reporte;
    ELSIF NEW.estado_verificacion = 'preliminar' AND OLD.estado_verificacion = 'confirmado' THEN
        RAISE EXCEPTION 'R10: una incidencia confirmada no vuelve a preliminar';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_incidencia_verificacion BEFORE INSERT OR UPDATE ON incidencia
FOR EACH ROW EXECUTE FUNCTION tg_incidencia_verificacion();

-- R16: la cierra la institucion que la valido o la institucion que la genero
CREATE FUNCTION tg_incidencia_cierre() RETURNS trigger AS $$
BEGIN
    IF NEW.rif_cierra IS NULL OR NEW.rif_cierra IS NOT DISTINCT FROM OLD.rif_cierra THEN
        RETURN NEW;
    END IF;
    IF NEW.rif_cierra IS DISTINCT FROM NEW.rif_valida
       AND NOT EXISTS (SELECT 1 FROM institucion
                       WHERE rif = NEW.rif_cierra AND id_usuario = NEW.id_usuario_genera) THEN
        RAISE EXCEPTION 'R16: solo la institucion que valido o genero la incidencia puede cerrarla';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_incidencia_cierre BEFORE INSERT OR UPDATE OF rif_cierra ON incidencia
FOR EACH ROW EXECUTE FUNCTION tg_incidencia_cierre();


-- ===== Evaluaciones =====

-- Atributo derivado: marca_verificacion es verdadera si el visitante completo esa ruta
-- o visito ese hito antes de evaluar
CREATE FUNCTION tg_evaluacion_marca() RETURNS trigger AS $$
BEGIN
    NEW.marca_verificacion := EXISTS (
        SELECT 1 FROM recorrido r JOIN ruta_turistica t ON t.id_ruta = r.id_ruta
        WHERE t.id_evaluable = NEW.id_evaluable
          AND r.tipo_documento = NEW.tipo_documento AND r.numero_documento = NEW.numero_documento
          AND r.completado AND r.fecha_fin::date <= NEW.fecha_emision
    ) OR EXISTS (
        SELECT 1 FROM visita v JOIN hito h USING (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
        WHERE h.id_evaluable = NEW.id_evaluable
          AND v.tipo_documento = NEW.tipo_documento AND v.numero_documento = NEW.numero_documento
          AND v.fecha_hora::date <= NEW.fecha_emision
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE TRIGGER tg_evaluacion_marca BEFORE INSERT OR UPDATE ON evaluacion
FOR EACH ROW EXECUTE FUNCTION tg_evaluacion_marca();


-- ===== Categorias excluyentes (T7 a T12) =====

-- Un mismo id no puede estar en dos tablas hijas de la misma categoria.
-- TG_ARGV[0] es la columna del id y los demas argumentos son las otras tablas donde no puede estar.
CREATE FUNCTION tg_exclusivo() RETURNS trigger AS $$
DECLARE
    v_valor TEXT;
    v_tabla TEXT;
    v_usado BOOLEAN;
    i       INTEGER;
BEGIN
    v_valor := to_jsonb(NEW) ->> TG_ARGV[0];
    IF v_valor IS NULL THEN
        RETURN NEW;
    END IF;
    FOR i IN 1 .. TG_NARGS - 1 LOOP
        v_tabla := TG_ARGV[i];
        EXECUTE format('SELECT EXISTS (SELECT 1 FROM %I WHERE %I::text = $1)', v_tabla, TG_ARGV[0])
        INTO v_usado USING v_valor;
        IF v_usado THEN
            RAISE EXCEPTION 'El % % ya pertenece a %; no puede estar tambien en %',
                TG_ARGV[0], v_valor, v_tabla, TG_TABLE_NAME;
        END IF;
    END LOOP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- T7: punto de itinerario
CREATE TRIGGER tg_hito_punto BEFORE INSERT OR UPDATE OF id_punto ON hito
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_punto', 'parada');
CREATE TRIGGER tg_parada_punto BEFORE INSERT OR UPDATE OF id_punto ON parada
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_punto', 'hito');

-- T8: ruta turistica
CREATE TRIGGER tg_ruta_fija_ruta BEFORE INSERT OR UPDATE OF id_ruta ON ruta_fija
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_ruta', 'ruta_dinamica');
CREATE TRIGGER tg_ruta_dinamica_ruta BEFORE INSERT OR UPDATE OF id_ruta ON ruta_dinamica
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_ruta', 'ruta_fija');

-- T9: validador
CREATE TRIGGER tg_guia_validador BEFORE INSERT OR UPDATE OF id_validador ON guia
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_validador', 'comercio');
CREATE TRIGGER tg_comercio_validador BEFORE INSERT OR UPDATE OF id_validador ON comercio
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_validador', 'guia');

-- T10: elemento evaluable
CREATE TRIGGER tg_hito_evaluable BEFORE INSERT OR UPDATE OF id_evaluable ON hito
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_evaluable', 'ruta_turistica');
CREATE TRIGGER tg_ruta_evaluable BEFORE INSERT OR UPDATE OF id_evaluable ON ruta_turistica
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_evaluable', 'hito');

-- T11: elemento afectado
CREATE TRIGGER tg_hito_afectado BEFORE INSERT OR UPDATE OF id_afectado ON hito
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_afectado', 'via');
CREATE TRIGGER tg_via_afectado BEFORE INSERT OR UPDATE OF id_afectado ON via
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_afectado', 'hito');

-- T12: cada usuario es exactamente uno de los cinco actores
CREATE TRIGGER tg_visitante_usuario BEFORE INSERT OR UPDATE OF id_usuario ON visitante
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_usuario', 'guia', 'comercio', 'institucion', 'administrador');
CREATE TRIGGER tg_guia_usuario BEFORE INSERT OR UPDATE OF id_usuario ON guia
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_usuario', 'visitante', 'comercio', 'institucion', 'administrador');
CREATE TRIGGER tg_comercio_usuario BEFORE INSERT OR UPDATE OF id_usuario ON comercio
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_usuario', 'visitante', 'guia', 'institucion', 'administrador');
CREATE TRIGGER tg_institucion_usuario BEFORE INSERT OR UPDATE OF id_usuario ON institucion
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_usuario', 'visitante', 'guia', 'comercio', 'administrador');
CREATE TRIGGER tg_administrador_usuario BEFORE INSERT OR UPDATE OF id_usuario ON administrador
FOR EACH ROW EXECUTE FUNCTION tg_exclusivo('id_usuario', 'visitante', 'guia', 'comercio', 'institucion');

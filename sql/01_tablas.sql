-- RutasVenezuela - creacion de tablas (PostgreSQL 16)
-- Sale del modelo relacional de la seccion 7.1 del documento de la primera entrega.
-- Nombres de las restricciones:
--   PK_tabla, AK_tabla (UNIQUE), FK_tabla_referenciada,
--   DOM_tabla__columna (dominio), EXP_tabla_R_n (restriccion explicita Rn), EXP_tabla_T_n (traduccion Tn).
-- Las restricciones explicitas (EXP_) se agregan al final con ALTER TABLE.
-- Las que no caben en un CHECK van en 02_triggers.sql.

-- Tablas de las categorias (solo tienen la clave sustituta)

CREATE TABLE punto_itinerario (
    id_punto SERIAL NOT NULL,
    CONSTRAINT PK_PUNTO_ITINERARIO PRIMARY KEY (id_punto)
);

CREATE TABLE elemento_evaluable (
    id_evaluable SERIAL NOT NULL,
    CONSTRAINT PK_ELEMENTO_EVALUABLE PRIMARY KEY (id_evaluable)
);

CREATE TABLE elemento_afectado (
    id_afectado SERIAL NOT NULL,
    CONSTRAINT PK_ELEMENTO_AFECTADO PRIMARY KEY (id_afectado)
);

CREATE TABLE validador (
    id_validador SERIAL NOT NULL,
    CONSTRAINT PK_VALIDADOR PRIMARY KEY (id_validador)
);

CREATE TABLE usuario (
    id_usuario SERIAL NOT NULL,
    contrasena VARCHAR(100) NOT NULL,
    CONSTRAINT PK_USUARIO PRIMARY KEY (id_usuario)
);

-- Territorio e Hitos

CREATE TABLE estado (
    nombre_estado VARCHAR(60) NOT NULL,
    CONSTRAINT PK_ESTADO PRIMARY KEY (nombre_estado)
);

CREATE TABLE municipio (
    nombre_estado    VARCHAR(60) NOT NULL,
    nombre_municipio VARCHAR(60) NOT NULL,
    CONSTRAINT PK_MUNICIPIO PRIMARY KEY (nombre_estado, nombre_municipio),
    CONSTRAINT FK_MUNICIPIO_ESTADO FOREIGN KEY (nombre_estado) REFERENCES estado
);

CREATE TABLE parroquia (
    nombre_estado    VARCHAR(60) NOT NULL,
    nombre_municipio VARCHAR(60) NOT NULL,
    nombre_parroquia VARCHAR(60) NOT NULL,
    CONSTRAINT PK_PARROQUIA PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia),
    CONSTRAINT FK_PARROQUIA_MUNICIPIO FOREIGN KEY (nombre_estado, nombre_municipio) REFERENCES municipio
);

CREATE TABLE categoria (
    id_categoria SERIAL NOT NULL,
    nombre       VARCHAR(60) NOT NULL,
    CONSTRAINT PK_CATEGORIA PRIMARY KEY (id_categoria)
);

CREATE TABLE via (
    id_via              SERIAL NOT NULL,
    nombre_tramo        VARCHAR(100) NOT NULL,
    tipo                VARCHAR(20) NOT NULL,
    condiciones_terreno VARCHAR(200) NOT NULL,
    estado              VARCHAR(20) NOT NULL,
    elevacion_inicio    NUMERIC(7,2) NOT NULL,
    elevacion_fin       NUMERIC(7,2) NOT NULL,
    id_afectado         INTEGER NOT NULL,
    CONSTRAINT PK_VIA PRIMARY KEY (id_via),
    CONSTRAINT AK_VIA UNIQUE (id_afectado),
    CONSTRAINT FK_VIA_ELEMENTO_AFECTADO FOREIGN KEY (id_afectado) REFERENCES elemento_afectado,
    CONSTRAINT DOM_VIA__TIPO CHECK (tipo IN ('calle', 'avenida', 'bulevar', 'caminería', 'sendero', 'escalinata', 'puente')),
    CONSTRAINT DOM_VIA__ESTADO CHECK (estado IN ('habilitada', 'cierre parcial', 'cierre total'))
);

CREATE TABLE via_modo (
    id_via         INTEGER NOT NULL,
    modo_recorrido VARCHAR(25) NOT NULL,
    CONSTRAINT PK_VIA_MODO PRIMARY KEY (id_via, modo_recorrido),
    CONSTRAINT FK_VIA_MODO_VIA FOREIGN KEY (id_via) REFERENCES via ON DELETE CASCADE,
    CONSTRAINT DOM_VIA_MODO__MODO_RECORRIDO CHECK (modo_recorrido IN ('a pie', 'bicicleta', 'transporte público', 'vehículo adaptado'))
);

CREATE TABLE hito (
    nombre_estado       VARCHAR(60) NOT NULL,
    nombre_municipio    VARCHAR(60) NOT NULL,
    nombre_parroquia    VARCHAR(60) NOT NULL,
    nombre_hito         VARCHAR(100) NOT NULL,
    estado_operativo    VARCHAR(30) NOT NULL,
    libre_acceso        BOOLEAN NOT NULL,
    estado_conservacion VARCHAR(100) NOT NULL,
    latitud             NUMERIC(9,6) NOT NULL,
    longitud            NUMERIC(9,6) NOT NULL,
    elevacion           NUMERIC(7,2) NOT NULL,
    altura_estructura   NUMERIC(6,2) NULL,
    id_via              INTEGER NOT NULL,
    id_punto            INTEGER NULL,
    id_evaluable        INTEGER NOT NULL,
    id_afectado         INTEGER NOT NULL,
    CONSTRAINT PK_HITO PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito),
    CONSTRAINT AK_HITO_ID_PUNTO UNIQUE (id_punto),
    CONSTRAINT AK_HITO_ID_EVALUABLE UNIQUE (id_evaluable),
    CONSTRAINT AK_HITO_ID_AFECTADO UNIQUE (id_afectado),
    CONSTRAINT FK_HITO_VIA FOREIGN KEY (id_via) REFERENCES via,
    CONSTRAINT FK_HITO_PUNTO_ITINERARIO FOREIGN KEY (id_punto) REFERENCES punto_itinerario,
    CONSTRAINT FK_HITO_ELEMENTO_EVALUABLE FOREIGN KEY (id_evaluable) REFERENCES elemento_evaluable,
    CONSTRAINT FK_HITO_ELEMENTO_AFECTADO FOREIGN KEY (id_afectado) REFERENCES elemento_afectado,
    CONSTRAINT FK_HITO_PARROQUIA FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia) REFERENCES parroquia,
    CONSTRAINT DOM_HITO__ESTADO_OPERATIVO CHECK (estado_operativo IN ('disponible', 'en restauración', 'clausurado temporalmente', 'cerrado permanentemente')),
    CONSTRAINT DOM_HITO__LATITUD CHECK (latitud BETWEEN -90 AND 90),
    CONSTRAINT DOM_HITO__LONGITUD CHECK (longitud BETWEEN -180 AND 180),
    CONSTRAINT DOM_HITO__ALTURA_ESTRUCTURA CHECK (altura_estructura >= 0)
);

CREATE TABLE hito_horario (
    nombre_estado    VARCHAR(60) NOT NULL,
    nombre_municipio VARCHAR(60) NOT NULL,
    nombre_parroquia VARCHAR(60) NOT NULL,
    nombre_hito      VARCHAR(100) NOT NULL,
    dia              VARCHAR(9) NOT NULL,
    hora_apertura    TIME NOT NULL,
    hora_cierre      TIME NOT NULL,
    CONSTRAINT PK_HITO_HORARIO PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, dia),
    CONSTRAINT FK_HITO_HORARIO_HITO FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) REFERENCES hito ON DELETE CASCADE,
    CONSTRAINT DOM_HITO_HORARIO__DIA CHECK (dia IN ('lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'))
);

CREATE TABLE hito_categoria (
    nombre_estado    VARCHAR(60) NOT NULL,
    nombre_municipio VARCHAR(60) NOT NULL,
    nombre_parroquia VARCHAR(60) NOT NULL,
    nombre_hito      VARCHAR(100) NOT NULL,
    id_categoria     INTEGER NOT NULL,
    CONSTRAINT PK_HITO_CATEGORIA PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, id_categoria),
    CONSTRAINT FK_HITO_CATEGORIA_CATEGORIA FOREIGN KEY (id_categoria) REFERENCES categoria,
    CONSTRAINT FK_HITO_CATEGORIA_HITO FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) REFERENCES hito ON DELETE CASCADE
);

CREATE TABLE evento_temporal (
    id_evento        SERIAL NOT NULL,
    nombre           VARCHAR(100) NOT NULL,
    fecha_inicio     DATE NOT NULL,
    fecha_fin        DATE NOT NULL,
    nombre_estado    VARCHAR(60) NOT NULL,
    nombre_municipio VARCHAR(60) NOT NULL,
    nombre_parroquia VARCHAR(60) NOT NULL,
    nombre_hito      VARCHAR(100) NOT NULL,
    CONSTRAINT PK_EVENTO_TEMPORAL PRIMARY KEY (id_evento),
    CONSTRAINT FK_EVENTO_TEMPORAL_HITO FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) REFERENCES hito ON DELETE CASCADE
);

CREATE TABLE punto_anclaje (
    id_anclaje           SERIAL NOT NULL,
    latitud              NUMERIC(9,6) NOT NULL,
    longitud             NUMERIC(9,6) NOT NULL,
    altitud_suelo        NUMERIC(6,2) NOT NULL,
    azimut               NUMERIC(5,2) NOT NULL,
    inclinacion          NUMERIC(5,2) NOT NULL,
    rotacion             NUMERIC(5,2) NOT NULL,
    id_recurso_3d        VARCHAR(100) NOT NULL,
    radio_activacion     NUMERIC(7,2) NOT NULL,
    escala_visualizacion NUMERIC(5,2) NOT NULL,
    nombre_estado        VARCHAR(60) NOT NULL,
    nombre_municipio     VARCHAR(60) NOT NULL,
    nombre_parroquia     VARCHAR(60) NOT NULL,
    nombre_hito          VARCHAR(100) NOT NULL,
    CONSTRAINT PK_PUNTO_ANCLAJE PRIMARY KEY (id_anclaje),
    CONSTRAINT FK_PUNTO_ANCLAJE_HITO FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) REFERENCES hito ON DELETE CASCADE,
    CONSTRAINT DOM_PUNTO_ANCLAJE__LATITUD CHECK (latitud BETWEEN -90 AND 90),
    CONSTRAINT DOM_PUNTO_ANCLAJE__LONGITUD CHECK (longitud BETWEEN -180 AND 180),
    CONSTRAINT DOM_PUNTO_ANCLAJE__AZIMUT CHECK (azimut BETWEEN 0 AND 360),
    CONSTRAINT DOM_PUNTO_ANCLAJE__INCLINACION CHECK (inclinacion BETWEEN -90 AND 90),
    CONSTRAINT DOM_PUNTO_ANCLAJE__ROTACION CHECK (rotacion BETWEEN -180 AND 180),
    CONSTRAINT DOM_PUNTO_ANCLAJE__ALTITUD_SUELO CHECK (altitud_suelo >= 0),
    CONSTRAINT DOM_PUNTO_ANCLAJE__RADIO_ACTIVACION CHECK (radio_activacion > 0),
    CONSTRAINT DOM_PUNTO_ANCLAJE__ESCALA_VISUALIZACION CHECK (escala_visualizacion > 0)
);

-- Rutas y Movilidad

CREATE TABLE parada (
    codigo_terminal               VARCHAR(20) NOT NULL,
    nombre                        VARCHAR(100) NOT NULL,
    modalidad_transporte          VARCHAR(25) NOT NULL,
    tarifa_basica                 NUMERIC(10,2) NOT NULL,
    nivel_adecuacion              VARCHAR(50) NOT NULL,
    latitud                       NUMERIC(9,6) NOT NULL,
    longitud                      NUMERIC(9,6) NOT NULL,
    elevacion                     NUMERIC(7,2) NOT NULL,
    hora_apertura                 TIME NOT NULL,
    hora_cierre                   TIME NOT NULL,
    estado_disponibilidad         VARCHAR(20) NOT NULL,
    frecuencia_promedio           INTEGER NOT NULL,
    capacidad_maxima_aforo        INTEGER NOT NULL,
    techo_marquesina              BOOLEAN NOT NULL,
    iluminacion_nocturna          BOOLEAN NOT NULL,
    taquilla                      BOOLEAN NOT NULL,
    vigilancia                    BOOLEAN NOT NULL,
    estacionamiento_transferencia BOOLEAN NOT NULL,
    resguardo_bicicletas          BOOLEAN NOT NULL,
    id_punto                      INTEGER NULL,
    CONSTRAINT PK_PARADA PRIMARY KEY (codigo_terminal),
    CONSTRAINT AK_PARADA UNIQUE (id_punto),
    CONSTRAINT FK_PARADA_PUNTO_ITINERARIO FOREIGN KEY (id_punto) REFERENCES punto_itinerario,
    CONSTRAINT DOM_PARADA__MODALIDAD_TRANSPORTE CHECK (modalidad_transporte IN ('metro', 'autobús', 'embarcadero lacustre', 'embarcadero costero', 'transporte por cable')),
    CONSTRAINT DOM_PARADA__ESTADO_DISPONIBILIDAD CHECK (estado_disponibilidad IN ('activa', 'en mantenimiento', 'fuera de servicio')),
    CONSTRAINT DOM_PARADA__TARIFA_BASICA CHECK (tarifa_basica >= 0),
    CONSTRAINT DOM_PARADA__FRECUENCIA_PROMEDIO CHECK (frecuencia_promedio > 0),
    CONSTRAINT DOM_PARADA__CAPACIDAD_MAXIMA_AFORO CHECK (capacidad_maxima_aforo > 0),
    CONSTRAINT DOM_PARADA__LATITUD CHECK (latitud BETWEEN -90 AND 90),
    CONSTRAINT DOM_PARADA__LONGITUD CHECK (longitud BETWEEN -180 AND 180)
);

CREATE TABLE parada_hito (
    codigo_terminal  VARCHAR(20) NOT NULL,
    nombre_estado    VARCHAR(60) NOT NULL,
    nombre_municipio VARCHAR(60) NOT NULL,
    nombre_parroquia VARCHAR(60) NOT NULL,
    nombre_hito      VARCHAR(100) NOT NULL,
    CONSTRAINT PK_PARADA_HITO PRIMARY KEY (codigo_terminal, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito),
    CONSTRAINT FK_PARADA_HITO_PARADA FOREIGN KEY (codigo_terminal) REFERENCES parada ON DELETE CASCADE,
    CONSTRAINT FK_PARADA_HITO_HITO FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) REFERENCES hito ON DELETE CASCADE
);

CREATE TABLE parada_via (
    codigo_terminal VARCHAR(20) NOT NULL,
    id_via          INTEGER NOT NULL,
    CONSTRAINT PK_PARADA_VIA PRIMARY KEY (codigo_terminal, id_via),
    CONSTRAINT FK_PARADA_VIA_PARADA FOREIGN KEY (codigo_terminal) REFERENCES parada ON DELETE CASCADE,
    CONSTRAINT FK_PARADA_VIA_VIA FOREIGN KEY (id_via) REFERENCES via
);

CREATE TABLE ruta_turistica (
    id_ruta              SERIAL NOT NULL,
    duracion_estimada    INTEGER NOT NULL,
    mejor_horario_inicio TIME NOT NULL,
    nivel_dificultad     VARCHAR(5) NOT NULL,
    id_evaluable         INTEGER NOT NULL,
    CONSTRAINT PK_RUTA_TURISTICA PRIMARY KEY (id_ruta),
    CONSTRAINT AK_RUTA_TURISTICA UNIQUE (id_evaluable),
    CONSTRAINT FK_RUTA_TURISTICA_ELEMENTO_EVALUABLE FOREIGN KEY (id_evaluable) REFERENCES elemento_evaluable,
    CONSTRAINT DOM_RUTA_TURISTICA__NIVEL_DIFICULTAD CHECK (nivel_dificultad IN ('bajo', 'medio', 'alto'))
);

CREATE TABLE ruta_fija (
    nombre_estado    VARCHAR(60) NOT NULL,
    nombre_municipio VARCHAR(60) NOT NULL,
    nombre_ruta      VARCHAR(100) NOT NULL,
    id_ruta          INTEGER NOT NULL,
    CONSTRAINT PK_RUTA_FIJA PRIMARY KEY (nombre_estado, nombre_municipio, nombre_ruta),
    CONSTRAINT AK_RUTA_FIJA UNIQUE (id_ruta),
    CONSTRAINT FK_RUTA_FIJA_RUTA_TURISTICA FOREIGN KEY (id_ruta) REFERENCES ruta_turistica,
    CONSTRAINT FK_RUTA_FIJA_MUNICIPIO FOREIGN KEY (nombre_estado, nombre_municipio) REFERENCES municipio
);

CREATE TABLE secuencia (
    id_ruta               INTEGER NOT NULL,
    id_punto              INTEGER NOT NULL,
    secuencia_numerica    INTEGER NOT NULL,
    tiempo_desde_anterior INTEGER NOT NULL,
    distancia             NUMERIC(8,2) NOT NULL,
    CONSTRAINT PK_SECUENCIA PRIMARY KEY (id_ruta, id_punto),
    CONSTRAINT AK_SECUENCIA UNIQUE (id_ruta, secuencia_numerica),
    CONSTRAINT FK_SECUENCIA_RUTA_TURISTICA FOREIGN KEY (id_ruta) REFERENCES ruta_turistica ON DELETE CASCADE,
    CONSTRAINT FK_SECUENCIA_PUNTO_ITINERARIO FOREIGN KEY (id_punto) REFERENCES punto_itinerario,
    CONSTRAINT DOM_SECUENCIA__SECUENCIA_NUMERICA CHECK (secuencia_numerica >= 1),
    CONSTRAINT DOM_SECUENCIA__TIEMPO_DESDE_ANTERIOR CHECK (tiempo_desde_anterior >= 0),
    CONSTRAINT DOM_SECUENCIA__DISTANCIA CHECK (distancia >= 0)
);

CREATE TABLE ruta_categoria (
    id_ruta      INTEGER NOT NULL,
    id_categoria INTEGER NOT NULL,
    CONSTRAINT PK_RUTA_CATEGORIA PRIMARY KEY (id_ruta, id_categoria),
    CONSTRAINT FK_RUTA_CATEGORIA_RUTA_TURISTICA FOREIGN KEY (id_ruta) REFERENCES ruta_turistica ON DELETE CASCADE,
    CONSTRAINT FK_RUTA_CATEGORIA_CATEGORIA FOREIGN KEY (id_categoria) REFERENCES categoria
);

-- Usuarios y Comercio

CREATE TABLE visitante (
    tipo_documento      VARCHAR(10) NOT NULL,
    numero_documento    VARCHAR(20) NOT NULL,
    nombres             VARCHAR(60) NOT NULL,
    apellidos           VARCHAR(60) NOT NULL,
    pais_origen         VARCHAR(60) NOT NULL,
    idioma_nativo       VARCHAR(30) NOT NULL,
    telefono_emergencia VARCHAR(20) NOT NULL,
    grupo_sanguineo     VARCHAR(3) NOT NULL,
    id_usuario          INTEGER NOT NULL,
    CONSTRAINT PK_VISITANTE PRIMARY KEY (tipo_documento, numero_documento),
    CONSTRAINT AK_VISITANTE UNIQUE (id_usuario),
    CONSTRAINT FK_VISITANTE_USUARIO FOREIGN KEY (id_usuario) REFERENCES usuario,
    CONSTRAINT DOM_VISITANTE__TIPO_DOCUMENTO CHECK (tipo_documento IN ('cédula', 'pasaporte')),
    CONSTRAINT DOM_VISITANTE__GRUPO_SANGUINEO CHECK (grupo_sanguineo IN ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'))
);

CREATE TABLE visitante_accesibilidad (
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    especificacion   VARCHAR(100) NOT NULL,
    CONSTRAINT PK_VISITANTE_ACCESIBILIDAD PRIMARY KEY (tipo_documento, numero_documento, especificacion),
    CONSTRAINT FK_VISITANTE_ACCESIBILIDAD_VISITANTE FOREIGN KEY (tipo_documento, numero_documento) REFERENCES visitante ON DELETE CASCADE
);

CREATE TABLE ruta_dinamica (
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    nombre_estado    VARCHAR(60) NOT NULL,
    nombre_municipio VARCHAR(60) NOT NULL,
    nombre_ruta      VARCHAR(100) NOT NULL,
    id_ruta          INTEGER NOT NULL,
    CONSTRAINT PK_RUTA_DINAMICA PRIMARY KEY (tipo_documento, numero_documento, nombre_estado, nombre_municipio, nombre_ruta),
    CONSTRAINT AK_RUTA_DINAMICA UNIQUE (id_ruta),
    CONSTRAINT FK_RUTA_DINAMICA_RUTA_TURISTICA FOREIGN KEY (id_ruta) REFERENCES ruta_turistica,
    CONSTRAINT FK_RUTA_DINAMICA_VISITANTE FOREIGN KEY (tipo_documento, numero_documento) REFERENCES visitante,
    CONSTRAINT FK_RUTA_DINAMICA_MUNICIPIO FOREIGN KEY (nombre_estado, nombre_municipio) REFERENCES municipio
);

CREATE TABLE ruta_dinamica_preferencia (
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    nombre_estado    VARCHAR(60) NOT NULL,
    nombre_municipio VARCHAR(60) NOT NULL,
    nombre_ruta      VARCHAR(100) NOT NULL,
    preferencia      VARCHAR(25) NOT NULL,
    CONSTRAINT PK_RUTA_DINAMICA_PREFERENCIA PRIMARY KEY (tipo_documento, numero_documento, nombre_estado, nombre_municipio, nombre_ruta, preferencia),
    CONSTRAINT FK_RUTA_DINAMICA_PREFERENCIA_RUTA_DINAMICA FOREIGN KEY (tipo_documento, numero_documento, nombre_estado, nombre_municipio, nombre_ruta) REFERENCES ruta_dinamica ON DELETE CASCADE,
    CONSTRAINT DOM_RUTA_DINAMICA_PREFERENCIA__PREFERENCIA CHECK (preferencia IN ('a pie', 'bicicleta', 'transporte público', 'vehículo adaptado'))
);

CREATE TABLE guia (
    registro_turistico_nacional VARCHAR(20) NOT NULL,
    codigo_licencia             VARCHAR(20) NOT NULL,
    acreditacion_oficial        VARCHAR(100) NOT NULL,
    anios_trayectoria           INTEGER NOT NULL,
    tarifa_horaria              NUMERIC(10,2) NOT NULL,
    zona_geografica_asignada    VARCHAR(100) NOT NULL,
    id_usuario                  INTEGER NOT NULL,
    id_validador                INTEGER NULL,
    CONSTRAINT PK_GUIA PRIMARY KEY (registro_turistico_nacional, codigo_licencia),
    CONSTRAINT AK_GUIA_ID_USUARIO UNIQUE (id_usuario),
    CONSTRAINT AK_GUIA_ID_VALIDADOR UNIQUE (id_validador),
    CONSTRAINT FK_GUIA_USUARIO FOREIGN KEY (id_usuario) REFERENCES usuario,
    CONSTRAINT FK_GUIA_VALIDADOR FOREIGN KEY (id_validador) REFERENCES validador,
    CONSTRAINT DOM_GUIA__ANIOS_TRAYECTORIA CHECK (anios_trayectoria >= 0),
    CONSTRAINT DOM_GUIA__TARIFA_HORARIA CHECK (tarifa_horaria > 0)
);

CREATE TABLE guia_idioma (
    registro_turistico_nacional VARCHAR(20) NOT NULL,
    codigo_licencia             VARCHAR(20) NOT NULL,
    idioma                      VARCHAR(30) NOT NULL,
    CONSTRAINT PK_GUIA_IDIOMA PRIMARY KEY (registro_turistico_nacional, codigo_licencia, idioma),
    CONSTRAINT FK_GUIA_IDIOMA_GUIA FOREIGN KEY (registro_turistico_nacional, codigo_licencia) REFERENCES guia ON DELETE CASCADE
);

CREATE TABLE guia_especialidad (
    registro_turistico_nacional VARCHAR(20) NOT NULL,
    codigo_licencia             VARCHAR(20) NOT NULL,
    especialidad                VARCHAR(60) NOT NULL,
    CONSTRAINT PK_GUIA_ESPECIALIDAD PRIMARY KEY (registro_turistico_nacional, codigo_licencia, especialidad),
    CONSTRAINT FK_GUIA_ESPECIALIDAD_GUIA FOREIGN KEY (registro_turistico_nacional, codigo_licencia) REFERENCES guia ON DELETE CASCADE
);

CREATE TABLE adscripcion (
    id_ruta                     INTEGER NOT NULL,
    registro_turistico_nacional VARCHAR(20) NOT NULL,
    codigo_licencia             VARCHAR(20) NOT NULL,
    CONSTRAINT PK_ADSCRIPCION PRIMARY KEY (id_ruta, registro_turistico_nacional, codigo_licencia),
    CONSTRAINT FK_ADSCRIPCION_RUTA_TURISTICA FOREIGN KEY (id_ruta) REFERENCES ruta_turistica ON DELETE CASCADE,
    CONSTRAINT FK_ADSCRIPCION_GUIA FOREIGN KEY (registro_turistico_nacional, codigo_licencia) REFERENCES guia ON DELETE CASCADE
);

CREATE TABLE comercio (
    rif                           VARCHAR(12) NOT NULL,
    razon_social                  VARCHAR(100) NOT NULL,
    categoria_comercial           VARCHAR(60) NOT NULL,
    aforo_personas                INTEGER NOT NULL,
    numero_permiso_sanitario      VARCHAR(30) NOT NULL,
    hora_apertura                 TIME NOT NULL,
    hora_cierre                   TIME NOT NULL,
    cuenta_bancaria_institucional VARCHAR(20) NOT NULL,
    latitud                       NUMERIC(9,6) NOT NULL,
    longitud                      NUMERIC(9,6) NOT NULL,
    elevacion                     NUMERIC(7,2) NOT NULL,
    id_usuario                    INTEGER NOT NULL,
    id_validador                  INTEGER NULL,
    CONSTRAINT PK_COMERCIO PRIMARY KEY (rif),
    CONSTRAINT AK_COMERCIO_RAZON_SOCIAL UNIQUE (razon_social),
    CONSTRAINT AK_COMERCIO_ID_USUARIO UNIQUE (id_usuario),
    CONSTRAINT AK_COMERCIO_ID_VALIDADOR UNIQUE (id_validador),
    CONSTRAINT FK_COMERCIO_USUARIO FOREIGN KEY (id_usuario) REFERENCES usuario,
    CONSTRAINT FK_COMERCIO_VALIDADOR FOREIGN KEY (id_validador) REFERENCES validador,
    CONSTRAINT DOM_COMERCIO__AFORO_PERSONAS CHECK (aforo_personas > 0),
    CONSTRAINT DOM_COMERCIO__LATITUD CHECK (latitud BETWEEN -90 AND 90),
    CONSTRAINT DOM_COMERCIO__LONGITUD CHECK (longitud BETWEEN -180 AND 180)
);

CREATE TABLE institucion (
    rif                           VARCHAR(12) NOT NULL,
    denominacion_oficial          VARCHAR(150) NOT NULL,
    nivel_territorial_competencia VARCHAR(12) NOT NULL,
    nombre_funcionario            VARCHAR(100) NOT NULL,
    decreto_adscripcion           VARCHAR(100) NOT NULL,
    id_usuario                    INTEGER NOT NULL,
    CONSTRAINT PK_INSTITUCION PRIMARY KEY (rif),
    CONSTRAINT AK_INSTITUCION_DENOMINACION_OFICIAL UNIQUE (denominacion_oficial),
    CONSTRAINT AK_INSTITUCION_ID_USUARIO UNIQUE (id_usuario),
    CONSTRAINT FK_INSTITUCION_USUARIO FOREIGN KEY (id_usuario) REFERENCES usuario,
    CONSTRAINT DOM_INSTITUCION__NIVEL_TERRITORIAL_COMPETENCIA CHECK (nivel_territorial_competencia IN ('nacional', 'estadal', 'municipal', 'parroquial'))
);

CREATE TABLE administrador (
    usuario    VARCHAR(30) NOT NULL,
    nombre     VARCHAR(100) NOT NULL,
    id_usuario INTEGER NOT NULL,
    CONSTRAINT PK_ADMINISTRADOR PRIMARY KEY (usuario),
    CONSTRAINT AK_ADMINISTRADOR UNIQUE (id_usuario),
    CONSTRAINT FK_ADMINISTRADOR_USUARIO FOREIGN KEY (id_usuario) REFERENCES usuario
);

CREATE TABLE servicio (
    nombre_servicio VARCHAR(100) NOT NULL,
    tipologia       VARCHAR(60) NOT NULL,
    rif_comercio    VARCHAR(12) NOT NULL,
    CONSTRAINT PK_SERVICIO PRIMARY KEY (nombre_servicio),
    CONSTRAINT FK_SERVICIO_COMERCIO FOREIGN KEY (rif_comercio) REFERENCES comercio
);

CREATE TABLE experiencia (
    titulo_representativo       VARCHAR(100) NOT NULL,
    fecha_activacion            DATE NOT NULL,
    descripcion                 VARCHAR(500) NOT NULL,
    precio_total                NUMERIC(10,2) NOT NULL,
    cupo_maximo                 INTEGER NOT NULL,
    porcentaje_descuento        NUMERIC(5,2) NOT NULL,
    fecha_vencimiento           DATE NOT NULL,
    codigo_promocional          VARCHAR(20) NULL,
    rif_comercio                VARCHAR(12) NOT NULL,
    registro_turistico_nacional VARCHAR(20) NOT NULL,
    codigo_licencia             VARCHAR(20) NOT NULL,
    id_ruta                     INTEGER NOT NULL,
    CONSTRAINT PK_EXPERIENCIA PRIMARY KEY (titulo_representativo, fecha_activacion),
    CONSTRAINT FK_EXPERIENCIA_COMERCIO FOREIGN KEY (rif_comercio) REFERENCES comercio,
    CONSTRAINT FK_EXPERIENCIA_RUTA_TURISTICA FOREIGN KEY (id_ruta) REFERENCES ruta_turistica,
    CONSTRAINT FK_EXPERIENCIA_GUIA FOREIGN KEY (registro_turistico_nacional, codigo_licencia) REFERENCES guia,
    CONSTRAINT DOM_EXPERIENCIA__CUPO_MAXIMO CHECK (cupo_maximo >= 1),
    CONSTRAINT DOM_EXPERIENCIA__PORCENTAJE_DESCUENTO CHECK (porcentaje_descuento BETWEEN 0 AND 100),
    CONSTRAINT DOM_EXPERIENCIA__PRECIO_TOTAL CHECK (precio_total > 0)
);

CREATE TABLE experiencia_hito (
    titulo_representativo VARCHAR(100) NOT NULL,
    fecha_activacion      DATE NOT NULL,
    nombre_estado         VARCHAR(60) NOT NULL,
    nombre_municipio      VARCHAR(60) NOT NULL,
    nombre_parroquia      VARCHAR(60) NOT NULL,
    nombre_hito           VARCHAR(100) NOT NULL,
    CONSTRAINT PK_EXPERIENCIA_HITO PRIMARY KEY (titulo_representativo, fecha_activacion, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito),
    CONSTRAINT FK_EXPERIENCIA_HITO_EXPERIENCIA FOREIGN KEY (titulo_representativo, fecha_activacion) REFERENCES experiencia ON DELETE CASCADE,
    CONSTRAINT FK_EXPERIENCIA_HITO_HITO FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) REFERENCES hito
);

CREATE TABLE experiencia_servicio (
    titulo_representativo VARCHAR(100) NOT NULL,
    fecha_activacion      DATE NOT NULL,
    nombre_servicio       VARCHAR(100) NOT NULL,
    CONSTRAINT PK_EXPERIENCIA_SERVICIO PRIMARY KEY (titulo_representativo, fecha_activacion, nombre_servicio),
    CONSTRAINT FK_EXPERIENCIA_SERVICIO_SERVICIO FOREIGN KEY (nombre_servicio) REFERENCES servicio,
    CONSTRAINT FK_EXPERIENCIA_SERVICIO_EXPERIENCIA FOREIGN KEY (titulo_representativo, fecha_activacion) REFERENCES experiencia ON DELETE CASCADE
);

CREATE TABLE credencial (
    codigo_verificacion    VARCHAR(20) NOT NULL,
    fecha_hora_programada  TIMESTAMP NOT NULL,
    monto_abonado          NUMERIC(10,2) NOT NULL,
    cantidad_beneficiarios INTEGER NOT NULL,
    estado_pase            VARCHAR(10) NOT NULL,
    fecha_hora_canje       TIMESTAMP NULL,
    tipo_documento         VARCHAR(10) NOT NULL,
    numero_documento       VARCHAR(20) NOT NULL,
    id_validador           INTEGER NULL,
    nombre_estado          VARCHAR(60) NULL,
    nombre_municipio       VARCHAR(60) NULL,
    nombre_parroquia       VARCHAR(60) NULL,
    nombre_hito            VARCHAR(100) NULL,
    nombre_servicio        VARCHAR(100) NULL,
    CONSTRAINT PK_CREDENCIAL PRIMARY KEY (codigo_verificacion),
    CONSTRAINT FK_CREDENCIAL_VALIDADOR FOREIGN KEY (id_validador) REFERENCES validador,
    CONSTRAINT FK_CREDENCIAL_SERVICIO FOREIGN KEY (nombre_servicio) REFERENCES servicio,
    CONSTRAINT FK_CREDENCIAL_VISITANTE FOREIGN KEY (tipo_documento, numero_documento) REFERENCES visitante,
    CONSTRAINT FK_CREDENCIAL_HITO FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) REFERENCES hito,
    CONSTRAINT DOM_CREDENCIAL__ESTADO_PASE CHECK (estado_pase IN ('emitido', 'canjeado', 'cancelado', 'vencido')),
    CONSTRAINT DOM_CREDENCIAL__CANTIDAD_BENEFICIARIOS CHECK (cantidad_beneficiarios >= 1),
    CONSTRAINT DOM_CREDENCIAL__MONTO_ABONADO CHECK (monto_abonado >= 0)
);

-- Comunidad y Monitoreo

CREATE TABLE recorrido (
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    fecha_inicio     TIMESTAMP NOT NULL,
    fecha_fin        TIMESTAMP NULL,
    completado       BOOLEAN NOT NULL DEFAULT false,
    id_ruta          INTEGER NOT NULL,
    CONSTRAINT PK_RECORRIDO PRIMARY KEY (tipo_documento, numero_documento, fecha_inicio),
    CONSTRAINT FK_RECORRIDO_RUTA_TURISTICA FOREIGN KEY (id_ruta) REFERENCES ruta_turistica,
    CONSTRAINT FK_RECORRIDO_VISITANTE FOREIGN KEY (tipo_documento, numero_documento) REFERENCES visitante ON DELETE CASCADE
);

CREATE TABLE visita (
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    fecha_hora       TIMESTAMP NOT NULL,
    nombre_estado    VARCHAR(60) NOT NULL,
    nombre_municipio VARCHAR(60) NOT NULL,
    nombre_parroquia VARCHAR(60) NOT NULL,
    nombre_hito      VARCHAR(100) NOT NULL,
    CONSTRAINT PK_VISITA PRIMARY KEY (tipo_documento, numero_documento, fecha_hora),
    CONSTRAINT FK_VISITA_VISITANTE FOREIGN KEY (tipo_documento, numero_documento) REFERENCES visitante ON DELETE CASCADE,
    CONSTRAINT FK_VISITA_HITO FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) REFERENCES hito
);

CREATE TABLE evaluacion (
    codigo_resena              SERIAL NOT NULL,
    calificacion               INTEGER NOT NULL,
    indice_seguridad_percibida INTEGER NOT NULL,
    fecha_emision              DATE NOT NULL DEFAULT CURRENT_DATE,
    opinion_textual            VARCHAR(1000) NOT NULL,
    marca_verificacion         BOOLEAN NOT NULL DEFAULT false,
    tipo_documento             VARCHAR(10) NOT NULL,
    numero_documento           VARCHAR(20) NOT NULL,
    id_evaluable               INTEGER NOT NULL,
    CONSTRAINT PK_EVALUACION PRIMARY KEY (codigo_resena),
    -- R12: una evaluacion por visitante y por ruta o hito
    CONSTRAINT AK_EVALUACION UNIQUE (tipo_documento, numero_documento, id_evaluable),
    CONSTRAINT FK_EVALUACION_ELEMENTO_EVALUABLE FOREIGN KEY (id_evaluable) REFERENCES elemento_evaluable,
    CONSTRAINT FK_EVALUACION_VISITANTE FOREIGN KEY (tipo_documento, numero_documento) REFERENCES visitante,
    CONSTRAINT DOM_EVALUACION__CALIFICACION CHECK (calificacion BETWEEN 1 AND 5),
    CONSTRAINT DOM_EVALUACION__INDICE_SEGURIDAD_PERCIBIDA CHECK (indice_seguridad_percibida BETWEEN 1 AND 5)
);

CREATE TABLE incidencia (
    numero_reporte            SERIAL NOT NULL,
    fecha_hora_deteccion      TIMESTAMP NOT NULL,
    fecha_estimada_resolucion DATE NOT NULL,
    narrativa                 VARCHAR(1000) NOT NULL,
    estado_operativo          VARCHAR(10) NOT NULL DEFAULT 'activo',
    estado_verificacion       VARCHAR(12) NOT NULL DEFAULT 'preliminar',
    nivel_severidad           VARCHAR(8) NOT NULL,
    fecha_prorroga            DATE NULL,
    justificacion_prorroga    VARCHAR(500) NULL,
    id_afectado               INTEGER NOT NULL,
    id_usuario_genera         INTEGER NOT NULL,
    rif_valida                VARCHAR(12) NULL,
    rif_cierra                VARCHAR(12) NULL,
    fecha_cierre              DATE NULL,
    CONSTRAINT PK_INCIDENCIA PRIMARY KEY (numero_reporte),
    CONSTRAINT FK_INCIDENCIA_ELEMENTO_AFECTADO FOREIGN KEY (id_afectado) REFERENCES elemento_afectado,
    CONSTRAINT FK_INCIDENCIA_USUARIO FOREIGN KEY (id_usuario_genera) REFERENCES usuario,
    CONSTRAINT FK_INCIDENCIA_INSTITUCION_RIF_VALIDA FOREIGN KEY (rif_valida) REFERENCES institucion,
    CONSTRAINT FK_INCIDENCIA_INSTITUCION_RIF_CIERRA FOREIGN KEY (rif_cierra) REFERENCES institucion,
    CONSTRAINT DOM_INCIDENCIA__ESTADO_OPERATIVO CHECK (estado_operativo IN ('activo', 'resuelto')),
    CONSTRAINT DOM_INCIDENCIA__ESTADO_VERIFICACION CHECK (estado_verificacion IN ('preliminar', 'confirmado')),
    CONSTRAINT DOM_INCIDENCIA__NIVEL_SEVERIDAD CHECK (nivel_severidad IN ('bajo', 'medio', 'crítico'))
);

-- Innovaciones

-- Innovacion 1: niveles y recompensas (Juan Arocha)
CREATE TABLE nivel (
    nombre_nivel         VARCHAR(30) NOT NULL,
    minimo_rutas         INTEGER NOT NULL,
    minimo_hitos         INTEGER NOT NULL,
    porcentaje_descuento NUMERIC(5,2) NOT NULL,
    CONSTRAINT PK_NIVEL PRIMARY KEY (nombre_nivel),
    CONSTRAINT DOM_NIVEL__MINIMO_RUTAS CHECK (minimo_rutas >= 0),
    CONSTRAINT DOM_NIVEL__MINIMO_HITOS CHECK (minimo_hitos >= 0),
    CONSTRAINT DOM_NIVEL__PORCENTAJE_DESCUENTO CHECK (porcentaje_descuento BETWEEN 0 AND 100)
);

CREATE TABLE alcanza (
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    nombre_nivel     VARCHAR(30) NOT NULL,
    fecha            DATE NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT PK_ALCANZA PRIMARY KEY (tipo_documento, numero_documento, nombre_nivel),
    CONSTRAINT FK_ALCANZA_NIVEL FOREIGN KEY (nombre_nivel) REFERENCES nivel,
    CONSTRAINT FK_ALCANZA_VISITANTE FOREIGN KEY (tipo_documento, numero_documento) REFERENCES visitante ON DELETE CASCADE
);

-- Innovacion 2: pasaporte de colecciones (Giovanni Libertella)
CREATE TABLE coleccion (
    nombre_coleccion VARCHAR(100) NOT NULL,
    descripcion      VARCHAR(500) NOT NULL,
    insignia         VARCHAR(100) NOT NULL,
    rif_institucion  VARCHAR(12) NOT NULL,
    CONSTRAINT PK_COLECCION PRIMARY KEY (nombre_coleccion),
    CONSTRAINT FK_COLECCION_INSTITUCION FOREIGN KEY (rif_institucion) REFERENCES institucion
);

CREATE TABLE contiene (
    nombre_coleccion VARCHAR(100) NOT NULL,
    nombre_estado    VARCHAR(60) NOT NULL,
    nombre_municipio VARCHAR(60) NOT NULL,
    nombre_parroquia VARCHAR(60) NOT NULL,
    nombre_hito      VARCHAR(100) NOT NULL,
    CONSTRAINT PK_CONTIENE PRIMARY KEY (nombre_coleccion, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito),
    CONSTRAINT FK_CONTIENE_COLECCION FOREIGN KEY (nombre_coleccion) REFERENCES coleccion ON DELETE CASCADE,
    CONSTRAINT FK_CONTIENE_HITO FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) REFERENCES hito
);

CREATE TABLE completa (
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    nombre_coleccion VARCHAR(100) NOT NULL,
    fecha            DATE NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT PK_COMPLETA PRIMARY KEY (tipo_documento, numero_documento, nombre_coleccion),
    CONSTRAINT FK_COMPLETA_COLECCION FOREIGN KEY (nombre_coleccion) REFERENCES coleccion ON DELETE CASCADE,
    CONSTRAINT FK_COMPLETA_VISITANTE FOREIGN KEY (tipo_documento, numero_documento) REFERENCES visitante ON DELETE CASCADE
);

-- Innovacion 3: alertas por ruta (Luis Godoy)
CREATE TABLE sigue (
    tipo_documento    VARCHAR(10) NOT NULL,
    numero_documento  VARCHAR(20) NOT NULL,
    id_ruta           INTEGER NOT NULL,
    fecha_suscripcion DATE NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT PK_SIGUE PRIMARY KEY (tipo_documento, numero_documento, id_ruta),
    CONSTRAINT FK_SIGUE_RUTA_TURISTICA FOREIGN KEY (id_ruta) REFERENCES ruta_turistica ON DELETE CASCADE,
    CONSTRAINT FK_SIGUE_VISITANTE FOREIGN KEY (tipo_documento, numero_documento) REFERENCES visitante ON DELETE CASCADE
);

CREATE TABLE notificacion (
    id_notificacion  SERIAL NOT NULL,
    fecha_hora       TIMESTAMP NOT NULL DEFAULT now(),
    mensaje          VARCHAR(300) NOT NULL,
    leida            BOOLEAN NOT NULL DEFAULT false,
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    numero_reporte   INTEGER NOT NULL,
    CONSTRAINT PK_NOTIFICACION PRIMARY KEY (id_notificacion),
    CONSTRAINT FK_NOTIFICACION_INCIDENCIA FOREIGN KEY (numero_reporte) REFERENCES incidencia ON DELETE CASCADE,
    CONSTRAINT FK_NOTIFICACION_VISITANTE FOREIGN KEY (tipo_documento, numero_documento) REFERENCES visitante ON DELETE CASCADE
);


-- Restricciones explicitas (R1-R20) y de la traduccion (T13) que caben en un CHECK.
-- Se agregan con ALTER TABLE despues de crear las tablas: en el CREATE TABLE quedan las claves
-- y los dominios, y aqui las reglas del negocio. Las que no caben en un CHECK van en 02_triggers.sql.

ALTER TABLE hito_horario ADD CONSTRAINT EXP_HITO_HORARIO_R_7 CHECK (hora_apertura < hora_cierre);

ALTER TABLE evento_temporal ADD CONSTRAINT EXP_EVENTO_TEMPORAL_R_15 CHECK (fecha_fin >= fecha_inicio);

ALTER TABLE parada ADD CONSTRAINT EXP_PARADA_R_7 CHECK (hora_apertura < hora_cierre);

ALTER TABLE secuencia ADD CONSTRAINT EXP_SECUENCIA_R_20 CHECK (secuencia_numerica <> 1 OR (tiempo_desde_anterior = 0 AND distancia = 0));

ALTER TABLE comercio ADD CONSTRAINT EXP_COMERCIO_R_7 CHECK (hora_apertura < hora_cierre);

ALTER TABLE experiencia ADD CONSTRAINT EXP_EXPERIENCIA_R_1 CHECK (fecha_vencimiento > fecha_activacion);

-- T13: la clave del hito va completa o no va
ALTER TABLE credencial ADD CONSTRAINT EXP_CREDENCIAL_T_13 CHECK (num_nulls(nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) IN (0, 4));

-- R13: o es de un hito o es de un servicio, nunca las dos ni ninguna
ALTER TABLE credencial ADD CONSTRAINT EXP_CREDENCIAL_R_13 CHECK ((nombre_hito IS NULL) <> (nombre_servicio IS NULL));

-- R14: canjeado = tiene fecha de canje = tiene validador, y se canjea el dia programado
ALTER TABLE credencial ADD CONSTRAINT EXP_CREDENCIAL_R_14 CHECK ((estado_pase = 'canjeado') = (fecha_hora_canje IS NOT NULL)
    AND (estado_pase = 'canjeado') = (id_validador IS NOT NULL));

ALTER TABLE credencial ADD CONSTRAINT EXP_CREDENCIAL_R_14_2 CHECK (fecha_hora_canje IS NULL OR fecha_hora_canje::date = fecha_hora_programada::date);

ALTER TABLE recorrido ADD CONSTRAINT EXP_RECORRIDO_R_19 CHECK (NOT completado OR fecha_fin IS NOT NULL);

ALTER TABLE recorrido ADD CONSTRAINT EXP_RECORRIDO_R_19_2 CHECK (fecha_fin IS NULL OR fecha_fin > fecha_inicio);

-- R8
ALTER TABLE incidencia ADD CONSTRAINT EXP_INCIDENCIA_R_8 CHECK (fecha_estimada_resolucion >= fecha_hora_deteccion::date);

ALTER TABLE incidencia ADD CONSTRAINT EXP_INCIDENCIA_R_8_2 CHECK (fecha_prorroga IS NULL
    OR (fecha_prorroga > fecha_estimada_resolucion AND justificacion_prorroga IS NOT NULL));

-- T13 y R11: resuelto = tiene cierre (institucion y fecha)
ALTER TABLE incidencia ADD CONSTRAINT EXP_INCIDENCIA_T_13 CHECK ((rif_cierra IS NULL) = (fecha_cierre IS NULL));

ALTER TABLE incidencia ADD CONSTRAINT EXP_INCIDENCIA_R_11 CHECK ((estado_operativo = 'resuelto') = (rif_cierra IS NOT NULL));

-- R19 (parte de incidencia)
ALTER TABLE incidencia ADD CONSTRAINT EXP_INCIDENCIA_R_19 CHECK (fecha_cierre IS NULL OR fecha_cierre >= fecha_hora_deteccion::date);


-- Que dice cada regla con expresion (la app muestra este texto cuando no se cumple, ver fn_explicar_error)
COMMENT ON CONSTRAINT EXP_HITO_HORARIO_R_7 ON hito_horario IS 'La hora de apertura debe ser anterior a la de cierre';
COMMENT ON CONSTRAINT EXP_EVENTO_TEMPORAL_R_15 ON evento_temporal IS 'La fecha de fin del evento no puede ser anterior a la de inicio';
COMMENT ON CONSTRAINT EXP_PARADA_R_7 ON parada IS 'La hora de apertura de la parada debe ser anterior a la de cierre';
COMMENT ON CONSTRAINT EXP_SECUENCIA_R_20 ON secuencia IS 'El primer punto de la ruta va con 0 minutos y 0 km';
COMMENT ON CONSTRAINT EXP_COMERCIO_R_7 ON comercio IS 'La hora de apertura del comercio debe ser anterior a la de cierre';
COMMENT ON CONSTRAINT EXP_EXPERIENCIA_R_1 ON experiencia IS 'La fecha de vencimiento de la experiencia debe ser posterior a la de activación';
COMMENT ON CONSTRAINT EXP_CREDENCIAL_T_13 ON credencial IS 'El hito de la credencial va completo (estado, municipio, parroquia y nombre) o no va';
COMMENT ON CONSTRAINT EXP_CREDENCIAL_R_13 ON credencial IS 'La credencial es para un hito o para un servicio, no para los dos ni para ninguno';
COMMENT ON CONSTRAINT EXP_CREDENCIAL_R_14 ON credencial IS 'Una credencial canjeada debe tener fecha de canje y validador, y una no canjeada no';
COMMENT ON CONSTRAINT EXP_CREDENCIAL_R_14_2 ON credencial IS 'La credencial solo se puede canjear el día programado';
COMMENT ON CONSTRAINT EXP_RECORRIDO_R_19 ON recorrido IS 'Un recorrido completado debe tener fecha de fin';
COMMENT ON CONSTRAINT EXP_RECORRIDO_R_19_2 ON recorrido IS 'La fecha de fin del recorrido debe ser posterior a la de inicio';
COMMENT ON CONSTRAINT EXP_INCIDENCIA_R_8 ON incidencia IS 'La fecha estimada de resolución no puede ser anterior a la detección';
COMMENT ON CONSTRAINT EXP_INCIDENCIA_R_8_2 ON incidencia IS 'La prórroga debe ser posterior a la fecha estimada de resolución y llevar justificación';
COMMENT ON CONSTRAINT EXP_INCIDENCIA_T_13 ON incidencia IS 'Una incidencia cerrada debe tener fecha de cierre y la institución que la cerró';
COMMENT ON CONSTRAINT EXP_INCIDENCIA_R_11 ON incidencia IS 'Solo una incidencia resuelta tiene institución que la cerró';
COMMENT ON CONSTRAINT EXP_INCIDENCIA_R_19 ON incidencia IS 'La fecha de cierre no puede ser anterior a la detección';

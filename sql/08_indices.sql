-- RutasVenezuela - indices secundarios
-- PostgreSQL ya crea un indice por cada PRIMARY KEY y UNIQUE, pero no por las claves foraneas.
-- Estos aceleran las busquedas y uniones que mas usan las consultas, los reportes y los triggers.

-- en que rutas esta un hito o una parada (CON-01, CON-06, FVA-03)
CREATE INDEX idx_secuencia_punto ON secuencia (id_punto);

-- visitas por hito y por fecha (REP-01, FVA-02, marca de verificacion)
CREATE INDEX idx_visita_hito ON visita (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, fecha_hora);

-- incidencias de un hito o via, y por fecha de deteccion (REP-02, CON-06)
CREATE INDEX idx_incidencia_afectado ON incidencia (id_afectado);
CREATE INDEX idx_incidencia_deteccion ON incidencia (fecha_hora_deteccion);

-- evaluaciones de una ruta o hito (CON-04, REP-06, promedios de los listados)
CREATE INDEX idx_evaluacion_evaluable ON evaluacion (id_evaluable);

-- credenciales de un visitante y de un servicio (historial, REP-03)
CREATE INDEX idx_credencial_visitante ON credencial (tipo_documento, numero_documento);
CREATE INDEX idx_credencial_servicio ON credencial (nombre_servicio);

-- credenciales canjeadas por un validador (REP-04)
CREATE INDEX idx_credencial_validador ON credencial (id_validador);

-- recorridos por ruta (REP-04, REP-06)
CREATE INDEX idx_recorrido_ruta ON recorrido (id_ruta);

-- que se afecta cuando se cierra una via (R6, FVA-03)
CREATE INDEX idx_hito_via ON hito (id_via);
CREATE INDEX idx_parada_via_via ON parada_via (id_via);

-- experiencias de una ruta (CON-07)
CREATE INDEX idx_experiencia_ruta ON experiencia (id_ruta);

-- RutasVenezuela - borra las tablas, las cuentas y los roles
-- Correr conectado a la base rutasvenezuela.
--   pgAdmin: Query Tool sobre la base rutasvenezuela, abrir este archivo y ejecutar (F5)
--   psql:    psql -U postgres -d rutasvenezuela -f sql/98_borrar_tablas.sql
-- Despues se corre 99_borrar_todo.sql para borrar la base.

-- quita los permisos que tienen los roles sobre los objetos de la base
DROP OWNED BY app_publico, app_visitante, app_guia, app_comercio, app_institucion, app_administrador, app_tareas,
              rol_publico, rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador;

-- tablas, en orden inverso al de creacion (CASCADE borra tambien las vistas y triggers que dependen de ellas)
DROP TABLE IF EXISTS notificacion CASCADE;
DROP TABLE IF EXISTS sigue CASCADE;
DROP TABLE IF EXISTS completa CASCADE;
DROP TABLE IF EXISTS contiene CASCADE;
DROP TABLE IF EXISTS coleccion CASCADE;
DROP TABLE IF EXISTS alcanza CASCADE;
DROP TABLE IF EXISTS nivel CASCADE;
DROP TABLE IF EXISTS incidencia CASCADE;
DROP TABLE IF EXISTS evaluacion CASCADE;
DROP TABLE IF EXISTS visita CASCADE;
DROP TABLE IF EXISTS recorrido CASCADE;
DROP TABLE IF EXISTS credencial CASCADE;
DROP TABLE IF EXISTS experiencia_servicio CASCADE;
DROP TABLE IF EXISTS experiencia_hito CASCADE;
DROP TABLE IF EXISTS experiencia CASCADE;
DROP TABLE IF EXISTS servicio CASCADE;
DROP TABLE IF EXISTS administrador CASCADE;
DROP TABLE IF EXISTS institucion CASCADE;
DROP TABLE IF EXISTS comercio CASCADE;
DROP TABLE IF EXISTS adscripcion CASCADE;
DROP TABLE IF EXISTS guia_especialidad CASCADE;
DROP TABLE IF EXISTS guia_idioma CASCADE;
DROP TABLE IF EXISTS guia CASCADE;
DROP TABLE IF EXISTS ruta_dinamica_preferencia CASCADE;
DROP TABLE IF EXISTS ruta_dinamica CASCADE;
DROP TABLE IF EXISTS visitante_accesibilidad CASCADE;
DROP TABLE IF EXISTS visitante CASCADE;
DROP TABLE IF EXISTS ruta_categoria CASCADE;
DROP TABLE IF EXISTS secuencia CASCADE;
DROP TABLE IF EXISTS ruta_fija CASCADE;
DROP TABLE IF EXISTS ruta_turistica CASCADE;
DROP TABLE IF EXISTS parada_via CASCADE;
DROP TABLE IF EXISTS parada_hito CASCADE;
DROP TABLE IF EXISTS parada CASCADE;
DROP TABLE IF EXISTS punto_anclaje CASCADE;
DROP TABLE IF EXISTS evento_temporal CASCADE;
DROP TABLE IF EXISTS hito_categoria CASCADE;
DROP TABLE IF EXISTS hito_horario CASCADE;
DROP TABLE IF EXISTS hito CASCADE;
DROP TABLE IF EXISTS via_modo CASCADE;
DROP TABLE IF EXISTS via CASCADE;
DROP TABLE IF EXISTS categoria CASCADE;
DROP TABLE IF EXISTS parroquia CASCADE;
DROP TABLE IF EXISTS municipio CASCADE;
DROP TABLE IF EXISTS estado CASCADE;
DROP TABLE IF EXISTS usuario CASCADE;
DROP TABLE IF EXISTS validador CASCADE;
DROP TABLE IF EXISTS elemento_afectado CASCADE;
DROP TABLE IF EXISTS elemento_evaluable CASCADE;
DROP TABLE IF EXISTS punto_itinerario CASCADE;

-- las cuentas y los roles son de todo el servidor (DROP OWNED de arriba ya les quito sus permisos)
DROP USER IF EXISTS app_publico, app_visitante, app_guia, app_comercio, app_institucion, app_administrador, app_tareas;
DROP ROLE IF EXISTS rol_visitante, rol_guia, rol_comercio, rol_institucion, rol_administrador, rol_publico;

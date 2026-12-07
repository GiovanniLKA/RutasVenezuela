-- RutasVenezuela - borra la base de datos completa (con ella se van las funciones, procedimientos y vistas)
-- Correr conectado a la base postgres, despues de 98_borrar_tablas.sql.
--   pgAdmin: Query Tool sobre la base postgres, abrir este archivo y ejecutar (F5)
--   psql:    psql -U postgres -f sql/99_borrar_todo.sql
-- WITH (FORCE) cierra las conexiones que tenga abiertas (la app o pgAdmin), si no, PostgreSQL no deja borrarla.

DROP DATABASE IF EXISTS rutasvenezuela WITH (FORCE);

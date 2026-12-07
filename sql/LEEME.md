# Scripts SQL

Se ejecutan en este orden sobre una base vacía (PostgreSQL 16). Ninguno usa comandos propios de `psql`, así que también se pueden correr desde el *Query Tool* de pgAdmin:

| Script | Contenido | Estado |
|---|---|---|
| `00_crear_bd.sql` | Crea la base `rutasvenezuela` | listo |
| `01_tablas.sql` | Las 50 tablas con sus claves, restricciones de dominio y restricciones explícitas | listo |
| `02_triggers.sql` | Restricciones que no caben en un CHECK | listo |
| `03_innovaciones.sql` | Niveles, colecciones y alertas por ruta | listo |
| `04_procedimientos.sql` | Procedimientos de altas, cambios y bajas (y funciones de apoyo) | listo |
| `05_vistas.sql` | Vistas de los listados, la función de paginado, búsqueda y orden, las vistas con los datos actuales para los formularios de modificar y los mensajes de error claros | listo |
| `06_consultas.sql` | Consultas CON-01 a CON-07 | listo |
| `07_reportes.sql` | Reportes REP-01 a REP-06 | listo |
| `08_indices.sql` | Índices | listo |
| `09_seguridad.sql` | Roles, usuarios y privilegios | listo |
| `10_datos.sql` | Datos de prueba en todas las tablas | listo |
| `11_pruebas.sql` | Prueba cada restricción, trigger, procedimiento, consulta, reporte y permiso (muestra OK o FALLO y no cambia los datos) | listo |
| `98_borrar_tablas.sql` | Borra las tablas, las cuentas y los roles (conectado a `rutasvenezuela`) | listo |
| `99_borrar_todo.sql` | Borra la base completa (conectado a `postgres`) | listo |

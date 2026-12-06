@echo off
rem Crea la base rutasvenezuela completa (PostgreSQL 16 con psql en el PATH)
chcp 65001 > nul
set PGCLIENTENCODING=UTF8
rem puerto de PostgreSQL: 5432 salvo que se indique otro antes (por ejemplo: set PGPORT=5433)
if not defined PGPORT set PGPORT=5432
echo Usando PostgreSQL en el puerto %PGPORT%
set /p PGPASSWORD=Contrasena del usuario postgres: 
cd /d "%~dp0"

psql -U postgres -v ON_ERROR_STOP=1 -f sql\00_crear_bd.sql || goto error
for %%f in (01_tablas 02_triggers 03_innovaciones 04_procedimientos 05_vistas 06_consultas 07_reportes 08_indices 09_seguridad 10_datos) do (
    echo Ejecutando %%f.sql ...
    psql -U postgres -d rutasvenezuela -v ON_ERROR_STOP=1 -q -f sql\%%f.sql || goto error
)
echo.
echo Base de datos creada. Ahora se puede correr la app (ver README.md).
pause
exit /b 0

:error
echo.
echo Hubo un error. Revisa el mensaje de arriba.
pause
exit /b 1

@echo off
rem Corre las tareas diarias de RutasVenezuela (vence credenciales y revisa incidencias vencidas, R11).
rem La programa programar_tarea.bat; el resultado queda en tareas\registro.txt
chcp 65001 > nul
set PGCLIENTENCODING=UTF8
set PGPASSWORD=tareas123
rem puerto de PostgreSQL (cambiarlo aqui si no es 5432)
if not defined PGPORT set PGPORT=5432
cd /d "%~dp0"
echo ===== %date% %time% ===== >> registro.txt
psql -U app_tareas -d rutasvenezuela -c "CALL sp_tareas_diarias()" >> registro.txt 2>&1

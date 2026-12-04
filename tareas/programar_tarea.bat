@echo off
rem Registra en el Programador de tareas de Windows la tarea diaria de RutasVenezuela (todos los dias a las 12:05 am).
rem Para quitarla: schtasks /delete /tn "RutasVenezuela tareas diarias" /f
cd /d "%~dp0"
schtasks /create /tn "RutasVenezuela tareas diarias" /tr "\"%~dp0tarea_diaria.bat\"" /sc daily /st 00:05 /f
echo.
echo Para probarla ya mismo: schtasks /run /tn "RutasVenezuela tareas diarias"
pause

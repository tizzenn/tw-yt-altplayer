@echo off
REM ============================================================
REM  TW-YT-AltPlayer - lanzador de un solo doble-clic
REM  Ejecuta el .ps1 sin que tengas que tocar permisos de PowerShell.
REM  Este .bat, el .ps1, el .html y el .ico deben estar JUNTOS dentro
REM  de la carpeta TW-YT-AltPlayer (puede estar en el Escritorio o donde
REM  quieras; el script detecta su propia ubicacion).
REM  La primera vez, el .ps1 crea un acceso directo .lnk con icono en el
REM  Escritorio para lanzarlo comodamente.
REM ============================================================
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0TW-YT-AltPlayer.ps1"

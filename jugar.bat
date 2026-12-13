@echo off
setlocal
rem Lanza PUERTO ROJO con Godot 4.4+.
rem Uso: doble clic, o define GODOT_BIN antes de ejecutar.

set "DIR=%~dp0"

if defined GODOT_BIN goto run

where godot4 >nul 2>nul
if %errorlevel%==0 (
	set "GODOT_BIN=godot4"
	goto run
)

where godot >nul 2>nul
if %errorlevel%==0 (
	set "GODOT_BIN=godot"
	goto run
)

if exist "%DIR%Godot_v4.4.1-stable_win64.exe" (
	set "GODOT_BIN=%DIR%Godot_v4.4.1-stable_win64.exe"
	goto run
)

echo No se encontro Godot 4.4 o superior.
echo Descargalo en: https://godotengine.org/download
echo O copia Godot_v4.4.1-stable_win64.exe junto a este archivo.
pause
exit /b 1

:run
start "" "%GODOT_BIN%" --path "%DIR%" %*

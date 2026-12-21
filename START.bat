@echo off
setlocal
cd /d "%~dp0" || exit /b 1
set "STILL_HERE_GODOT=C:\workspace\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if exist "%STILL_HERE_GODOT%" (
    "%STILL_HERE_GODOT%" --headless --editor --path "%~dp0." --quit
    "%STILL_HERE_GODOT%" --path "%~dp0."
    exit /b
)
where godot >nul 2>nul
if errorlevel 1 (
    echo Open project.godot in Godot 4.7.2 and run the main scene.
    pause
    exit /b 1
)
godot --headless --editor --path "%~dp0." --quit
godot --path "%~dp0."

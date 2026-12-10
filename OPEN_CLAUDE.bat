@echo off
setlocal
cd /d "%~dp0" || exit /b 1
set "STILL_HERE_PROJECT=%CD%"
if exist "%USERPROFILE%\.local\bin\claude.exe" (
    "%USERPROFILE%\.local\bin\claude.exe" --add-dir "%STILL_HERE_PROJECT%" %*
    exit /b
)
where claude >nul 2>nul
if errorlevel 1 (
    echo Claude Code was not found. Open this folder in Claude Code:
    echo %STILL_HERE_PROJECT%
    pause
    exit /b 1
)
call claude --add-dir "%STILL_HERE_PROJECT%" %*

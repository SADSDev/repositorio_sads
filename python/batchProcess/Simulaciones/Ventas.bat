@echo off
setlocal

cd /d "%~dp0"

REM ============================================================
REM CONFIGURACION
REM ============================================================

set "VERSION_MINIMA=3.12.9"
set "VENV_ENCONTRADO=0"

REM ============================================================
REM CREAR CARPETA DE LOGS
REM ============================================================

if not exist "%~dp0logs" mkdir "%~dp0logs"

REM ============================================================
REM GENERAR NOMBRE DEL LOG: dd-mm-aaaa_errores.log
REM ============================================================

for /f %%A in ('powershell -NoProfile -Command "Get-Date -Format dd-MM-yyyy"') do set "FECHA=%%A"

set "LOG=%~dp0logs\%FECHA%_errores.log"

REM ============================================================
REM BUSCAR Y ACTIVAR ENTORNO VIRTUAL
REM ============================================================

for /d %%D in (*venv*) do (
    if exist "%%D\Scripts\activate.bat" (
        call "%%D\Scripts\activate.bat" 2>> "%LOG%"

        if errorlevel 1 (
            set "MENSAJE=No se pudo activar el entorno virtual: %%D"
            goto :error
        )

        set "VENV_ENCONTRADO=1"
        goto :venv_activado
    )
)

:venv_activado

if "%VENV_ENCONTRADO%"=="0" (
    set "MENSAJE=No se encontro ningun entorno virtual."
    goto :error
)

REM ============================================================
REM VALIDAR VERSION DE PYTHON
REM ============================================================

python -c "import sys; exit(0 if sys.version_info >= (3, 12, 9) else 1)" 2>> "%LOG%"

if errorlevel 1 (
    for /f "delims=" %%V in ('python --version 2^>^&1') do set "VERSION_ACTUAL=%%V"

    set "MENSAJE=Version de Python incompatible. Minima requerida: %VERSION_MINIMA%. Detectada: %VERSION_ACTUAL%"
    goto :error
)

echo [OK] Version de Python compatible.

REM ============================================================
REM EJECUTAR SCRIPT PYTHON
REM ============================================================

python Ventas.py 2>> "%LOG%"

if errorlevel 1 (
    set "MENSAJE=Error durante la ejecucion de Ventas.py."
    goto :error
)

echo [OK] Ejecucion finalizada correctamente.
exit /b 0

REM ============================================================
REM REGISTRO DE ERRORES
REM ============================================================

:error

set "CODIGO_ERROR=%ERRORLEVEL%"

(
    echo.
    echo ============================================================
    echo ERROR DETECTADO
    echo Fecha: %DATE%
    echo Hora: %TIME%
    echo Directorio: %CD%
    echo Error: %MENSAJE%
    echo Codigo de error: %CODIGO_ERROR%
    echo ============================================================
) >> "%LOG%"

echo.
echo [ERROR] %MENSAJE%
echo Revisa: %LOG%
echo.

pause
exit /b %CODIGO_ERROR%


@echo off
setlocal

cd /d "%~dp0"

REM ============================================================
REM GENERAR NOMBRE DEL LOG: dd-mm-aaaa_errores.log
REM ============================================================

for /f %%A in ('powershell -NoProfile -Command "Get-Date -Format dd-MM-yyyy"') do set "FECHA=%%A"

set "LOG=%~dp0%FECHA%_errores.log"

REM ============================================================
REM BUSCAR Y ACTIVAR ENTORNO VIRTUAL
REM ============================================================

set "VENV_ENCONTRADO=0"

for /d %%D in (*venv*) do (
    if exist "%%D\Scripts\activate.bat" (
        call "%%D\Scripts\activate.bat" 2>> "%LOG%"

        if errorlevel 1 (
            echo [ERROR] No se pudo activar el entorno virtual.
            goto :error
        )

        set "VENV_ENCONTRADO=1"
        goto :venv_activado
    )
)

:venv_activado

if "%VENV_ENCONTRADO%"=="0" (
    echo [ERROR] No se encontro ningun entorno virtual.
    goto :error
)

REM ============================================================
REM EJECUTAR SCRIPT PYTHON
REM ============================================================

python Ventas.py 2>> "%LOG%"

if errorlevel 1 (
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
    echo Codigo de error: %CODIGO_ERROR%
    echo ============================================================
) >> "%LOG%"

echo.
echo [ERROR] Algo exploto.
echo Revisa: %LOG%
echo.

pause
exit /b %CODIGO_ERROR%

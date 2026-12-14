@echo off
setlocal

cd /d "%~dp0"

set "VERSION_MINIMA=3.12.9"
set "VERSION_BASE="
set "VERSION_DETECTADA="
set "PYTHON_EXE="
set "VENV_ENCONTRADO=0"
set "VENV_PATH="
set "MENSAJE="
set "CODIGO_ERROR="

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
REM BUSCAR UNA INSTALACION DE PYTHON QUE CUMPLA VERSION_MINIMA
REM ============================================================

for /f "tokens=1,2 delims=." %%A in ("%VERSION_MINIMA%") do set "VERSION_BASE=%%A.%%B"

REM Primero se intenta usar la version que comparte major.minor con VERSION_MINIMA.
py -%VERSION_BASE% -c "import sys; raise SystemExit(0 if sys.version_info[:3] >= tuple(map(int, '%VERSION_MINIMA%'.split('.'))) else 1)" 2>> "%LOG%"

if not errorlevel 1 (
    for /f "delims=" %%P in ('py -%VERSION_BASE% -c "import sys; print(sys.executable)" 2^>^&1') do set "PYTHON_EXE=%%P"
)

REM Si esa version no esta instalada o no alcanza el minimo, se buscan otras.
if not defined PYTHON_EXE (
    for /f "tokens=1,2,*" %%A in ('py -0p 2^>^>"%LOG%"') do (
        if "%%B"=="*" (
            call :validar_python "%%C"
        ) else (
            call :validar_python "%%B"
        )

        if defined PYTHON_EXE goto :python_seleccionado
    )
)

REM Como respaldo, revisar los python.exe disponibles en PATH.
if not defined PYTHON_EXE (
    for /f "delims=" %%P in ('where python 2^>nul') do (
        call :validar_python "%%P"
        if defined PYTHON_EXE goto :python_seleccionado
    )
)

:python_seleccionado

if not defined PYTHON_EXE (
    set "MENSAJE=No se encontro una version de Python igual o mayor a %VERSION_MINIMA% instalada en el equipo."
    set "CODIGO_ERROR=1"
    goto :error_con_codigo
)

for /f "delims=" %%V in ('"%PYTHON_EXE%" --version 2^>^&1') do set "VERSION_DETECTADA=%%V"

echo [INFO] Python compatible seleccionado: %VERSION_DETECTADA%
>> "%LOG%" echo Python compatible seleccionado: %VERSION_DETECTADA%

REM ============================================================
REM BUSCAR O CREAR Y ACTIVAR ENTORNO VIRTUAL
REM ============================================================

for /d %%D in (*venv*) do (
    if exist "%%D\Scripts\activate.bat" (
        set "VENV_ENCONTRADO=1"
        set "VENV_PATH=%%D"
        goto :venv_activado
    )
)

:venv_activado

if "%VENV_ENCONTRADO%"=="0" set "VENV_PATH=.venv_simulaciones"

if "%VENV_ENCONTRADO%"=="0" (
    echo [INFO] No se encontro un entorno virtual. Creando .venv_simulaciones...
    "%PYTHON_EXE%" -m venv "%VENV_PATH%" 2>> "%LOG%"

    if errorlevel 1 (
        set "MENSAJE=No se pudo crear el entorno virtual usando %VERSION_DETECTADA%."
        set "CODIGO_ERROR=1"
        goto :error_con_codigo
    )
)

if not exist "%VENV_PATH%\Scripts\activate.bat" (
    set "MENSAJE=No se encontro el activador del entorno virtual %VENV_PATH%."
    set "CODIGO_ERROR=1"
    goto :error_con_codigo
)

REM Si el entorno existente usa una version inferior, actualizarlo con el Python compatible.
"%VENV_PATH%\Scripts\python.exe" -c "import sys; raise SystemExit(0 if sys.version_info[:3] >= tuple(map(int, '%VERSION_MINIMA%'.split('.'))) else 1)" 2>> "%LOG%"

if errorlevel 1 (
    echo [INFO] Actualizando el entorno virtual para usar %VERSION_DETECTADA%...
    "%PYTHON_EXE%" -m venv --upgrade "%VENV_PATH%" 2>> "%LOG%"

    if errorlevel 1 (
        set "MENSAJE=No se pudo actualizar el entorno virtual para usar %VERSION_DETECTADA%."
        set "CODIGO_ERROR=1"
        goto :error_con_codigo
    )
)

"%VENV_PATH%\Scripts\python.exe" -c "import sys; raise SystemExit(0 if sys.version_info[:3] >= tuple(map(int, '%VERSION_MINIMA%'.split('.'))) else 1)" 2>> "%LOG%"

if errorlevel 1 (
    set "MENSAJE=El entorno virtual no cumple la version minima de Python %VERSION_MINIMA%."
    set "CODIGO_ERROR=1"
    goto :error_con_codigo
)

call "%VENV_PATH%\Scripts\activate.bat" 2>> "%LOG%"

if errorlevel 1 (
    set "MENSAJE=No se pudo activar el entorno virtual %VENV_PATH%."
    set "CODIGO_ERROR=1"
    goto :error_con_codigo
)

REM ============================================================
REM EJECUTAR SCRIPT DE CONFIGURACION
REM ============================================================

pushd "%~dp0Set_Up"

if errorlevel 1 (
    echo [ERROR] No se encontro la carpeta Set_Up.
    set "MENSAJE=No se encontro la carpeta Set_Up."
    set "CODIGO_ERROR=1"
    goto :error_con_codigo
)

python set_up.py 2>> "%LOG%"
set "CODIGO_ERROR=%ERRORLEVEL%"

popd

if not "%CODIGO_ERROR%"=="0" (
    set "MENSAJE=Fallo Set_Up/set_up.py con codigo %CODIGO_ERROR%."
    goto :error_con_codigo
)

powershell -NoProfile -STA -Command "Add-Type -AssemblyName System.Windows.Forms; [System.Windows.Forms.MessageBox]::Show('La configuracion del entorno de simulaciones finalizo correctamente.', 'Configuracion exitosa', [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null"
exit /b 0


REM ============================================================
REM REGISTRO DE ERRORES
REM ============================================================

:error

set "CODIGO_ERROR=%ERRORLEVEL%"
if not defined MENSAJE set "MENSAJE=Ocurrio un error inesperado durante la configuracion."

:error_con_codigo

(
    echo.
    echo ============================================================
    echo ERROR DETECTADO
    echo Fecha: %DATE%
    echo Hora: %TIME%
    echo Directorio: %CD%
    echo Codigo de error: %CODIGO_ERROR%
    echo Detalle: %MENSAJE%
    echo ============================================================
) >> "%LOG%"

echo.
echo [ERROR] Fallo la configuracion del entorno.
echo Detalle: %MENSAJE%
echo Revisa: %LOG%
echo.

set "BAT_LOG_PATH=%LOG%"
set "BAT_ERROR_CODE=%CODIGO_ERROR%"
set "BAT_ERROR_MESSAGE=%MENSAJE%"

powershell -NoProfile -STA -Command "Add-Type -AssemblyName System.Windows.Forms; $mensaje = $env:BAT_ERROR_MESSAGE + [Environment]::NewLine + 'Codigo: ' + $env:BAT_ERROR_CODE + [Environment]::NewLine + 'Consulta el archivo de log para mas informacion:' + [Environment]::NewLine + $env:BAT_LOG_PATH; [System.Windows.Forms.MessageBox]::Show($mensaje, 'Error de configuracion', [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null"

exit /b %CODIGO_ERROR%


REM ============================================================
REM VALIDAR QUE UN EJECUTABLE CUMPLA VERSION_MINIMA
REM ============================================================

:validar_python
set "CANDIDATO=%~1"

if not exist "%CANDIDATO%" exit /b 0

"%CANDIDATO%" -c "import sys; raise SystemExit(0 if sys.version_info[:3] >= tuple(map(int, '%VERSION_MINIMA%'.split('.'))) else 1)" >nul 2>> "%LOG%"

if errorlevel 1 exit /b 0

set "PYTHON_EXE=%CANDIDATO%"
exit /b 0

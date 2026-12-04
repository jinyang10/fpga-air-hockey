@echo off
rem make_adc_ip.bat -- generates the ADC block (adc_qsys) for the joystick build.
rem Double-click this file once. It takes about 1 minute.
cd /d "%~dp0"

set "QBIN="
if defined QUARTUS_ROOTDIR set "QBIN=%QUARTUS_ROOTDIR%\sopc_builder\bin"
if not exist "%QBIN%\qsys-script.exe" (
  for /d %%D in (C:\intelFPGA_lite\* C:\intelFPGA\* C:\altera_lite\* C:\altera\*) do (
    if exist "%%D\quartus\sopc_builder\bin\qsys-script.exe" set "QBIN=%%D\quartus\sopc_builder\bin"
  )
)
if not exist "%QBIN%\qsys-script.exe" (
  echo Could not find Quartus. Edit QBIN in this file to point to
  echo   ...\quartus\sopc_builder\bin   inside your Quartus install folder.
  pause
  exit /b 1
)
echo Using %QBIN%

echo.
echo [1/2] Creating adc_qsys.qsys ...
"%QBIN%\qsys-script.exe" --script=make_adc_qsys.tcl
if errorlevel 1 goto fail

echo.
echo [2/2] Generating Verilog into adc_qsys\ ...
"%QBIN%\qsys-generate.exe" adc_qsys.qsys --synthesis=VERILOG --output-directory=adc_qsys
if errorlevel 1 goto fail

if not exist "adc_qsys\synthesis\adc_qsys.qip" goto fail
echo.
echo ==========================================================
echo  DONE. In Quartus pick revision "air_hockey" and compile.
echo ==========================================================
pause
exit /b 0

:fail
echo.
echo ==========================================================
echo  FAILED. Copy the red/ERROR lines above and send them.
echo ==========================================================
pause
exit /b 1

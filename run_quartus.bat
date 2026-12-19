@echo off
rem run_quartus.bat [cpu | cpu_dynamic]
setlocal
set "REV=%~1"
if "%REV%"=="" set "REV=cpu"
cd /d "%~dp0quartus"
set "QSH="
for %%p in (C:\intelFPGA_lite\16.1\quartus\bin64\quartus_sh.exe C:\intelFPGA_lite\20.1\quartus\bin64\quartus_sh.exe) do if exist "%%p" if not defined QSH set "QSH=%%p"
if not defined QSH set "QSH=quartus_sh"
if not exist ..\build mkdir ..\build
"%QSH%" --flow compile cpu -c %REV% > ..\build\quartus_%REV%.log 2>&1
echo %errorlevel% > ..\build\quartus_%REV%.done

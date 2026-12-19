@echo off
rem run_sim.bat : full regression (static and dynamic) against the reference model
setlocal
cd /d "%~dp0"
set "VSIM="
for %%p in (C:\intelFPGA_lite\16.1\modelsim_ase\win32aloem\vsim.exe C:\intelFPGA_lite\20.1\modelsim_ase\win32aloem\vsim.exe) do if exist "%%p" if not defined VSIM set "VSIM=%%p"
if not defined VSIM set "VSIM=vsim"
python tools\regress.py prepare
cd sim
"%VSIM%" -c -do regress.do > ..\build\vsim.log 2>&1
cd ..
python tools\regress.py check
echo done > build\vsim.done

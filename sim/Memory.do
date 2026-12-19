# Memory.asm: IN.PORT values in the order the IN instructions run;
# INTR_AT lists cycles (after reset) where INTR.IN is pulsed.
set PROGRAM   Memory
set IN_VALUES {10FE19 21FFFF E5F320 600}
set INTR_AT   {}
set DYNAMIC false
do sim.do

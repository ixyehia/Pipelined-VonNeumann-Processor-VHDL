# Branch.asm: IN.PORT values in the order the IN instructions run;
# INTR_AT lists cycles (after reset) where INTR.IN is pulsed.
set PROGRAM   Branch
set IN_VALUES {30 50 100 300 FFFF FFFF 400}
set INTR_AT   {}
set DYNAMIC false
do sim.do

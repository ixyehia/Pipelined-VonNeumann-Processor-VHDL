# OneOperand.asm: IN.PORT values in the order the IN instructions run;
# INTR_AT lists cycles (after reset) where INTR.IN is pulsed.
set PROGRAM   OneOperand
set IN_VALUES {E 10}
set INTR_AT   {}
set DYNAMIC false
do sim.do

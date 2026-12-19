# TwoOperand.asm: IN.PORT values in the order the IN instructions run;
# INTR_AT lists cycles (after reset) where INTR.IN is pulsed.
set PROGRAM   TwoOperand
set IN_VALUES {6 20}
set INTR_AT   {}
set DYNAMIC false
do sim.do

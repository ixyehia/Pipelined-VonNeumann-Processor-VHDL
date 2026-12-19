# BranchPrediction.asm: IN.PORT values in the order the IN instructions run;
# INTR_AT lists cycles (after reset) where INTR.IN is pulsed.
set PROGRAM   BranchPrediction
set IN_VALUES {}
set INTR_AT   {}
set DYNAMIC true
do sim.do

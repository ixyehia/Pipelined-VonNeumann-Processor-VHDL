# Extra4_Cases9.asm: OUT.PORT must show 10 20 30 40 50 60 70 80 81 82 90.
# INTR_AFTER_OUT {70 20 51 83}: INTR.IN is high for one clock 20, 51 and 83
# clocks (decimal) after OUT.PORT first shows 70.
set PROGRAM        Extra4_Cases9
set IN_VALUES      {0}
set INTR_AT        {}
set INTR_AFTER_OUT {70 20 51 83}
set DYNAMIC        false
do sim.do

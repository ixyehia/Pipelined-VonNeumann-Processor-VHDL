# Extra1_Branch.asm: IN.PORT values in the order the IN instructions run; OUT.PORT AAAA then 90.
set PROGRAM   Extra1_Branch
set IN_VALUES {20 70 150 2A0 AAAA BBBB 600}
set INTR_AT   {}
set DYNAMIC   false
do sim.do

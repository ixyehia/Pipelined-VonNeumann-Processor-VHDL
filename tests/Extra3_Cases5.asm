# all numbers in hex format
# 5 separate cases, each one loads its own values and prints one number
# correct OUT.PORT sequence: 10 20 30 40 50
# any other number means that this case failed, continue with the next one

.ORG 0  #reset address
200

#data
.ORG 700
2F
40
703
50

.ORG 200
#case 1: SWAP then use the first register
LDM R1,10
LDM R2,0
SWAP R2,R1
MOV R3,R2
OUT R3          #10

#case 2: SWAP then use the second register
LDM R1,0
LDM R2,20
SWAP R2,R1
MOV R3,R1
OUT R3          #20

#case 3: load then use after one instruction
LDM R2,700
LDD R3,0(R2)    #R3=2F
NOP
INC R3
OUT R3          #30

#the NOPs in cases 4 and 5 keep them separate from case 3

#case 4: ALU result used as an address (Execute-2)
LDM R2,700
INC R2          #R2=701
LDD R3,0(R2)
NOP
NOP
NOP
OUT R3          #40

#case 5: loaded value used as an address (Execute-2)
LDM R2,702
LDD R4,0(R2)    #R4=703
LDD R3,0(R4)
NOP
NOP
NOP
OUT R3          #50

HLT

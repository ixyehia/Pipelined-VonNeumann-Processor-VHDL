# SWAP with producers, loads and another SWAP right before it
.ORG 0
10
.ORG 10
        LDM  R1, 1
        LDM  R2, 2
        SWAP R1, R2          # R1=2 R2=1
        ADD  R3, R1, R2      # 3
        SUB  R4, R1, R2      # 1
        SWAP R1, R1
        INC  R1              # 3
        SWAP R1, R4          # R1=1 R4=3
        LDM  R5, 100
        STD  R1, 0(R5)
        LDD  R6, 0(R5)       # 1
        SWAP R6, R3          # R6=3 R3=1
        SWAP R3, R6          # R3=3 R6=1
        MOV  R7, R3
        SWAP R7, R2          # R7=1 R2=3
        OUT  R2
        HLT

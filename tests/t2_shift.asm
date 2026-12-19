# SHL / SHR: carry, zero amount, back-to-back use
.ORG 0
10
.ORG 10
        LDM  R1, 80000001
        SHL  R1, 1           # 2  C=1
        MOV  R0, R1
        LDM  R2, F0
        SHR  R2, 4           # F
        LDM  R3, 1
        SHL  R3, 1F          # 80000000  N=1 C=0
        SHL  R3, 1           # 0  Z=1 C=1
        LDM  R4, 12345678
        SHL  R4, 0           # unchanged, C=0
        SETC
        SHR  R4, 0           # unchanged, C kept
        LDM  R5, FFFFFFFF
        SHR  R5, 1F          # 1
        SHR  R5, 1           # 0  Z=1
        LDM  R6, C0000003
        SHL  R6, 2           # C  C=1
        ADD  R7, R6, R6      # 18
        SHR  R7, 3           # 3
        OUT  R7
        HLT

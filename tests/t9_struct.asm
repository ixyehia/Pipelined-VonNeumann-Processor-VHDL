# Two-word instructions whose second word is pushed out of the memory port by EX2
.ORG 0
10
.ORG 10
        LDM  R1, 5
        PUSH R1
        NOP
        NOP
        LDM  R2, 77
        PUSH R2
        NOP
        NOP
        JMP  A1
        LDM  R7, BAD
A1:     POP  R3              # 77
        NOP
        NOP
        SHL  R3, 4           # 770
        POP  R4              # 5
        NOP
        NOP
        CALL F1
        PUSH R4
        PUSH R4
        PUSH R4
        IADD R5, R4, 1       # 6
        POP  R0
        POP  R0
        POP  R0
        OUT  R6
        HLT
F1:     IADD R6, R3, 1       # 771
        RET
BAD:    HLT

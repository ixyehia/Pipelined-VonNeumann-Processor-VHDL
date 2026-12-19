# A bit of everything, with INTR landing at many different points
# @intr 12 14 16 18 20 22 24 26 28 30 32 34 36 38 40 42 44 46 48 50 52 54 56 58 60
# @intr_after 20
.ORG 0
20
F00
F10
F20
.ORG 20
        LDM  R1, 3
        LDM  R2, 4
        SWAP R1, R2          # R1=4 R2=3
        SHL  R1, 4           # 40
        SHR  R2, 1           # 1
        ADD  R3, R1, R2      # 41
        PUSH R3
        CALL F1
        POP  R4              # 41
        LDM  R5, 300
        STD  R4, 5(R5)
        LDD  R6, 5(R5)
        CMP  R6, R4
        JZ   J1
        LDM  R0, BAD
J1:     SETC
        JC   J2
        LDM  R0, BAD
J2:     INT  1               # R5=301
        SWAP R3, R5          # R3=301 R5=41
        SUB  R0, R3, R5      # 2C0
        OUT  R0
        OUT  R2
        HLT
F1:     INC  R2
        SHL  R2, 3           # 10
        RET
BAD:    HLT
.ORG F00
        LDM  R7, 1
        RTI
.ORG F10
        RTI
.ORG F20
        INC  R5
        RTI

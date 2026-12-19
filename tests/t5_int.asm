# INT 0 / INT 1, RTI restores the flags, INT inside a subroutine
.ORG 0
30
100
200
300
.ORG 30
        LDM  R1, 1
        SETC
        INT  0
        JC   OK1             # C back to 1 after RTI
        JMP  BAD
OK1:    LDM  R3, 7
        CMP  R3, R1          # C=0 N=0 Z=0
        INT  1
        JZ   BAD             # Z back to 0 after RTI
        OUT  R2
        OUT  R3
        CALL SUB
        OUT  R2
        HLT
SUB:    INT  0
        RET
BAD:    LDM  R7, BAD
        HLT
.ORG 200
        IADD R2, R2, AA
        CMP  R1, R1
        RTI
.ORG 300
        IADD R3, R3, 1
        LDM  R0, 0
        INC  R0
        RTI

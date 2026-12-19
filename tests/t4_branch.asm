# JZ/JN/JC taken and not taken, flag clearing, loops, nested CALL/RET
.ORG 0
20
.ORG 20
        LDM  R1, 0
        LDM  R2, 5
LOOP:   IADD R1, R1, 3
        IADD R2, R2, -1
        JZ   DONE
        JMP  LOOP
DONE:   JZ   BAD             # Z was cleared by the taken JZ
        SETC
        JC   C1
        JMP  BAD
C1:     JC   BAD
        LDM  R3, 1
        NOT  R3
        JN   N1
        JMP  BAD
N1:     JN   BAD
        LDM  R5, 0
        LDM  R6, 6
L2:     INC  R5
        CMP  R5, R6
        JC   L2              # taken 5 times, then falls through
        CALL SUB1
        OUT  R4
        JMP  NEXT
        LDM  R7, BAD
NEXT:   LDM  R0, 0
        CMP  R0, R0
        JZ   T1
T1:     JZ   BAD             # target is the next instruction, Z already cleared
        HLT
SUB1:   LDM  R4, 100
        CALL SUB2
        IADD R4, R4, 1
        RET
SUB2:   IADD R4, R4, 10
        RET
BAD:    LDM  R7, BAD
        HLT

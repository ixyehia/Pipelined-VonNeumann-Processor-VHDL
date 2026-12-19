# ALU, flags, IN/OUT and forwarding at every distance
# @in 12345678
.ORG 0
10
.ORG 10
        LDM  R1, 5
        LDM  R2, 3
        ADD  R3, R1, R2      # 8
        SUB  R4, R3, R1      # 3
        SUB  R5, R2, R1      # FFFFFFFE  N=1 C=1 (borrow)
        AND  R6, R5, R3      # 8
        NOT  R6              # FFFFFFF7
        INC  R6              # FFFFFFF8
        MOV  R7, R6
        IADD R0, R7, 8       # 0  Z=1 C=1
        OUT  R3
        OUT  R4
        OUT  R0
        IN   R0              # 12345678
        INC  R1              # 6
        MOV  R2, R1          # from EX2
        MOV  R3, R1          # from MEM
        MOV  R4, R1          # from WB
        MOV  R5, R1          # from the register file
        ADD  R6, R0, R0      # 2468ACF0
        CMP  R1, R2          # Z=1 C=0
        LDM  R7, FFFFFFFF
        INC  R7              # 0  Z=1 C=1
        SETC
        NOT  R7              # FFFFFFFF  N=1, C kept
        AND  R7, R7, R6      # 2468ACF0, C kept
        OUT  R7
        HLT
        LDM  R7, BAD

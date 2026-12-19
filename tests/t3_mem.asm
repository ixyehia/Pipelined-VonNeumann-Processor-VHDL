# Stack, LDD/STD, negative offsets, load-use stalls
.ORG 0
10
.ORG 10
        LDM  R1, 11
        LDM  R2, 22
        PUSH R1              # M[FFF]=11
        PUSH R2              # M[FFE]=22
        POP  R3              # 22
        ADD  R4, R3, R3      # load-use: 44
        POP  R5              # 11, SP=FFF
        LDM  R6, 200
        STD  R4, 10(R6)      # M[210]=44
        STD  R5, -1(R6)      # M[1FF]=11
        LDD  R7, 10(R6)      # 44
        LDD  R0, -1(R6)      # 11
        ADD  R0, R0, R7      # 55
        LDD  R1, 10(R6)
        STD  R1, 20(R6)      # data is the load just before
        LDD  R2, 20(R6)      # 44
        PUSH R0
        PUSH R2
        POP  R3              # 44
        POP  R4              # 55
        LDM  R5, 210
        STD  R5, 0(R5)       # M[210]=210
        LDD  R6, 0(R5)       # 210
        LDD  R6, 0(R6)       # base is the load just before: 210
        OUT  R6
        OUT  R4
        HLT

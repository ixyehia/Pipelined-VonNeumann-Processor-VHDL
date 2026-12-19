# Hardware interrupt while spinning on a flag: the result does not depend on when it lands
# @intr 30 31 32 33 34 35 36 37 38 39 40 41 42 43 44 45
# @intr_after 8
# @ignore R1
.ORG 0
20
80
.ORG 20
        LDM  R7, 0
        LDM  R6, 1
        LDM  R1, 0
WAIT:   INC  R1
        CMP  R7, R6
        JZ   GO
        JMP  WAIT
GO:     LDM  R2, 55
        OUT  R2
        HLT
.ORG 80
        LDM  R7, 1
        RTI

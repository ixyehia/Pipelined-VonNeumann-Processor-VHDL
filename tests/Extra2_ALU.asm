# all numbers in hex format
# we always start by reset signal
# this is a commented line
# you should ignore empty lines

.ORG 0  #this is the reset address
200

.ORG 200
IN R1       #add 9 in R1
IN R2       #add 30 in R2
LDM R3, FFF0
LDM R4, A5C3
IADD R5,R3,7  #R5 = FFF7,
ADD  R4,R1,R4    #R4= A5CC , 
SUB  R6,R5,R4    #R6= 5A2B , (R6 = R5 - R4)
AND  R6,R7,R6    #R6= 00000000 , Z=1 (R7 = 0 after reset)
SWAP R6,R1    #R1=00000000, R6=9,
MOV  R3, R1    #R3=00000000,
ADD  R2,R5,R2    #R2= 00010027, Z=0

CMP  R4,R5       #A5CC - FFF7: Z=0, N=1, no register changes
CMP  R4,R4       #equal: Z=1, N=0, no register changes
SHL  R6,3        #R6= 48, Z=0, N=0, C=0
SHR  R6,4        #R6= 4, Z=0, N=0
SHL  R2,0F       #R2= 80138000, Z=0, N=1, C=0 (shift by 15)
SHL  R2,1        #R2= 00270000, Z=0, N=0, C=1
OUT  R2          #OUT.PORT = 00270000
HLT 

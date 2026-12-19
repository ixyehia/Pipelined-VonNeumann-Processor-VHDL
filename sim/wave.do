onerror {resume}
delete wave *
add wave -label CLK                 /cpu_top/clk
add wave -label Reset               /cpu_top/reset
add wave -label INTR.IN             /cpu_top/intr
add wave -label IN.PORT  -radix hex /cpu_top/in_port
add wave -label OUT.PORT -radix hex /cpu_top/out_port
add wave -label PC       -radix hex /cpu_top/u_cpu/pc
add wave -label SP       -radix hex /cpu_top/u_cpu/sp
add wave -label {Flags C N Z}       /cpu_top/u_cpu/ccr
for {set i 0} {$i < 8} {incr i} {
    add wave -label R$i -radix hex /cpu_top/u_cpu/u_rf/bank($i)
}
virtual type {NOP HLT SETC op03 NOT INC IN OUT MOV SWAP PUSH POP ADD SUB AND CMP IADD SHL SHR LDM LDD STD op22 CALL JZ JN JC JMP RET RTI INT op31} opname
virtual function -install /cpu_top/u_cpu {(opname)/cpu_top/u_cpu/fd_ir(31 downto 27)} decode_op
virtual function -install /cpu_top/u_cpu {(opname)/cpu_top/u_cpu/de_op} ex1_op
add wave -group Pipeline -label {Fetch addr}  -radix hex /cpu_top/u_cpu/mem_addr
add wave -group Pipeline -label mem_q         -radix hex /cpu_top/u_cpu/mem_q
add wave -group Pipeline -label {IF/ID valid}            /cpu_top/u_cpu/fd_valid
add wave -group Pipeline -label {IF/ID IR}    -radix hex /cpu_top/u_cpu/fd_ir
add wave -group Pipeline -label {Decode}                 /cpu_top/u_cpu/decode_op
add wave -group Pipeline -label {EX1}                    /cpu_top/u_cpu/ex1_op
add wave -group Pipeline -label {EX1 A}       -radix hex /cpu_top/u_cpu/a_f
add wave -group Pipeline -label {EX1 B}       -radix hex /cpu_top/u_cpu/b_s
add wave -group Pipeline -label Stall                    /cpu_top/u_cpu/stall
add wave -group Pipeline -label Flush                    /cpu_top/u_cpu/flush
add wave -group Pipeline -label {EX1 result}  -radix hex /cpu_top/u_cpu/alu_r
add wave -group Pipeline -label {EX2 result}  -radix hex /cpu_top/u_cpu/ee_res
add wave -group Pipeline -label {WB data}     -radix hex /cpu_top/u_cpu/mw_val
add wave -group Pipeline -label HALTED                   /cpu_top/u_cpu/halted
configure wave -namecolwidth 120 -valuecolwidth 90 -timelineunits ns

# Dynamic build only: the 16 two-bit counters and the prediction made in Decode.
if {[info exists DYNAMIC] && $DYNAMIC} {
    catch {
        add wave -group {Branch predictor} -label {BHT counters} -radix binary /cpu_top/u_cpu/g_dynamic/u_bp/bht
        add wave -group {Branch predictor} -label {PredT (Decode)} /cpu_top/u_cpu/pred_t
    }
}

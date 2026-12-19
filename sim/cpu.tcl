# Shared by every test do file and by regress.do.

proc cpu_compile {} {
    if {![file exists work]} { vlib work }
    foreach f {cpu_pkg control_unit alu regfile memory forwarding_unit hazard_unit branch_predictor processor cpu_top} {
        vcom -quiet ../rtl/$f.vhd
    }
}

# IN.PORT takes the next value of the list each time an IN instruction is in EX1.
proc cpu_next_in {} {
    force -freeze /cpu_top/in_port 16#[lindex $::cpu_in 0]
    if {[llength $::cpu_in] > 1} { set ::cpu_in [lrange $::cpu_in 1 end] }
}

# intr_at: cycles after reset at which INTR.IN is high for one cycle.
proc cpu_start {mem dynamic in_values intr_at} {
    vsim -quiet -gDYNAMIC_BP=$dynamic work.cpu_top
    set ::NumericStdNoWarnings 1
    mem load -format hex -infile $mem /cpu_top/u_mem/ram

    force -freeze /cpu_top/clk 0 0, 1 50ns -repeat 100ns
    force -freeze /cpu_top/reset 1
    set ::cpu_in [expr {[llength $in_values] ? $in_values : {0}}]
    force -freeze /cpu_top/in_port 16#[lindex $::cpu_in 0]
    when -label in_feed {/cpu_top/clk'event and /cpu_top/clk == '0' and /cpu_top/u_cpu/de_op == "00110"} {
        cpu_next_in
    }
    set pulses "0 0"
    foreach c [lsort -integer $intr_at] {
        append pulses ", 1 @[expr {100 + 100 * $c}]ns, 0 @[expr {200 + 100 * $c}]ns"
    }
    eval force -freeze /cpu_top/intr $pulses

    run 100ns
    force -freeze /cpu_top/reset 0
}

# INTR.IN high for one clock, n1, n2 ... clocks after OUT.PORT first shows value.
# spec: {value n1 n2 ...}, value in hex.
proc cpu_intr_after_out {spec} {
    scan [lindex $spec 0] %x v
    set bits ""
    for {set i 31} {$i >= 0} {incr i -1} { append bits [expr {($v >> $i) & 1}] }
    set ::cpu_intr_rel [lsort -integer [lrange $spec 1 end]]
    set ::cpu_intr_done 0
    when -label intr_after_out "/cpu_top/out_port == \"$bits\"" {
        if {!$::cpu_intr_done} {
            set ::cpu_intr_done 1
            set pulses "0 0"
            foreach n $::cpu_intr_rel {
                append pulses ", 1 [expr {100 * $n - 50}]ns, 0 [expr {100 * $n + 50}]ns"
            }
            eval force -freeze /cpu_top/intr $pulses
        }
    }
}

# Run until HLT has gone through the pipeline, or max_cycles.
proc cpu_run {max_cycles} {
    set n 0
    while {[examine /cpu_top/u_cpu/halted] ne "1" && $n < $max_cycles} {
        run 1us
        incr n 10
    }
    run 600ns
}

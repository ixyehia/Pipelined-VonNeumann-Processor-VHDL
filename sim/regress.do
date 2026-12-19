onerror {quit -f -code 1}
source cpu.tcl
cpu_compile
source ../build/tests.tcl
set fp [open ../build/results.txt w]

foreach t $tests {
    lassign $t name dyn invals intr cycles
    cpu_start ../build/$name.mem $dyn $invals [expr {$intr >= 0 ? $intr : {}}]
    set ::outs {}
    when -label outlog {/cpu_top/out_port'event} {
        lappend ::outs [examine -radix hex /cpu_top/out_port]
    }
    cpu_run $cycles

    set line "$name $dyn $intr"
    for {set i 0} {$i < 8} {incr i} {
        append line " R$i=[examine -radix hex /cpu_top/u_cpu/u_rf/bank($i)]"
    }
    append line " PC=[examine -radix hex /cpu_top/u_cpu/pc]"
    append line " SP=[examine -radix hex /cpu_top/u_cpu/sp]"
    append line " CCR=[examine -radix binary /cpu_top/u_cpu/ccr]"
    append line " OUT=[join $::outs ,]"
    puts $fp $line
    flush $fp
    quit -sim
}

close $fp
quit -f

# Called by the test do files after they set PROGRAM, IN_VALUES and INTR_AT.
if {![info exists DYNAMIC]} { set DYNAMIC false }
if {![info exists MAX_CYCLES]} { set MAX_CYCLES 5000 }

# Assemble tests/$PROGRAM.asm every run, so an edit to the .asm is picked up.
set asm_ok 0
set asm_err {}
# Python on PATH first, then the usual install folders (python.org installer).
# PYTHON can be set by hand first: set PYTHON {C:/path/to/python.exe}
set asm_py {python py python3}
if {[info exists PYTHON]} { set asm_py [linsert $asm_py 0 $PYTHON] }
foreach var {LOCALAPPDATA ProgramW6432 ProgramFiles USERPROFILE} {
    if {[info exists ::env($var)]} {
        set base [file normalize $::env($var)]
        foreach f [glob -nocomplain -directory $base Programs/Python/Python*/python.exe Python/pythoncore-*/python.exe Python*/python.exe \
                       anaconda3/python.exe miniconda3/python.exe] {
            lappend asm_py $f
        }
    }
}
foreach f [glob -nocomplain C:/Python*/python.exe] { lappend asm_py $f }
foreach py $asm_py {
    if {[catch {exec $py ../asm/assembler.py ../tests/$PROGRAM.asm -o $PROGRAM} msg]} {
        lappend asm_err "$py: $msg"
    } else {
        echo "assembled ../tests/$PROGRAM.asm -> $PROGRAM.mem $msg"
        set asm_ok 1
        break
    }
}
if {!$asm_ok} {
    foreach m $asm_err { echo "assembler failed ($m)" }
    echo "*** $PROGRAM.asm was NOT assembled: this run uses the old $PROGRAM.mem ***"
    echo "*** Python not found: set PYTHON {C:/path/to/python.exe} and run the do file again ***"
}

source cpu.tcl
cpu_compile
cpu_start $PROGRAM.mem $DYNAMIC $IN_VALUES $INTR_AT
if {[info exists INTR_AFTER_OUT]} {
    cpu_intr_after_out $INTR_AFTER_OUT
    unset INTR_AFTER_OUT
}
do wave.do
add mem /cpu_top/u_mem/ram -a hexadecimal -d hexadecimal
cpu_run $MAX_CYCLES
wave zoom full

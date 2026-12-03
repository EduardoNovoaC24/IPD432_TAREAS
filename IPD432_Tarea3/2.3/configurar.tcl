source [file join [file dirname [file normalize [info script]]] .. globales cargar.tcl]

# Uso en Vivado: tarea3_23 N W UNA_RESTA periodo_ns
proc tarea3_23 {{n 1024} {w 10} {una_resta 1} {periodo 10.000}} {
    tarea3 2.3 $n $w 0 $una_resta $periodo
}

source [file join [file dirname [file normalize [info script]]] .. globales cargar.tcl]

# Uso en Vivado: tarea3_21 N W PIPELINE
proc tarea3_21 {{n 128} {w 12} {pipeline 0}} {
    tarea3 2.1 $n $w $pipeline
}

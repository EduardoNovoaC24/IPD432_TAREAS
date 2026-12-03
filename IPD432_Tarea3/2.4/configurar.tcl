source [file join [file dirname [file normalize [info script]]] .. globales cargar.tcl]

# Uso en Vivado: tarea3_24 N UNA_RESTA periodo_ns
# La actividad 2.4 habilita CON_PRODUCTO y fija W=10.
proc tarea3_24 {{n 128} {una_resta 1} {periodo 10.000}} {
    tarea3 2.4 $n 10 0 $una_resta $periodo
}

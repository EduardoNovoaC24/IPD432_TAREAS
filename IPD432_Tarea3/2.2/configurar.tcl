source [file join [file dirname [file normalize [info script]]] .. globales cargar.tcl]

# Uso en Vivado: tarea3_22 UNA_RESTA periodo_ns
# 0 activa la base de dos restas; 1 activa la variante de una resta.
proc tarea3_22 {{una_resta 0} {periodo 10.000}} {
    tarea3 2.2 1024 10 0 $una_resta $periodo
}

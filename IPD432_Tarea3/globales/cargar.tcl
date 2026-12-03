# source este archivo en la Tcl Console. Luego ejecute tarea3 como en la guía.
set carpeta_fuentes_tarea3 [file dirname [file dirname [file normalize [info script]]]]
if {![info exists carpeta_proyectos_tarea3]} {
    set carpeta_proyectos_tarea3 [file join $::env(USERPROFILE) Vivado_Tarea3_Actividades]
}

proc tarea3 {actividad n w {pipeline 0} {una_resta 0} {periodo 10.000}} {
    global carpeta_fuentes_tarea3 carpeta_proyectos_tarea3
    if {$actividad ni {2.1 2.2 2.3 2.4} || $n < 2 || ($n & ($n-1)) != 0} {
        error "Use una actividad entre 2.1 y 2.4 y una N potencia de dos, N >= 2."
    }
    if {$w < 1 || $w > 15 || $pipeline ni {0 1} || $una_resta ni {0 1} || $periodo <= 0} {
        error "Revise W, PIPELINE, UNA_RESTA y el periodo."
    }
    if {$actividad ne "2.1" && $pipeline != 0} {
        error "Para Novoa, use PIPELINE=0 a partir de 2.2."
    }
    set uart [expr {$actividad in {2.3 2.4}}]
    set producto [expr {$actividad eq "2.4"}]
    if {$uart && (2*$w+int(round(log($n)/log(2))) > 32 || $periodo < 10.0 || $periodo > 100.0)} {
        error "Para UART use periodos de 10 a 100 ns y escalares de hasta 32 bits."
    }

    set nombre "tarea3_[string map {. _} $actividad]_N${n}_W${w}_P${pipeline}_R${una_resta}_T[string map {. p} $periodo]"
    set ubicacion [file join $carpeta_proyectos_tarea3 $nombre]
    if {[file exists [file join $ubicacion "$nombre.xpr"]]} {
        error "El proyecto ya existe en $ubicacion. Abra su XPR o pruebe otra configuración."
    }
    if {[current_project -quiet] ne ""} {
        error "Guarde y cierre el proyecto abierto para crear el nuevo."
    }
    create_project $nombre $ubicacion -part xc7a100tcsg324-1
    set raiz $carpeta_fuentes_tarea3
    foreach archivo {arbol_reduccion registro_sipo registro_piso nucleo_paralelo} {
        add_files -fileset sources_1 [file join $raiz globales "$archivo.sv"]
    }
    add_files -fileset sources_1 [file join $raiz 2.1 coprocesador_clase.sv]
    set genericos [list N=$n W=$w]
    if {$uart} {
        set top coprocesador_uart
        foreach archivo {control_uart coprocesador_uart display_decimal} {
            add_files -fileset sources_1 [file join $raiz 2.3 "$archivo.sv"]
        }
        foreach archivo {uart_basic uart_baud_tick_gen data_sync uart_rx uart_tx} {
            add_files -fileset sources_1 [file join $raiz 2.3 uart_taller "$archivo.v"]
        }
        add_files -fileset constrs_1 [file join $raiz 2.3 placa_nexys_a7.xdc]
        add_files -fileset constrs_1 [file join $raiz 2.3 display_nexys_a7.xdc]
        lappend genericos UNA_RESTA=$una_resta CON_PRODUCTO=$producto
        if {$periodo != 10.0} {
            set frecuencia_mhz [format %.3f [expr {1000.0 / $periodo}]]
            create_ip -name clk_wiz -vendor xilinx.com -library ip -module_name reloj_del_sistema
            set ip [get_ips reloj_del_sistema]
            set_property -dict [list CONFIG.PRIM_IN_FREQ 100.000 \
                CONFIG.CLKOUT1_REQUESTED_OUT_FREQ $frecuencia_mhz \
                CONFIG.USE_LOCKED true CONFIG.USE_RESET true CONFIG.RESET_TYPE ACTIVE_HIGH] $ip
            generate_target all $ip
            set frecuencia_real [get_property -quiet CONFIG.CLKOUT1_ACTUAL_FREQ $ip]
            if {[string is double -strict $frecuencia_real] && $frecuencia_real > 0} {
                set frecuencia_mhz $frecuencia_real
            }
            set frecuencia_hz [expr {round($frecuencia_mhz * 1.0e6)}]
            lappend genericos RELOJ_IP=1 CLK_FREQUENCY=$frecuencia_hz
            puts "UART configurada para $frecuencia_mhz MHz. Revise la frecuencia efectiva del IP."
        }

        # La primera prueba UART es breve y conserva el baud real.
        set tb tb_coprocesador_uart
        set genericos_tb [list N=4 W=$w CON_PRODUCTO=$producto]
    } else {
        set top coprocesador_clase
        if {$periodo == 10.0} {
            add_files -fileset constrs_1 [file join $raiz 2.1 reloj_nucleo.xdc]
        } else {
            set xdc [file join $ubicacion reloj_nucleo.xdc]
            set canal [open $xdc w]
            puts $canal "create_clock -name reloj_nucleo -period $periodo \[get_ports clk\]"
            close $canal
            add_files -fileset constrs_1 $xdc
        }
        lappend genericos PIPELINE=$pipeline UNA_RESTA=$una_resta
        set tb tb_coprocesador_clase
        set genericos_tb $genericos
    }
    add_files -fileset sim_1 [file join $raiz pruebas "$tb.sv"]
    set_property top $top [get_filesets sources_1]
    set_property generic [join $genericos " "] [get_filesets sources_1]
    set_property top $tb [get_filesets sim_1]
    set_property generic [join $genericos_tb " "] [get_filesets sim_1]
    update_compile_order -fileset sources_1
    update_compile_order -fileset sim_1
    puts "Top de diseño: $top ($genericos)"
    puts "Top de simulación: $tb ($genericos_tb). En el simulador, use run all."
}

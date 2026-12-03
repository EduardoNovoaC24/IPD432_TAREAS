# IPD432 · Tarea 3

Coprocesador paralelo de vectores para la Nexys A7-100T. El [informe IEEE con anexo](Informe_IPD432_Tarea3_Eduardo_Novoa_con_anexo.pdf) documenta la arquitectura, las mediciones de Vivado, las pruebas en placa y los 78 registros visuales.

## Fuentes

| Carpeta | Contenido |
| --- | --- |
| `2.1/` | Top `coprocesador_clase`, reloj del núcleo y configuración de escalabilidad. |
| `2.2/` | Configuración del núcleo combinacional de 1024 elementos y comparación de las variantes de diferencia absoluta. |
| `2.3/` | Top `coprocesador_uart`, controlador de protocolo, módulos UART del Taller IP, controlador de display y restricciones de placa. |
| `2.4/` | Configuración del sistema con producto punto habilitado. |
| `globales/` | Árbol de reducción, núcleo paralelo, registros y script común. |
| `pruebas/` | Testbenches de SystemVerilog y guion MATLAB con sus funciones de soporte. |

## Reproducir en Vivado 2025.2

Con Vivado sin un proyecto abierto, define la ruta de esta carpeta y una carpeta de proyectos generados. Luego carga el script de la actividad correspondiente.

```tcl
set raiz {C:/ruta/IPD432_TAREAS/IPD432_Tarea3}
set carpeta_proyectos_tarea3 {C:/vivado_tarea3}
source [file join $raiz 2.1 configurar.tcl]
tarea3_21 128 12 0
```

| Actividad | Script que se carga | Configuración |
| --- | --- | --- |
| 2.1 | `2.1/configurar.tcl` | `tarea3_21 N 12 P`. Usa `P=0` para el árbol combinacional y `P=1` para el segmentado. |
| 2.2 | `2.2/configurar.tcl` | `tarea3_22 0 30.000` para dos restas y `tarea3_22 1 30.000` para una. |
| 2.3 | `2.3/configurar.tcl` | `tarea3_23 1024 10 1 30.000` para el sistema con display. |
| 2.4 | `2.4/configurar.tcl` | `tarea3_24 128 1 30.000` o `tarea3_24 256 1 30.000` para producto punto. |

Usa **Run Behavioral Simulation** y ejecuta `run all` en XSim. Guarda el `PASS FINAL` de `tb_coprocesador_clase` o el `PASS UART` del testbench de comunicación. Cierra la simulación con `close_sim` antes de cambiar de proyecto. Para obtener los reportes, ejecuta `launch_runs impl_1 -jobs 2`. El reporte de utilización de colocación está en `impl_1`, junto al resumen de timing ruteado.

Los proyectos de 2.3 y 2.4 regeneran el Clocking Wizard y el testbench UART usa `N=4` para una comprobación breve del protocolo. Para reproducir los casos de borde del núcleo de 2.4, agrega `pruebas/tb_coprocesador_clase.sv` como fuente de simulación, selecciónalo como top y configura `N=256 W=10 PIPELINE=0 UNA_RESTA=1 CON_PRODUCTO=1` en `sim_1`.

## Probar en la Nexys con MATLAB

Genera el bitstream desde el proyecto que corresponda y programa la placa. Abre `pruebas/matlab/coprocessorTesting.m` y ajusta `PUERTO` al COM de la Nexys, con `BIT_WIDTH = 10`. Configura `N_ELEMENTS = 1024` y `CON_PRODUCTO = false` para 2.3. Para 2.4, usa `N_ELEMENTS = 128` o `256` según el diseño programado y `CON_PRODUCTO = true`. Ejecuta el guion desde su carpeta. El script verifica la lectura de A y B, la suma y Manhattan, además del producto punto cuando está habilitado.

## Alcance de las mediciones

La 2.1 documenta siete combinaciones con simulación e implementación. Las dos variantes de la 2.2 cumplen al período medido de 30 ns. En 2.4, `N=256` es el mayor tamaño comprobado en simulación e implementación, además de la validación física desde MATLAB.

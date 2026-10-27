# IPD432 — Tarea 2: coprocesador vectorial

El proyecto implementa un coprocesador en la Nexys A7-100T que recibe dos vectores desde MATLAB por UART. Permite escribir y leer las memorias, sumar y promediar los vectores, calcular sus distancias de Manhattan y euclidiana, y obtener el producto punto. Los resultados escalares también se muestran en los displays de la tarjeta.

Se utilizó Vivado 2025.2 y MATLAB R2026b. El dispositivo es **xc7a100tcsg324-1**. La raíz cuadrada se calcula mediante un algoritmo restaurador de 24 iteraciones.

Los resultados de las pruebas están en [VERIFICACION.md](VERIFICACION.md).

## Arquitectura y latencia

`top`: Clocking Wizard, reset y displays. `device_core`: integración. `uart_rx/tx`: bytes 8N1 y handshake. `command_decoder`: operación/banco/longitud. `communication_controller`: tramas, CRC, validez de bancos, acceso y respuesta. `bram_controller`: dos TDP, puerto A escritura y B lectura. `processing_core`: lectura simultánea, registros de operandos, ALU, acumulador y RAM de resultados. `sqrt_restoring`: raíz entera de 48 bits de entrada, 24 de salida, 24 iteraciones. `display_decimal`: BCD de diez dígitos y escaneo de ocho.

La BRAM tiene un ciclo síncrono de lectura, sin registros extra de salida. El núcleo usa cinco estados por elemento: ISSUE, WAIT_RAM, LATCH, EXEC, ACC. Desde aceptación de start a registro del último resultado:

- Sum/Avg/Man/Dot: 5 x 1024 = **5120 ciclos**.
- Euc: 5120 + lanzamiento + 24 iteraciones + reconocimiento = **5146 ciclos**.

UART y displays quedan fuera de esta latencia. `command2dev('getCycles',COM_port)` lee el contador del último cálculo sin modificar el resultado ni los displays. ReadVec transfiere memoria directamente y no activa el núcleo aritmético.

Rangos: suma hasta 4094 (12 bits); diferencias hasta 2047 (11); productos 22; Manhattan hasta 2096128 (21 útiles); DotProd y suma de cuadrados hasta 4290774016 (32); raíz de la suma escalada por 2^16: salida Q16.8 de 24 bits útiles. No hay saturación ni wraparound en entradas válidas.

## Decisiones de diseño

- **Un único reloj global.** Clocking Wizard alimenta todos los bloques a 100 MHz. UART y displays utilizan habilitadores para evitar dominios adicionales y simplificar el análisis temporal.
- **Memorias True Dual Port.** Se separa la escritura desde UART de la lectura del núcleo. Los operandos A y B se leen simultáneamente y se registran antes de operar.
- **Resultados vectoriales almacenados.** Una RAM adicional conserva las 1024 sumas o promedios antes de transmitirlos. Así, la latencia del cálculo se puede medir independientemente de la UART.
- **Raíz restauradora.** Se comparó con CORDIC y se eligió para la versión final por su menor área en síntesis aislada: 128 LUT y 151 registros, frente a 603 LUT y 761 registros. Ambos bloques entregaron la misma raíz truncada y una latencia de 24 ciclos en las pruebas. La implementación iterativa atiende una raíz por operación; no se necesita iniciar una raíz nueva en cada ciclo. Los reportes y las condiciones de comparación están en `VERIFICACION.md`.
- **Precisión y representación.** El promedio conserva el medio entero y Euclidiana usa Q16.8. La paginación decimal permite mostrar los diez dígitos del producto punto máximo en los ocho displays disponibles.
- **FSM separadas.** La lógica de transición, el registro de estado y los registros de datos están separados para facilitar la lectura y depuración.

## Estructura del proyecto

- `rtl/`: SystemVerilog sintetizable, incluidas UART, controlador, núcleo, raíz y displays.
- `constraints/`: XDC derivado del Master XDC oficial de Digilent.
- `ip/clk_wiz_sys/clk_wiz_sys.xci`: Clocking Wizard, entrada y salida 100 MHz.
- `ip/vector_bram/vector_bram.xci`: Block Memory Generator, True Dual Port 1024x11. Se instancia dos veces.
- `ip/configure_ip.tcl`: configuración de las IP como alternativa a los XCI.
- `scripts/`: creación, simulación, implementación y programación.
- `matlab/`: funciones de usuario y pruebas.
- `sim/`: testbenches autoevaluados. El modelo propio de BRAM es exclusivamente de simulación.
- `PROTOCOLO.md`: formato de comunicación y manejo de errores.
- `VERSION.txt` y `SOURCE_MANIFEST.sha256`: identificación de la versión y hashes de sus fuentes.

## Crear y compilar el proyecto

Desde esta carpeta, en una consola con Vivado en PATH:

```powershell
vivado -mode batch -source scripts/create_project.tcl -tclargs C:/temp/ipd432_final
vivado -mode batch -source scripts/build.tcl -tclargs C:/temp/ipd432_final/ipd432_final.xpr
```

En el ejemplo se crea el proyecto en `C:/temp/ipd432_final`, que debe ser un directorio nuevo. `create_project.tcl` importa los XCI y agrega las fuentes y restricciones. `build.tcl` ejecuta síntesis e implementación, genera el bitstream y guarda los reportes de recursos y timing.

Para abrirlo en Vivado, seleccionar `C:/temp/ipd432_final/ipd432_final.xpr`. El archivo de programación queda en `C:/temp/ipd432_final/ipd432_final.runs/impl_1/top.bit`.

## Programación

Conectar el cable de datos al USB PROG/UART, encender la placa y ejecutar:

```powershell
vivado -mode batch -source scripts/program.tcl -tclargs C:/temp/ipd432_final/ipd432_final.runs/impl_1/top.bit
```

El script espera una sola tarjeta conectada. Al apagar la placa se pierde la configuración, por lo que hay que cargarla nuevamente. Después de programar o resetear, volver a enviar los vectores.

## Uso MATLAB

Agregar la carpeta `matlab` al path y ejecutar las pruebas desde otro directorio:

```matlab
addpath('C:/ruta/IPD432_Tarea2/matlab');
mkdir('C:/temp/ipd432_pruebas'); cd('C:/temp/ipd432_pruebas');
serialportlist('available')
COM_port='COM10';  % Confirmar el puerto FTDI de la tarjeta en este equipo.
test_host;
coprocessorTesting;
verify_fpga(COM_port,'hardware_measurements.csv');
demo_display(COM_port);          % Opcional: deja el máximo DotProd en dos páginas
```

Reemplazar la ruta del ejemplo por la ubicación del proyecto y `COM10` por el puerto de la tarjeta. Se puede comprobar con `serialportlist('available')`. El puerto debe estar libre antes de ejecutar las pruebas. Si hay varias copias del script, `which coprocessorTesting` permite comprobar cuál se está ejecutando.

Ejemplos de uso:

```matlab
write2dev('VectorA.txt','BRAMA',COM_port);
write2dev('VectorB.txt','BRAMB',COM_port);
A_device=command2dev('readVec','BRAMA',COM_port);
B_device=command2dev('readVec','BRAMB',COM_port);
sum_device=command2dev('sumVec',COM_port);
avg_device=command2dev('avgVec',COM_port);
man_device=command2dev('manDist',COM_port);
euc_device=command2dev('eucDist',COM_port);
dot_device=command2dev('dotProd',COM_port);
```

Los archivos contienen de 1 a 1024 enteros, uno por línea, en rango 0..2047. Una escritura corta completa con ceros hasta 1024. Las operaciones siempre consumen 1024 pares. Se devuelve `double` columna para vectores y `double` escalar para reducciones. MATLAB solo desempaqueta el formato binario; todos los cálculos están en FPGA.

Suma y reducciones enteras son exactas en todo el rango. El promedio conserva exactamente el bit de medio entero. Euclidiana se devuelve como `floor(sqrt(sum((A-B).^2))*256)/256`: error no negativo menor que 1/256 respecto del valor real. Esta expresión es la referencia de prueba; la raíz real la calcula `sqrt_restoring.sv`, no MATLAB.

## Displays

Las transferencias y las operaciones SumVec/AvgVec apagan los displays. ManDist y DotProd muestran el entero decimal; EucDist muestra su parte entera, mientras MATLAB recibe la precisión Q16.8 completa. El valor se retiene hasta la siguiente operación.

El máximo DotProd es 4 290 774 016 y requiere diez dígitos. Cuando un resultado supera ocho dígitos, se alternan cada dos segundos:

1. Ocho dígitos inferiores, LED0 apagado.
2. Dos dígitos superiores, LED0 encendido y puntos decimales activos.

Valor completo = superiores x 100000000 + inferiores. Por ejemplo, para el máximo aparecen `90774016` y luego `42` en los dos dígitos derechos, con los restantes apagados. No se descarta el prefijo. El conversor BCD y la paginación son hardware; no se necesita manipulación física.

## Protocolo UART

[PROTOCOLO.md](PROTOCOLO.md) describe las tramas, opcodes, CRC, estados de error y recuperación de solicitudes incompletas. Las funciones MATLAB implementan este intercambio.

## Simulación

```powershell
./scripts/run_sim.ps1 -WorkDir C:/temp/ipd432_sim
./scripts/run_sim.ps1 -WorkDir C:/temp/ipd432_sim_ip -RealIP -Project C:/temp/ipd432_final/ipd432_final.xpr
```

Los testbenches verifican los 256 valores posibles de un byte UART, ambas memorias, las cinco operaciones con seis patrones, la conversión decimal y la paginación. La prueba de integración incluye operaciones consecutivas, CRC incorrecto, palabras inválidas y solicitudes incompletas.

El primer comando usa el modelo de memoria de `sim/`; el segundo usa la IP generada por Vivado. El modelo reproduce el acceso síncrono a memoria y se utiliza únicamente en simulación. Se reduce el divisor UART a 16 para acortar las pruebas, manteniendo las mismas FSM.

Fuentes oficiales de pines y dispositivo: [Master XDC](https://github.com/Digilent/digilent-xdc/blob/master/Nexys-A7-100T-Master.xdc), [board file](https://github.com/Digilent/vivado-boards/blob/master/new/board_files/nexys-a7-100t/D.0/1.3/board.xml). Referencia CORDIC: [AMD PG105](https://docs.amd.com/v/u/en-US/pg105-cordic).

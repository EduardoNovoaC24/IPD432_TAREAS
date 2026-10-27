# Verificación de la versión final

Autor: Eduardo Andres Novoa Carrasco. Pruebas realizadas el 25 de octubre de 2026 sobre Nexys A7-100T (`xc7a100tcsg324-1`), con Vivado 2025.2 y MATLAB R2026b. La revisión R2 utiliza `DEBUG_ILA=0` y `USE_CORDIC=0`. `VERSION.txt` y `SOURCE_MANIFEST.sha256` identifican las fuentes utilizadas.

## Metodología y resultados en placa

Las pruebas se ejecutaron desde MATLAB por COM10. Primero se comprobó que ReadVec devolviera el error 04 al leer BRAMA sin inicializar. Luego se ejecutaron tres rondas del script adaptado del profesor y una campaña de siete patrones: ceros, ambos máximos, máximos contra ceros, alternancia 0/2047, secuencia/inversa, impulso en índice 1023 y pseudoaleatorio con semilla 432.

Los **35 cálculos de la campaña pasaron**. Las lecturas, sumas, promedios, distancias de Manhattan y productos punto coincidieron con sus referencias. Euclidiana coincidió exactamente con la referencia cuantizada Q16.8; el mayor error observado respecto de la raíz real fue 0.00176938500226242, inferior a 1/256.

Se comprobaron suma máxima 4094, promedio 1023.5, Manhattan 2096128, Euclidiana 65504 y producto punto 4290774016. Una escritura corta `[0;256;2047]` se recuperó seguida de 1021 ceros, sin modificar el banco opuesto. Las operaciones se ejecutaron consecutivamente, sin reset entre transacciones.

Después de las capturas ILA se restauró el bitstream final sin instrumentación y se repitieron las tres rondas. La demostración final devolvió el producto punto 4290774016.

La conversión BCD, las señales de siete segmentos y la paginación se verificaron en simulación. En V1 se comprobó visualmente la alternancia de las páginas `90774016` y `42`. En R2 se repitió la demostración por UART y se mantuvo el módulo de display sin modificaciones; no se realizó una nueva comprobación visual.

## Latencia e ILA

Se utilizó una variante temporal a 100 MHz con el mismo núcleo RTL y una ILA de 8192 muestras. Se observaron `start`, `done`, el contador y el radicando. Las cinco capturas se contrastaron con el modelo analítico y con el contador leído por UART en la versión final.

| Operación | Muestra start | Muestra done | Intervalo ILA | Ciclos del núcleo |
|---|---:|---:|---:|---:|
| SumVec | 32 | 5153 | 5121 | 5120 |
| AvgVec | 32 | 5153 | 5121 | 5120 |
| ManDist | 32 | 5153 | 5121 | 5120 |
| EucDist | 32 | 5179 | 5147 | 5146 |
| DotProd | 32 | 5153 | 5121 | 5120 |

El ILA observa el pulso `done` registrado en el flanco siguiente, de modo que el intervalo entre muestras incluye un ciclo adicional. La latencia del núcleo es el intervalo observado menos uno: 5120 ciclos (51.20 µs) para Sum/Avg/Man/Dot y 5146 ciclos (51.46 µs) para Euc. El contador y los testbenches coinciden con este modelo. El radicando euclidiano capturado fue 359216128, correspondiente a los vectores de la prueba.

## Implementación y timing

| Resultado del sistema final, después de ruteo | Valor |
|---|---:|
| Frecuencia | 100 MHz |
| WNS | +0.701 ns |
| WHS | +0.099 ns |
| TNS | 0 |
| LUT | 831 |
| Flip-flops | 821 |
| RAMB18 | 3 |
| DSP48E1 | 1 |

Se cumplen las restricciones temporales especificadas. El camino crítico va de `core/processor/b_reg[1]/C` a `core/processor/product_reg/A[9]`, en la preparación del operando DSP. Tiene siete niveles lógicos y 5.364 ns de retardo de datos. El análisis del informe incluye setup del DSP, ruteo e incertidumbre. Se verificó la frecuencia seleccionada; no se realizó una búsqueda de frecuencia máxima, de acuerdo con la aclaración posterior del docente.

El DRC produjo cero errores y siete advertencias: CFGBVS-1 (1), DPIP-1 (2), DPOP-2 (1) y REQP-1840 (3). Las advertencias DSP recomiendan agregar pipeline; se mantuvieron las etapas existentes porque el diseño cumple timing. Las advertencias RAM corresponden a controles relacionados con reset: al resetear se invalidan los bancos y resultados, por lo que se deben reescribir los operandos y recalcular antes de consumirlos.

La variante temporal con ILA también cumplió timing a 100 MHz: WNS +0.664 ns y WHS +0.037 ns. Sus recursos se excluyen de las cifras del sistema final.

## Simulaciones y comparación de raíces

Las pruebas de módulos cubrieron UART RX/TX con 256 valores y framing inválido, ambas memorias de 1024 palabras de 11 bits, cinco operaciones con seis patrones y el display hasta 4290774016. La integración UART comprobó CRC, palabras inválidas, relleno de escrituras cortas, aislamiento de bancos y solicitudes truncadas. También se probó el BMG generado desde los XCI. En simulación se redujo el divisor UART a 16 para acortar la ejecución, conservando las FSM.

La raíz restauradora de 48 bits de entrada y 24 de salida y la referencia CORDIC coincidieron con una referencia entera en 1006 entradas, incluidos límites y valores próximos a cuadrados perfectos. Ambas tuvieron una latencia de 24 ciclos. La integración UART con `USE_CORDIC=1` pasó en simulación; la versión CORDIC no se programó en placa.

| Síntesis OOC, mismo dispositivo y reloj de 100 MHz | CORDIC | Restauradora |
|---|---:|---:|
| LUT | 603 | 128 |
| Registros | 761 | 151 |
| WNS de síntesis | +6.537 ns | +3.744 ns |
| DSP / BRAM | 0 / 0 | 0 / 0 |

La comparación corresponde a bloques aislados antes de place and route. La metainformación del reloj CORDIC se fijó a 100 MHz. La restauradora se seleccionó por su menor área en estas condiciones; estos resultados se distinguen de los recursos ruteados del sistema completo.

## Cambios entre V1 y R2

R2 separa la lógica combinacional de transición, el registro de estado y los registros de datos en UART RX/TX, comunicación y procesamiento. La comparación ciclo a ciclo coincidió durante **5773017 ciclos** en las salidas observadas, para los escenarios del testbench de integración. Se repitieron las simulaciones de módulos, la integración CORDIC, síntesis y ruteo, la aceptación física y las cinco capturas ILA.

Los módulos de raíz, display y BRAM y sus XCI se mantuvieron. Se conservaron los reportes de síntesis aislada de las raíces y la prueba de 1006 entradas porque sus fuentes no cambiaron. `revision_provenance.json` registra esta procedencia; los reportes del sistema completo y las capturas de placa corresponden a R2.

## Archivos de evidencia y reproducción

Los siguientes archivos están bajo `Informe_Tarea2/evidence/` en **IPD432_Tarea2_Informe_y_Evidencia.zip**. Extraer ambos ZIP en el mismo directorio permite usar los enlaces relativos de esta tabla.

| Resultado | Evidencia |
|---|---|
| Tres rondas y campaña física de 35 cálculos | [hardware_acceptance.log](../Informe_Tarea2/evidence/hardware_acceptance.log), [hardware_measurements.csv](../Informe_Tarea2/evidence/hardware_measurements.csv) |
| Restauración final y demo máxima | [restored_acceptance.log](../Informe_Tarea2/evidence/restored_acceptance.log) |
| Cinco capturas ILA completas | [ila/](../Informe_Tarea2/evidence/ila/), [ila_measurements.csv](../Informe_Tarea2/evidence/ila_measurements.csv), [host_ila.log](../Informe_Tarea2/evidence/host_ila.log) |
| Timing a 100 MHz y camino crítico | [release_timing_summary.txt](../Informe_Tarea2/evidence/release_timing_summary.txt), [release_critical_paths.txt](../Informe_Tarea2/evidence/release_critical_paths.txt) |
| 831 LUT, 821 FF, 3 RAMB18 y 1 DSP | [release_utilization.txt](../Informe_Tarea2/evidence/release_utilization.txt) |
| Siete advertencias DRC | [release_drc.txt](../Informe_Tarea2/evidence/release_drc.txt) |
| Comparación V1/R2 de 5773017 ciclos | [equivalence_v1_v2.log](../Informe_Tarea2/evidence/equivalence_v1_v2.log) |
| Equivalencia de raíces, 1006 entradas | [sqrt_equivalence_100MHz.log](../Informe_Tarea2/evidence/sqrt_equivalence_100MHz.log) |
| Área y timing aislados de CORDIC | [cordic_utilization_100MHz.rpt](../Informe_Tarea2/evidence/cordic_utilization_100MHz.rpt), [cordic_timing_100MHz.rpt](../Informe_Tarea2/evidence/cordic_timing_100MHz.rpt) |
| Área y timing aislados de la restauradora | [restoring_utilization.rpt](../Informe_Tarea2/evidence/restoring_utilization.rpt), [restoring_timing.rpt](../Informe_Tarea2/evidence/restoring_timing.rpt) |
| Integración CORDIC en R2 | [cordic_system_R2.log](../Informe_Tarea2/evidence/cordic_system_R2.log) |
| Procedencia de las mediciones | [revision_provenance.json](../Informe_Tarea2/evidence/revision_provenance.json), [release_summary.json](../Informe_Tarea2/evidence/release_summary.json) |

Para repetir las pruebas de módulos e integración, ejecutar `scripts/run_sim.ps1` como se indica en el README. Los registros entregados son `R2_tb_uart.log`, `R2_tb_bram.log`, `R2_tb_processing.log`, `R2_tb_display.log` y `R2_tb_integration.log` en la misma carpeta de evidencia.

La campaña física se reproduce con `matlab/verify_fpga.m`. El complemento `validation/` contiene `run_equivalence.ps1` para la comparación V1/R2, `compare_sqrt.tcl` para las raíces y `sim_cordic_system.tcl` para la integración de referencia. La captura usa `capture_ila.tcl` junto con `host_ila.m`; `analyze_evidence.py` comprueba sus CSV. Los argumentos y las instrucciones de instrumentación están en `Informe_Tarea2/README.md`.

## Alcance de las pruebas

Las mediciones físicas se realizaron en una tarjeta y una sesión. Los casos de CRC incorrecto, framing y solicitud truncada se ensayaron en simulación. No se evaluaron pérdida de lock durante una transacción, retención de datos tras reset, funcionamiento prolongado ni frecuencia máxima. La comparación V1/R2 cubre los escenarios simulados y las señales observadas. La versión de entrega tiene ILA desactivada y utiliza la raíz restauradora.

// Protocolo de palabras de 16 bits, byte bajo primero.
// 01 carga A, 02 carga B, 03 lee A, 04 lee B, 05 suma, 06 Manhattan, 07 producto.
module control_uart #(
    parameter int N = 1024,
    parameter int W = 10,
    parameter bit CON_PRODUCTO = 0
) (
    input  logic clk, reset,
    input  logic [7:0] rx_data,
    input  logic rx_ready, tx_busy,
    output wire [7:0] tx_data,
    output wire tx_start,
    output wire cargar_a, cargar_b, iniciar, avanzar, banco_b,
    output wire [W-1:0] dato,
    output logic [1:0] operacion,
    output logic [$clog2(N)-1:0] direccion,
    input  logic [W-1:0] entrada_leida,
    input  logic [W:0] suma_leida,
    input  logic [2*W+$clog2(N)-1:0] escalar,
    input  logic listo,
    output logic [7:0] leds
);
    typedef enum logic [3:0] {
        COMANDO, BYTE_BAJO, BYTE_ALTO, ARRANCAR, ESPERAR_RESULTADO,
        PREPARAR, ENVIAR, ESPERAR_TX
    } estado_t;
    typedef enum logic [1:0] {ENTRADA, SUMA, ESCALAR} fuente_t;

    estado_t estado;
    fuente_t fuente;
    logic seleccion_b;
    logic [7:0] bajo;
    logic [31:0] respuesta;
    logic [2:0] bytes_restantes;
    logic bloque_vectorial;

    assign cargar_a = (estado == BYTE_ALTO) && rx_ready && !seleccion_b;
    assign cargar_b = (estado == BYTE_ALTO) && rx_ready && seleccion_b;
    assign dato = W'({rx_data, bajo});
    assign iniciar = (estado == ARRANCAR);
    assign banco_b = seleccion_b;
    assign tx_data = respuesta[7:0];
    assign tx_start = (estado == ENVIAR) && !tx_busy;
    assign avanzar = (estado == ESPERAR_TX) && !tx_busy &&
                     (bytes_restantes == 1) && (direccion != N-1) &&
                     bloque_vectorial && (fuente == SUMA);

    always_ff @(posedge clk) begin
        if (reset) begin
            estado <= COMANDO;
            fuente <= ENTRADA;
            seleccion_b <= 1'b0;
            bajo <= '0;
            respuesta <= '0;
            bytes_restantes <= '0;
            bloque_vectorial <= 1'b0;
            direccion <= '0;
            operacion <= '0;
            leds <= '0;
        end else begin
            case (estado)
                COMANDO: if (rx_ready) begin
                    direccion <= '0;
                    case (rx_data)
                        8'h01, 8'h02: begin
                            seleccion_b <= (rx_data == 8'h02);
                            estado <= BYTE_BAJO;
                        end
                        8'h03, 8'h04: begin
                            seleccion_b <= (rx_data == 8'h04);
                            fuente <= ENTRADA;
                            estado <= PREPARAR;
                        end
                        8'h05, 8'h06, 8'h07: begin
                            if (rx_data == 8'h07 && !CON_PRODUCTO) begin
                                respuesta <= 32'hFF;
                                bytes_restantes <= 1;
                                bloque_vectorial <= 1'b0;
                                estado <= ENVIAR;
                            end else begin
                                operacion <= 2'(rx_data - 8'h05);
                                fuente <= (rx_data == 8'h05) ? SUMA : ESCALAR;
                                estado <= ARRANCAR;
                            end
                        end
                        default: begin
                            respuesta <= 32'hFF;
                            bytes_restantes <= 1;
                            bloque_vectorial <= 1'b0;
                            estado <= ENVIAR;
                        end
                    endcase
                end
                BYTE_BAJO: if (rx_ready) begin
                    bajo <= rx_data;
                    estado <= BYTE_ALTO;
                end
                BYTE_ALTO: if (rx_ready) begin
                    if (direccion == N-1) begin
                        respuesta <= 32'hAA;
                        bytes_restantes <= 1;
                        bloque_vectorial <= 1'b0;
                        estado <= ENVIAR;
                    end else begin
                        direccion <= direccion + 1'b1;
                        estado <= BYTE_BAJO;
                    end
                end
                ARRANCAR: estado <= ESPERAR_RESULTADO;
                ESPERAR_RESULTADO: if (listo)
                    estado <= PREPARAR;
                PREPARAR: begin
                    bloque_vectorial <= (fuente != ESCALAR);
                    bytes_restantes <= (fuente == ESCALAR) ? 4 : 2;
                    case (fuente)
                        ENTRADA: respuesta <= 32'(entrada_leida);
                        SUMA: begin
                            respuesta <= 32'(suma_leida);
                            leds <= 8'(suma_leida);
                        end
                        ESCALAR: begin
                            respuesta <= 32'(escalar);
                            leds <= 8'(escalar);
                        end
                        default: respuesta <= '0;
                    endcase
                    estado <= ENVIAR;
                end
                ENVIAR: if (!tx_busy)
                    estado <= ESPERAR_TX;
                ESPERAR_TX: if (!tx_busy) begin
                    if (bytes_restantes > 1) begin
                        respuesta <= respuesta >> 8;
                        bytes_restantes <= bytes_restantes - 1'b1;
                        estado <= ENVIAR;
                    end else if (bloque_vectorial && direccion != N-1) begin
                        direccion <= direccion + 1'b1;
                        estado <= PREPARAR;
                    end else begin
                        estado <= COMANDO;
                    end
                end
                default: estado <= COMANDO;
            endcase
        end
    end
endmodule

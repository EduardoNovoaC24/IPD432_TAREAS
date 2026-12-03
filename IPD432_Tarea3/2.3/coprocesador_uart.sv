// Integra uart_basic del Taller IP con el coprocesador de la actividad 2.1.
// W entre 1 y 15. El XDC define el reloj de entrada de 100 MHz.
module coprocesador_uart #(
    parameter int N = 1024,
    parameter int W = 10,
    parameter bit UNA_RESTA = 1,
    parameter bit CON_PRODUCTO = 0,
    parameter bit RELOJ_IP = 0,
    parameter int CLK_FREQUENCY = 100_000_000,
    parameter int BAUD_RATE = 115200
) (
    input  logic clk, resetN, rx,
    output wire tx,
    output wire [7:0] leds,
    output wire [6:0] seg,
    output wire [7:0] an,
    output wire dp
);
    wire clk_sistema, reloj_estable;
    if (RELOJ_IP) begin : con_clock_wizard
        reloj_del_sistema reloj (
            .clk_in1(clk), .reset(!resetN), .clk_out1(clk_sistema), .locked(reloj_estable)
        );
    end else begin : con_reloj_directo
        assign clk_sistema = clk;
        assign reloj_estable = 1'b1;
    end

    // Espera que el reloj esté estable antes de sacar el sistema de reset.
    (* ASYNC_REG = "TRUE" *) logic [1:0] reset_sync = 2'b11;
    always_ff @(posedge clk_sistema) begin
        reset_sync <= {reset_sync[0], !resetN || !reloj_estable};
    end
    wire reset = reset_sync[1];

    wire [7:0] rx_data, tx_data;
    wire rx_ready, tx_busy, tx_start;
    wire cargar_a, cargar_b, iniciar, avanzar, banco_b, listo, ocupado;
    wire [1:0] operacion;
    wire [$clog2(N)-1:0] direccion;
    wire [W-1:0] dato, entrada_leida;
    wire [W:0] suma_leida;
    wire [2*W+$clog2(N)-1:0] escalar;

    uart_basic #(.CLK_FREQUENCY(CLK_FREQUENCY), .BAUD_RATE(BAUD_RATE)) serial (
        .clk(clk_sistema), .reset(reset), .rx(rx), .rx_data(rx_data), .rx_ready(rx_ready),
        .tx(tx), .tx_start(tx_start), .tx_data(tx_data), .tx_busy(tx_busy)
    );
    control_uart #(.N(N), .W(W), .CON_PRODUCTO(CON_PRODUCTO)) protocolo (
        .clk(clk_sistema), .reset(reset), .rx_data(rx_data), .rx_ready(rx_ready),
        .tx_data(tx_data), .tx_start(tx_start), .tx_busy(tx_busy),
        .cargar_a(cargar_a), .cargar_b(cargar_b), .iniciar(iniciar),
        .avanzar(avanzar), .banco_b(banco_b), .dato(dato), .operacion(operacion),
        .direccion(direccion), .entrada_leida(entrada_leida),
        .suma_leida(suma_leida), .escalar(escalar), .listo(listo), .leds(leds)
    );
    coprocesador_clase #(
        .N(N), .W(W), .PIPELINE(0), .UNA_RESTA(UNA_RESTA),
        .CON_PRODUCTO(CON_PRODUCTO), .LEER_ENTRADAS(1)
    ) calculo (
        .clk(clk_sistema), .reset(reset), .cargar_a(cargar_a), .cargar_b(cargar_b),
        .iniciar(iniciar), .avanzar(avanzar), .dato(dato), .operacion(operacion),
        .banco_b(banco_b), .direccion(direccion), .entrada_leida(entrada_leida),
        .suma_leida(suma_leida), .escalar(escalar), .listo(listo), .ocupado(ocupado)
    );

    // Controlador decimal reutilizado sin cambios de IPD432_Tarea2.
    wire actualizar_display = listo && ((operacion == 2'd1) ||
                                         (CON_PRODUCTO && operacion == 2'd2));
    wire apagar_display = listo && (operacion == 2'd0);

    display_decimal #(.CLK_HZ(CLK_FREQUENCY)) display_unit (
        .clk(clk_sistema), .rst(reset), .update(actualizar_display),
        .clear(apagar_display), .value(32'(escalar)),
        .seg(seg), .an(an), .dp(dp), .page_high()
    );
endmodule

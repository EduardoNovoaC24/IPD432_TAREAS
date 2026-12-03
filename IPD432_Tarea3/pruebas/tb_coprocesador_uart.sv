`timescale 1ns/1ps
module tb_coprocesador_uart #(
    parameter int N = 4,
    parameter int W = 10,
    parameter bit CON_PRODUCTO = 1,
    parameter int BAUD_RATE = 115200
);
    localparam int BIT_NS = 1_000_000_000 / BAUD_RATE;
    logic clk = 0;
    always #5 clk = !clk;
    logic resetN = 0;
    logic rx = 1;
    wire tx;
    wire [7:0] leds, recibido;
    wire pulso;
    logic [7:0] cola [0:2*N+4];
    int escritos = 0, leidos = 0;
    int a_ref [0:N-1];
    int b_ref [0:N-1];
    int manhattan = 0;
    int producto = 0;

    coprocesador_uart #(
        .N(N), .W(W), .CON_PRODUCTO(CON_PRODUCTO), .BAUD_RATE(BAUD_RATE)
    ) dut (.clk(clk), .resetN(resetN), .rx(rx), .tx(tx), .leds(leds),
           .seg(), .an(), .dp());

    uart_basic #(.CLK_FREQUENCY(100_000_000), .BAUD_RATE(BAUD_RATE)) host_rx (
        .clk(clk), .reset(!resetN), .rx(tx), .rx_data(recibido),
        .rx_ready(pulso), .tx(), .tx_start(1'b0), .tx_data(8'b0), .tx_busy()
    );
    always @(negedge clk) begin
        if (pulso) begin
            cola[escritos % (2*N+5)] = recibido;
            escritos++;
        end
    end

    task automatic enviar(input logic [7:0] byte_tx);
        rx = 0;
        #(BIT_NS);
        for (int i = 0; i < 8; i++) begin
            rx = byte_tx[i];
            #(BIT_NS);
        end
        rx = 1;
        #(BIT_NS);
    endtask

    task automatic revisar(input logic [31:0] palabra, input int cantidad);
        for (int i = 0; i < cantidad; i++) begin
            wait (escritos > leidos);
            if (cola[leidos % (2*N+5)] !== palabra[8*i +: 8])
                $fatal(1, "UART byte %0d: recibido %h, esperado %h",
                       leidos, cola[leidos % (2*N+5)], palabra[8*i +: 8]);
            leidos++;
        end
    endtask

    // El tiempo de espera cubre la transferencia de palabras de todo el ensayo.
    initial begin
        #(130 * BIT_NS * N + 300 * BIT_NS);
        $fatal(1, "Timeout UART después de %0d bytes", leidos);
    end

    initial begin
        #100;
        resetN = 1;
        #100;
        for (int i = 0; i < N; i++) begin
            a_ref[i] = (16'h035C + 97*i) & ((1 << W)-1);
            b_ref[i] = (16'h024B + 131*i) & ((1 << W)-1);
            manhattan += (a_ref[i] >= b_ref[i]) ? a_ref[i]-b_ref[i] : b_ref[i]-a_ref[i];
            producto += a_ref[i]*b_ref[i];
        end
        enviar(8'h01);
        for (int i = 0; i < N; i++) begin
            enviar(a_ref[i][7:0]);
            enviar(a_ref[i][15:8]);
        end
        revisar(32'hAA, 1);
        enviar(8'h02);
        for (int i = 0; i < N; i++) begin
            enviar(b_ref[i][7:0]);
            enviar(b_ref[i][15:8]);
        end
        revisar(32'hAA, 1);

        enviar(8'h03);
        for (int i = 0; i < N; i++) revisar(a_ref[i], 2);
        enviar(8'h04);
        for (int i = 0; i < N; i++) revisar(b_ref[i], 2);
        enviar(8'h05);
        for (int i = 0; i < N; i++) revisar(a_ref[i]+b_ref[i], 2);
        enviar(8'h06);
        revisar(manhattan, 4);
        enviar(8'h07);
        if (CON_PRODUCTO)
            revisar(producto, 4);
        else
            revisar(32'hFF, 1);
        $display("PASS UART N=%0d W=%0d BAUD=%0d PRODUCTO=%0d, lectura A/B, suma, Manhattan y comando 07",
                 N, W, BAUD_RATE, CON_PRODUCTO);
        $finish;
    end
endmodule

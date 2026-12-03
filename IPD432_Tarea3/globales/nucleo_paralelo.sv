module diferencia_absoluta #(
    parameter int W = 8,
    parameter bit UNA_RESTA = 0
) (
    input  logic [W-1:0] a, b,
    output wire [W-1:0] diferencia
);
    wire a_mayor = (a >= b);
    if (UNA_RESTA) begin : seleccionar_antes
        wire [W-1:0] mayor = a_mayor ? a : b;
        wire [W-1:0] menor = a_mayor ? b : a;
        assign diferencia = mayor - menor;
    end else begin : seleccionar_despues
        wire [W-1:0] a_menos_b = a - b;
        wire [W-1:0] b_menos_a = b - a;
        assign diferencia = a_mayor ? a_menos_b : b_menos_a;
    end
endmodule

module nucleo_paralelo #(
    parameter int N = 4,
    parameter int W = 8,
    parameter bit PIPELINE = 0,
    parameter bit UNA_RESTA = 0,
    parameter bit CON_PRODUCTO = 0
) (
    input  logic clk, reset, iniciar_manhattan, iniciar_producto,
    input  logic [W-1:0] a [0:N-1],
    input  logic [W-1:0] b [0:N-1],
    output wire [W:0] suma [0:N-1],
    output wire [W+$clog2(N)-1:0] distancia,
    output wire [2*W+$clog2(N)-1:0] producto_punto,
    output wire manhattan_valida, producto_valido
);
    wire [W-1:0] diferencias [0:N-1];
    for (genvar i = 0; i < N; i++) begin : elemento
        assign suma[i] = {1'b0, a[i]} + {1'b0, b[i]};
        diferencia_absoluta #(.W(W), .UNA_RESTA(UNA_RESTA)) diferencia (
            .a(a[i]), .b(b[i]), .diferencia(diferencias[i])
        );
    end
    arbol_reduccion #(.N(N), .W(W), .PIPELINE(PIPELINE)) arbol_manhattan (
        .clk(clk), .reset(reset), .iniciar(iniciar_manhattan),
        .din(diferencias), .total(distancia), .valido(manhattan_valida)
    );

    if (CON_PRODUCTO) begin : con_producto
        wire [2*W-1:0] productos [0:N-1];
        for (genvar i = 0; i < N; i++) begin : elemento
            assign productos[i] = a[i] * b[i];
        end
        arbol_reduccion #(.N(N), .W(2*W), .PIPELINE(PIPELINE)) arbol_producto (
            .clk(clk), .reset(reset), .iniciar(iniciar_producto),
            .din(productos), .total(producto_punto), .valido(producto_valido)
        );
    end else begin : sin_producto
        assign producto_punto = '0;
        assign producto_valido = 1'b0;
    end
endmodule

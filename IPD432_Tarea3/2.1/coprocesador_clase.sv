// Bloques negros de la figura 1. Operación: 0 suma, 1 Manhattan, 2 producto.
module coprocesador_clase #(
    parameter int N = 128,
    parameter int W = 12,
    parameter bit PIPELINE = 0,
    parameter bit UNA_RESTA = 0,
    parameter bit CON_PRODUCTO = 0,
    parameter bit LEER_ENTRADAS = 0
) (
    input  logic clk, reset, cargar_a, cargar_b, iniciar, avanzar,
    input  logic [W-1:0] dato,
    input  logic [1:0] operacion,
    input  logic banco_b,
    input  logic [$clog2(N)-1:0] direccion,
    output wire [W-1:0] entrada_leida,
    output wire [W:0] suma_leida,
    output logic [2*W+$clog2(N)-1:0] escalar,
    output logic listo, ocupado
);
    wire [W-1:0] a [0:N-1];
    wire [W-1:0] b [0:N-1];
    wire [W:0] suma [0:N-1];
    wire [W+$clog2(N)-1:0] distancia;
    wire [2*W+$clog2(N)-1:0] producto;
    wire manhattan_valida, producto_valido;
    wire arrancar = iniciar && !ocupado && !reset;
    wire cargar_suma = arrancar && (operacion == 0);
    wire calcular_manhattan = arrancar && (operacion == 1);
    wire calcular_producto = arrancar && (operacion == 2) && CON_PRODUCTO;

    registro_sipo #(.N(N), .W(W)) memoria_a (
        .clk(clk), .reset(reset), .cargar(cargar_a && !ocupado),
        .dato(dato), .vector(a)
    );
    registro_sipo #(.N(N), .W(W)) memoria_b (
        .clk(clk), .reset(reset), .cargar(cargar_b && !ocupado),
        .dato(dato), .vector(b)
    );
    nucleo_paralelo #(
        .N(N), .W(W), .PIPELINE(PIPELINE), .UNA_RESTA(UNA_RESTA),
        .CON_PRODUCTO(CON_PRODUCTO)
    ) nucleo (
        .clk(clk), .reset(reset), .iniciar_manhattan(calcular_manhattan),
        .iniciar_producto(calcular_producto), .a(a), .b(b), .suma(suma),
        .distancia(distancia), .producto_punto(producto),
        .manhattan_valida(manhattan_valida), .producto_valido(producto_valido)
    );
    registro_piso #(.N(N), .W(W+1)) memoria_suma (
        .clk(clk), .reset(reset), .cargar(cargar_suma), .avanzar(avanzar),
        .paralelo(suma), .palabra(suma_leida)
    );

    if (LEER_ENTRADAS) begin : lectura
        assign entrada_leida = banco_b ? b[direccion] : a[direccion];
    end else begin : sin_lectura
        assign entrada_leida = '0;
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            escalar <= '0;
            listo <= 1'b0;
            ocupado <= 1'b0;
        end else begin
            listo <= 1'b0;
            if (calcular_manhattan || calcular_producto)
                ocupado <= 1'b1;

            if (cargar_suma) begin
                listo <= 1'b1;
            end else if (manhattan_valida) begin
                escalar <= {{W{1'b0}}, distancia};
                listo <= 1'b1;
                ocupado <= 1'b0;
            end else if (producto_valido) begin
                escalar <= producto;
                listo <= 1'b1;
                ocupado <= 1'b0;
            end
        end
    end
endmodule

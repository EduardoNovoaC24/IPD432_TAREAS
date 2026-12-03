// Adaptación de código_adder_tree_procedural.sv y de la clase 08.
// N es una potencia de dos, mayor o igual a 2.
module arbol_reduccion #(
    parameter int N = 4,
    parameter int W = 8,
    parameter bit PIPELINE = 0
) (
    input  logic clk, reset, iniciar,
    input  logic [W-1:0] din [0:N-1],
    output wire [W+$clog2(N)-1:0] total,
    output wire valido
);
    localparam int LEVELS = $clog2(N);
    localparam int R = W + LEVELS;
    wire [R-1:0] stage [0:LEVELS][0:N-1];

    for (genvar i = 0; i < N; i++) begin : entradas
        assign stage[0][i] = R'(din[i]);
    end

    for (genvar l = 1; l <= LEVELS; l++) begin : nivel
        for (genvar i = 0; i < (N >> l); i++) begin : pareja
            if (PIPELINE) begin : con_registro
                logic [R-1:0] parcial;
                always_ff @(posedge clk)
                    parcial <= stage[l-1][2*i] + stage[l-1][2*i+1];
                assign stage[l][i] = parcial;
            end else begin : combinacional
                assign stage[l][i] = stage[l-1][2*i] + stage[l-1][2*i+1];
            end
        end
    end

    assign total = stage[LEVELS][0];

    if (PIPELINE) begin : validez_pipeline
        logic [LEVELS-1:0] validos;
        always_ff @(posedge clk) begin
            if (reset) begin
                validos <= '0;
            end else begin
                validos[0] <= iniciar;
                for (int l = 1; l < LEVELS; l++)
                    validos[l] <= validos[l-1];
            end
        end
        assign valido = validos[LEVELS-1];
    end else begin : validez_combinacional
        assign valido = iniciar;
    end
endmodule

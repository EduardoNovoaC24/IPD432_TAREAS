// Carga todos los resultados a la vez. El índice selecciona una palabra.
// Avanzar cambia el índice, de modo que las palabras salen en orden.
module registro_piso #(
    parameter int N = 4,
    parameter int W = 9
) (
    input  logic clk, reset, cargar, avanzar,
    input  logic [W-1:0] paralelo [0:N-1],
    output wire [W-1:0] palabra
);
    logic [$clog2(N)-1:0] indice;
    logic [W-1:0] palabras [0:N-1];

    always_ff @(posedge clk) begin
        if (reset)
            indice <= '0;
        else if (cargar)
            indice <= '0;
        else if (avanzar)
            indice <= indice + 1'b1;

        if (cargar) begin
            for (int i = 0; i < N; i++)
                palabras[i] <= paralelo[i];
        end
    end
    assign palabra = palabras[indice];
endmodule

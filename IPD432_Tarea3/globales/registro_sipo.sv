// Adaptación del registro de desplazamiento de la guía ELO212, §3.2–3.3.
// En la práctica entra un bit. Aquí entra una palabra de W bits.
module registro_sipo #(
    parameter int N = 4,
    parameter int W = 8
) (
    input  logic clk, reset, cargar,
    input  logic [W-1:0] dato,
    output logic [W-1:0] vector [0:N-1]
);
    always_ff @(posedge clk) begin
        if (reset) begin
            for (int i = 0; i < N; i++)
                vector[i] <= '0;
        end else if (cargar) begin
            for (int i = 0; i < N-1; i++)
                vector[i] <= vector[i+1];
            vector[N-1] <= dato;
        end
    end
endmodule

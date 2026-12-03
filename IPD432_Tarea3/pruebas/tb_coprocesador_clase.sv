`timescale 1ns/1ps
module tb_coprocesador_clase #(
    parameter int N = 4,
    parameter int W = 8,
    parameter bit PIPELINE = 0,
    parameter bit UNA_RESTA = 0,
    parameter bit CON_PRODUCTO = 0
);
    logic clk = 0;
    always #5 clk = !clk;
    logic reset = 1, cargar_a = 0, cargar_b = 0, iniciar = 0, avanzar = 0;
    logic [1:0] operacion = 0;
    logic [W-1:0] dato = 0;
    wire [W:0] suma_leida;
    wire [2*W+$clog2(N)-1:0] escalar;
    wire listo, ocupado;

    coprocesador_clase #(
        .N(N), .W(W), .PIPELINE(PIPELINE), .UNA_RESTA(UNA_RESTA),
        .CON_PRODUCTO(CON_PRODUCTO)
    ) dut (
        .clk(clk), .reset(reset), .cargar_a(cargar_a), .cargar_b(cargar_b),
        .iniciar(iniciar), .avanzar(avanzar), .dato(dato), .operacion(operacion),
        .banco_b(1'b0), .direccion({$clog2(N){1'b0}}), .entrada_leida(),
        .suma_leida(suma_leida), .escalar(escalar), .listo(listo), .ocupado(ocupado)
    );

    localparam int MAX = (1 << W) - 1;
    int a_ref [0:N-1];
    int b_ref [0:N-1];

    task automatic cargar_vectores;
        cargar_a = 1;
        for (int i = 0; i < N; i++) begin
            dato = W'(a_ref[i]);
            @(negedge clk);
        end
        cargar_a = 0;
        cargar_b = 1;
        for (int i = 0; i < N; i++) begin
            dato = W'(b_ref[i]);
            @(negedge clk);
        end
        cargar_b = 0;
    endtask

    task automatic ejecutar(input logic [1:0] op);
        int ciclos;
        ciclos = 1;
        operacion = op;
        iniciar = 1;
        @(negedge clk);
        iniciar = 0;
        while (listo !== 1'b1 && ciclos <= $clog2(N)+1) begin
            @(negedge clk);
            ciclos++;
        end
        if (listo !== 1'b1 || ocupado !== 1'b0 ||
            ciclos != ((PIPELINE && op != 0) ? $clog2(N)+1 : 1))
            $fatal(1, "Control incorrecto, op=%0d, ciclos=%0d", op, ciclos);
    endtask

    task automatic verificar(input string nombre);
        longint esperado_dist = 0;
        longint esperado_prod = 0;
        int delta;
        cargar_vectores();
        ejecutar(0);
        for (int i = 0; i < N; i++) begin
            if (suma_leida !== (W+1)'(a_ref[i] + b_ref[i]))
                $fatal(1, "%s: suma[%0d]=%0d esperada=%0d",
                       nombre, i, suma_leida, a_ref[i] + b_ref[i]);
            delta = a_ref[i] - b_ref[i];
            esperado_dist += (delta < 0) ? -delta : delta;
            esperado_prod += longint'(a_ref[i]) * b_ref[i];
            avanzar = 1;
            @(negedge clk);
        end
        avanzar = 0;
        ejecutar(1);
        if (escalar !== (2*W+$clog2(N))'(esperado_dist))
            $fatal(1, "%s: Manhattan=%0d esperada=%0d", nombre, escalar, esperado_dist);
        if (CON_PRODUCTO) begin
            ejecutar(2);
            if (escalar !== (2*W+$clog2(N))'(esperado_prod))
                $fatal(1, "%s: producto=%0d esperado=%0d", nombre, escalar, esperado_prod);
        end
        $display("PASS %s | Manhattan=%0d | referencia producto=%0d",
                 nombre, esperado_dist, esperado_prod);
    endtask

    initial begin
        repeat (2) @(negedge clk);
        reset = 0;
        for (int i = 0; i < N; i++) begin
            a_ref[i] = (17*i + 3) & MAX;
            b_ref[i] = (107*i + 9) & MAX;
        end
        verificar("valores variados");
        for (int i = 0; i < N; i++) begin
            a_ref[i] = MAX;
            b_ref[i] = MAX;
        end
        verificar("ambos al maximo");
        for (int i = 0; i < N; i++) b_ref[i] = 0;
        verificar("maximo contra cero");
        for (int i = 0; i < N; i++) begin
            a_ref[i] = 0;
            b_ref[i] = MAX;
        end
        verificar("cero contra maximo");
        $display("PASS FINAL N=%0d W=%0d PIPELINE=%0d UNA_RESTA=%0d PRODUCTO=%0d",
                 N, W, PIPELINE, UNA_RESTA, CON_PRODUCTO);
        $finish;
    end
endmodule

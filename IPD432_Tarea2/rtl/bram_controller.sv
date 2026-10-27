`timescale 1ns/1ps
module bram_controller(input logic clk,wr_en,mem_select,rd_en,compute_en,
 input logic [9:0] wr_addr,rd_addr,compute_addr,input logic [10:0] wr_data,
 output logic [10:0] rd_data,a_data,b_data);
 logic [10:0] unused_a,unused_b;
 wire [9:0] read_address=compute_en?compute_addr:rd_addr;
 vector_bram a(.clka(clk),.ena(wr_en&&!mem_select),.wea(wr_en&&!mem_select),
 .addra(wr_addr),.dina(wr_data),.douta(unused_a),.clkb(clk),
 .enb(compute_en||(rd_en&&!mem_select)),.web(1'b0),.addrb(read_address),.dinb(11'b0),.doutb(a_data));
 vector_bram b(.clka(clk),.ena(wr_en&&mem_select),.wea(wr_en&&mem_select),
 .addra(wr_addr),.dina(wr_data),.douta(unused_b),.clkb(clk),
 .enb(compute_en||(rd_en&&mem_select)),.web(1'b0),.addrb(read_address),.dinb(11'b0),.doutb(b_data));
 assign rd_data=mem_select?b_data:a_data;
endmodule

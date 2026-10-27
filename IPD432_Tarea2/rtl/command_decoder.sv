`timescale 1ns/1ps
module command_decoder(input logic [7:0] opcode,mem_id,input logic [15:0] length,
 output logic legal,is_write,mem_select);
 always_comb begin
   is_write=opcode==1; mem_select=mem_id[0];
   legal=(opcode==1&&mem_id<=1&&length>=1&&length<=1024) ||
     (opcode==2&&mem_id<=1&&length==0) || (opcode>=3&&opcode<=8&&mem_id==0&&length==0);
 end
endmodule

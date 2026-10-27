`timescale 1ns/1ps
// Simulation-only BMG contract. Never add this file to synthesis.
module vector_bram(input clka,ena,wea,input [9:0] addra,input [10:0] dina,output logic [10:0] douta,
 input clkb,enb,web,input [9:0] addrb,input [10:0] dinb,output logic [10:0] doutb);
 logic [10:0] mem[0:1023];
 always @(posedge clka) if(ena) begin if(wea) mem[addra]<=dina; douta<=wea?dina:mem[addra]; end
 always @(posedge clkb) if(enb) begin if(web) mem[addrb]<=dinb; doutb<=mem[addrb]; end
endmodule

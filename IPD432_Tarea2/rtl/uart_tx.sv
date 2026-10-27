`timescale 1ns/1ps
module uart_tx #(parameter integer CLKS_PER_BIT=868)(
 input logic clk,rst,valid, input logic [7:0] data,
 output logic ready,tx
);
 logic [9:0] frame;
 logic [3:0] bit_index;
 integer count;
 typedef enum logic {IDLE,SEND} state_t;
 state_t state,next_state;
 assign ready=state==IDLE;
 assign tx=state==SEND ? frame[bit_index] : 1'b1;
 always_comb begin
   next_state=state;
   case(state)
     IDLE: if(valid) next_state=SEND;
     SEND: if(count==0 && bit_index==9) next_state=IDLE;
     default: next_state=IDLE;
   endcase
 end
 always_ff @(posedge clk) begin
   if(rst) state<=IDLE; else state<=next_state;
 end
 always_ff @(posedge clk) begin
   if(rst) begin frame<=10'h3ff; bit_index<=0; count<=0; end
   else if(state==IDLE) begin
     if(valid) begin frame<={1'b1,data,1'b0}; bit_index<=0; count<=CLKS_PER_BIT-1; end
   end else if(count!=0) count<=count-1;
   else if(bit_index!=9) begin bit_index<=bit_index+1; count<=CLKS_PER_BIT-1; end
 end
endmodule

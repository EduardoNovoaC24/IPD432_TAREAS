`timescale 1ns/1ps
module processing_core #(parameter integer USE_CORDIC=0)(input logic clk,rst,start,input logic [7:0] opcode,
 output logic busy,done,mem_en,output logic [9:0] mem_addr,input logic [10:0] a_data,b_data,
 input logic result_en,input logic [9:0] result_addr,output logic [11:0] result_data,
 output logic [31:0] scalar,cycles,radicand_debug,
 output logic scalar_valid,display_clear,output logic [31:0] display_value);
 typedef enum logic [3:0] {IDLE,ISSUE,WAIT_RAM,LATCH,EXEC,ACC,SQSTART,SQWAIT} state_t;
 state_t state, next_state;
 logic [7:0] operation;
 logic [9:0] index;
 logic [10:0] a,b,difference;
 logic [11:0] pair_sum;
 logic [21:0] product;
 logic [31:0] accumulator,ticks,term;
 (* ram_style="block" *) logic [11:0] results[0:1023];
 logic sqbusy,sqdone;
 logic [23:0] sqroot;
 assign busy=state!=IDLE; assign mem_en=state==ISSUE; assign mem_addr=index;
 assign difference=a>=b ? a-b:b-a;
 assign term=(operation==5)?{21'd0,difference}:{10'd0,product};
 generate if(USE_CORDIC) begin:reference_version
   wire [31:0] cordic_out;
   cordic_reference sqrt_ip(.aclk(clk),.s_axis_cartesian_tvalid(state==SQSTART),
     .s_axis_cartesian_tdata({accumulator,16'd0}),.m_axis_dout_tvalid(sqdone),.m_axis_dout_tdata(cordic_out));
   assign sqroot=cordic_out[23:0];
   assign sqbusy=state==SQWAIT;
 end else begin:final_version
   sqrt_restoring sqrt_unit(clk,rst,state==SQSTART,{accumulator,16'd0},sqbusy,sqdone,sqroot);
 end endgenerate
 // FSM: combinational next state, state register, and registered datapath.
 always_comb begin
   next_state=state;
   case(state)
     IDLE: if(start) next_state=ISSUE;
     ISSUE: next_state=WAIT_RAM;
     WAIT_RAM: next_state=LATCH;
     LATCH: next_state=EXEC;
     EXEC: next_state=ACC;
     ACC: if(index==1023) next_state=operation==6?SQSTART:IDLE;
          else next_state=ISSUE;
     SQSTART: next_state=SQWAIT;
     SQWAIT: if(sqdone) next_state=IDLE;
     default: next_state=IDLE;
   endcase
 end
 always_ff @(posedge clk) begin
   if(rst) state<=IDLE; else state<=next_state;
 end
 // Synchronous result RAM read is independent of the FSM state register.
 always_ff @(posedge clk) if(result_en) result_data<=results[result_addr];
 always_ff @(posedge clk) begin
   if(rst) begin operation<=0; index<=0; a<=0; b<=0; pair_sum<=0;
     product<=0; accumulator<=0; ticks<=0; cycles<=0; scalar<=0; done<=0;
     scalar_valid<=0; display_clear<=0; display_value<=0; radicand_debug<=0;
   end else begin
     done<=0; scalar_valid<=0; display_clear<=0;
     if(state!=IDLE) ticks<=ticks+1;
     case(state)
       IDLE: if(start) begin
         operation<=opcode; index<=0; accumulator<=0; ticks<=0; display_clear<=1;
       end
       LATCH: begin a<=a_data; b<=b_data; end
       EXEC: begin
         pair_sum<={1'b0,a}+{1'b0,b};
         if(operation==6) product<=difference*difference; else product<=a*b;
       end
       ACC: begin
         if(operation==3||operation==4) results[index]<=pair_sum;
         else accumulator<=accumulator+term;
         if(index==1023) begin
           if(operation==6) radicand_debug<=accumulator+term;
           else begin
             if(operation>=5) begin
               scalar<=accumulator+term; scalar_valid<=1; display_value<=accumulator+term;
             end
             cycles<=ticks+1; done<=1;
           end
         end else index<=index+1;
       end
       SQWAIT: if(sqdone) begin
         scalar<={8'd0,sqroot}; display_value<={16'd0,sqroot[23:8]};
         scalar_valid<=1; cycles<=ticks+1; done<=1;
       end
       default: ;
     endcase
   end
 end
endmodule

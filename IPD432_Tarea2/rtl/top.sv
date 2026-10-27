`timescale 1ns/1ps
module top #(parameter integer CLK_HZ=100000000,DEBUG_ILA=0,USE_CORDIC=0)(
 input logic CLK100MHZ,UART_TXD_IN,output logic UART_RXD_OUT,
 output logic [6:0] SEG,output logic [7:0] AN,output logic DP,LED_PAGE);
 logic clk,locked,scalar_valid,display_clear,core_start,core_done;
 logic [31:0] display_value,core_cycles,core_radicand;
 (* ASYNC_REG="TRUE" *) logic [2:0] reset_pipe=3'b111;
 clk_wiz_sys clock_ip(.clk_in1(CLK100MHZ),.clk_out1(clk),.reset(1'b0),.locked(locked));
 always_ff @(posedge clk or negedge locked)
   if(!locked) reset_pipe<=3'b111; else reset_pipe<={reset_pipe[1:0],1'b0};
 device_core #(.CLKS_PER_BIT((CLK_HZ+57600)/115200),.GAP_TIMEOUT(CLK_HZ),.USE_CORDIC(USE_CORDIC)) core(
 .clk(clk),.rst(reset_pipe[2]),.uart_rxd(UART_TXD_IN),.uart_txd(UART_RXD_OUT),.*);
 display_decimal #(.CLK_HZ(CLK_HZ)) display_unit(.clk(clk),.rst(reset_pipe[2]),
 .update(scalar_valid),.clear(display_clear),.value(display_value),.seg(SEG),.an(AN),.dp(DP),.page_high(LED_PAGE));
 generate if(DEBUG_ILA) begin:debug_build
   ila_latency analyzer(.clk(clk),.probe0(core_start),.probe1(core_done),.probe2(core_cycles),.probe3(core_radicand));
 end endgenerate
endmodule

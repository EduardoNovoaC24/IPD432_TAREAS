`timescale 1ns/1ps
module device_core #(parameter integer CLKS_PER_BIT=868,GAP_TIMEOUT=100000000,USE_CORDIC=0)(
 input logic clk,rst,uart_rxd,output logic uart_txd,
 output logic scalar_valid,display_clear,output logic [31:0] display_value,
 output logic core_start,core_done,output logic [31:0] core_cycles,core_radicand);
 logic [7:0] rx_data,tx_data,core_opcode;
 logic rx_valid,rx_error,tx_valid,tx_ready,wr_en,rd_en,mem_select;
 logic [9:0] wr_addr,rd_addr,compute_addr,result_addr;
 logic [10:0] wr_data,rd_data,a_data,b_data;
 logic compute_en,result_en,core_busy,io_clear,processor_clear;
 logic [11:0] result_data;
 logic [31:0] scalar;
 assign display_clear=io_clear||processor_clear;
 uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) rx(clk,rst,uart_rxd,rx_data,rx_valid,rx_error);
 uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) tx(clk,rst,tx_valid,tx_data,tx_ready,uart_txd);
 communication_controller #(.GAP_TIMEOUT(GAP_TIMEOUT)) control(.*);
 bram_controller memories(.*);
 processing_core #(.USE_CORDIC(USE_CORDIC)) processor(.clk(clk),.rst(rst),.start(core_start),.opcode(core_opcode),
 .busy(core_busy),.done(core_done),.mem_en(compute_en),.mem_addr(compute_addr),
 .a_data(a_data),.b_data(b_data),.result_en(result_en),.result_addr(result_addr),.result_data(result_data),
 .scalar(scalar),.cycles(core_cycles),.radicand_debug(core_radicand),.scalar_valid(scalar_valid),
 .display_clear(processor_clear),.display_value(display_value));
endmodule

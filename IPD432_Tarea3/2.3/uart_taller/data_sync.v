/*
 * data_sync.v
 * 2017/05/13 - Felipe Veas <felipe.veasv at usm.cl>
 *
 * This module synchronizes the input with respect the clock signal
 * and filters short spikes on the input line.
 */

`timescale 1ns / 1ps

module data_sync
(
	input clk,
	input in,
	output reg stable_out
);

	/* UART idle is high. Adaptation for deterministic startup in XSim. */
	(* ASYNC_REG = "TRUE" *) reg [1:0] in_sync_sr = 2'b11;
	reg [1:0] sync_counter = 2'b11;
	initial stable_out = 1'b1;

	always @(posedge clk) begin
		in_sync_sr <= {in, in_sync_sr[1]};

		if (in_sync_sr[0] && sync_counter != 2'b11)
			sync_counter <= sync_counter + 1'b1;
		else if (!in_sync_sr[0] && sync_counter != 2'b00)
			sync_counter <= sync_counter - 1'b1;

		/* Keep the previous output between the counter limits. */
		if (sync_counter == 2'b00)
			stable_out <= 1'b0;
		else if (sync_counter == 2'b11)
			stable_out <= 1'b1;
	end

endmodule

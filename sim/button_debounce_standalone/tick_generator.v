`timescale 1ns / 1ps


//1Khz
module tick_generator #(parameter THRESHOLD = 1_000_000)(
	input clk,
	input rst,
	output reg o_tick
    );

	reg [$clog2(THRESHOLD) -1 : 0] tick_cnt;
	always @(posedge clk, posedge rst) begin
		if(rst) begin
			tick_cnt <= 0;
			o_tick <= 0;
		end else begin
			if(tick_cnt == THRESHOLD - 1) begin
				o_tick <= 1;
				tick_cnt <= 0;
			end else begin
				o_tick <= 0;
				tick_cnt <= tick_cnt + 1;
			end
		end
	end

endmodule

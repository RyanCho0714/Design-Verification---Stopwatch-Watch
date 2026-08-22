`timescale 1ns / 1ps



module Top_System(
	input clk,
	input rst,
	input i_btn,
	output o_btn	
    );

	button_debounce U_BTN_DEBOUNCE(
		.clk(clk),
		.rst(rst),
		.i_tick(o_tick),
		.i_btn(i_btn),
		.o_btn(o_btn)
    );

	tick_generator #(.THRESHOLD(100_000)) U_TICK_GEN(
		.clk(clk),
		.rst(rst),
		.o_tick(o_tick)
    );
endmodule

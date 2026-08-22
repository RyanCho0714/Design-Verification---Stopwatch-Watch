`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/04/16 10:17:27
// Design Name: 
// Module Name: stopwatch_datapath
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module stopwatch_datapath #(
	parameter MSEC_WIDTH = 7, 
	SEC_WIDTH = 6, 
	MIN_WIDTH = 6, 
	HOUR_WIDTH = 5
)(
	input clk,
	input rst,
	input i_runstop,
	input i_clear,
	input i_mode,
	output [MSEC_WIDTH-1:0] msec,
	output [SEC_WIDTH-1:0] sec,
	output [MIN_WIDTH-1:0] min,
	output [HOUR_WIDTH-1:0] hour
    );

wire w_tick_100hz, w_sec_tick, w_min_tick, w_hour_tick;



//hour
tick_counter #(
	.TIMES (24), 
	.BIT_WIDTH (HOUR_WIDTH)
) U_HOUR_TICK_COUNTER(
	.clk(clk),
	.rst(rst),
	.i_runstop(i_runstop),
	.i_tick(w_hour_tick), //from min o_tick
	.i_clear(i_clear),
	.i_mode(i_mode),

	.time_counter(hour),
	.o_tick()
);


//min
tick_counter #(
	.TIMES (60), 
	.BIT_WIDTH (MIN_WIDTH)
) U_MIN_TICK_COUNTER(
	.clk(clk),
	.rst(rst),
	.i_runstop(i_runstop),
	.i_tick(w_min_tick), //from sec o_tick
	.i_clear(i_clear),
	.i_mode(i_mode),

	.time_counter(min),
	.o_tick(w_hour_tick)
);



//sec
tick_counter #(
	.TIMES (60), 
	.BIT_WIDTH (SEC_WIDTH)
) U_SEC_TICK_COUNTER(
	.clk(clk),
	.rst(rst),
	.i_runstop(i_runstop),
	.i_tick(w_sec_tick), //from msec o_tick
	.i_clear(i_clear),
	.i_mode(i_mode),

	.time_counter(sec),
	.o_tick(w_min_tick)
);


//msec
tick_counter #(
	.TIMES (100), 
	.BIT_WIDTH (MSEC_WIDTH)
) U_MSEC_TICK_COUNTER(
	.clk(clk),
	.rst(rst),
	.i_runstop(i_runstop),
	.i_tick(w_tick_100hz),
	.i_clear(i_clear),
	.i_mode(i_mode),

	.time_counter(msec),
	.o_tick(w_sec_tick)
);

tick_gen_100hz #(.VALUE(100_000_000)) U_TICK_GEN_100HZ(
	.clk(clk),
	.rst(rst),
	.i_runstop(i_runstop),
	.i_clear(i_clear),
	.o_tick_100hz(w_tick_100hz)
);

endmodule


module tick_counter #(parameter TIMES = 100, BIT_WIDTH = 7)(
    input clk,
    input rst,
    input i_tick,
	input i_runstop,
    input i_clear,
    input i_mode,   // 0: Up count, 1: Down count
    output [BIT_WIDTH -1 : 0] time_counter,
    output reg o_tick
);

    reg [BIT_WIDTH - 1 : 0] counter_reg;

    always @(posedge clk or posedge rst) begin
        if(rst) begin
            counter_reg <= 0;
        end else if (i_clear) begin
            counter_reg <= 0;
        end else if (i_runstop) begin 
			if (i_tick) begin
            	if(i_mode) begin // Down Count
                	if(counter_reg == 0) counter_reg <= TIMES - 1;
                	else counter_reg <= counter_reg - 1;
            	end else begin   // Up Count
                	if(counter_reg == TIMES - 1) counter_reg <= 0;
                	else counter_reg <= counter_reg + 1;
            	end
			end
        end else begin
			counter_reg <= counter_reg;
		end
    end

    // Carry(o_tick) 발생 로직: 엣지 케이스 방지를 위해 단순화
    always @(*) begin
        if (i_tick) begin
            if (i_mode) o_tick = (counter_reg == 0);
            else        o_tick = (counter_reg == TIMES - 1);
        end else begin
            o_tick = 1'b0;
        end
    end

    assign time_counter = counter_reg;
endmodule



module tick_gen_100hz #(parameter VALUE = 100_000_000)(
	input clk,
	input rst,
	input i_runstop,
	input i_clear,
	output reg o_tick_100hz
);

	parameter F_COUNT =  VALUE / 50_000_000;   //50Mhz System for TB(original value is 100)

	reg [$clog2(F_COUNT)-1 : 0] counter_reg;
	

	always @(posedge clk, posedge rst) begin
		if(rst) begin
			counter_reg <= 0;
			o_tick_100hz <= 1'b0;
		end else begin
			if(i_runstop) begin			
					counter_reg <= counter_reg + 1;
					if (counter_reg == F_COUNT-1) begin
						counter_reg <= 0;
						o_tick_100hz <= 1'b1;
					end else begin
						o_tick_100hz <= 1'b0;
					end
			end else if (i_clear) begin
				counter_reg <= 0;
				o_tick_100hz <= 1'b0;
			end
		end
	end

endmodule

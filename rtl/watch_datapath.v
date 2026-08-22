`timescale 1ns / 1ps

module watch_datapath #(
    parameter MSEC_WIDTH = 7,
    SEC_WIDTH = 6,
    MIN_WIDTH = 6,
    HOUR_WIDTH = 5
) (
    input clk,
    input rst,
    input i_btnU, i_btnD, i_btnC,  // Edge Detector를 통과한 펄스 신호
    input i_runstop,  // watch_run_en from CU 
    input [1:0] i_sel_pos,  //[Hr, Min, Sec, mSec] from CU
    output [MSEC_WIDTH-1:0] msec,
    output [SEC_WIDTH-1:0] sec,
    output [MIN_WIDTH-1:0] min,
    output [HOUR_WIDTH-1:0] hour
);

    wire w_tick_10ms, w_sec_tick, w_min_tick, w_hour_tick;
    wire [1:0] w_sel_pos;
    // 1. Tick Generator (10ms 생성)
    // 시계 모드일 때 i_runstop에 의해 틱 발생 여부가 결정됨
    tick_gen_100hz #(.VALUE(100_000_000))U_TICK_GEN (
        .clk(clk),
        .rst(rst),
        .i_runstop(i_runstop),
        .i_clear(i_btnC),
        .o_tick_100hz(w_tick_10ms)
    );

    // 2. MSEC Counter (Index 0)
    tick_counter_clock #(
        .POS(0),
        .TIMES(100),
        .BIT_WIDTH(MSEC_WIDTH)
    ) U_MSEC (
        .clk(clk),
        .rst(rst),
        .i_tick(w_tick_10ms),
        .i_clear(i_btnC),
        .i_up(i_btnU),
        .i_down(i_btnD),
        .i_sel_pos(i_sel_pos),
		.i_runstop(i_runstop),
        .time_counter(msec),
        .o_tick(w_sec_tick)
    );

    // 3. SEC Counter (Index 1)
    tick_counter_clock #(
        .POS(1),
        .TIMES(60),
        .BIT_WIDTH(SEC_WIDTH)
    ) U_SEC (
        .clk(clk),
        .rst(rst),
        .i_tick(w_sec_tick),
        .i_clear(i_btnC),
        .i_up(i_btnU),
        .i_down(i_btnD),
        .i_sel_pos(i_sel_pos),
		.i_runstop(i_runstop),
        .time_counter(sec),
        .o_tick(w_min_tick)
    );

    // 4. MIN Counter (Index 2)
    tick_counter_clock #(
        .POS(2),
        .TIMES(60),
        .BIT_WIDTH(MIN_WIDTH)
    ) U_MIN (
        .clk(clk),
        .rst(rst),
        .i_tick(w_min_tick),
        .i_clear(i_btnC),
        .i_up(i_btnU),
        .i_down(i_btnD),
        .i_sel_pos(i_sel_pos),
		.i_runstop(i_runstop),
        .time_counter(min),
        .o_tick(w_hour_tick)
    );

    // 5. HOUR Counter (Index 3)
    tick_counter_clock #(
        .POS(3),
        .TIMES(24),
        .BIT_WIDTH(HOUR_WIDTH)
    ) U_HOUR (
        .clk(clk),
        .rst(rst),
        .i_tick(w_hour_tick),
        .i_clear(i_btnC),
        .i_up(i_btnU),
        .i_down(i_btnD),
        .i_sel_pos(i_sel_pos),
		.i_runstop(i_runstop),
        .time_counter(hour),
        .o_tick()
    );

endmodule



module tick_counter_clock #(
    parameter POS = 0,
    TIMES = 100,
    BIT_WIDTH = 7
) (
    input clk,
    input rst,
    input i_tick,  // 하위 카운터에서 올라오는 Carry 틱
    input i_clear,  // Reset/Clear
    input i_up,  // BtnU_pulse (1씩 증가)
    input i_down,  // BtnD_pulse (1씩 감소)
    input [1:0] i_sel_pos,  //[Hr, Min, Sec, mSec] 위치 선정
	input i_runstop,
    output [BIT_WIDTH -1 : 0] time_counter,
    output reg o_tick
);
    reg [BIT_WIDTH - 1 : 0] counter_reg;


    always @(posedge clk or posedge rst) begin
        if (rst) begin
            counter_reg <= 0;
        end else if (i_clear) begin
            counter_reg <= 0;
		end else if(!i_runstop) begin // 1. 설정 모드: 버튼 입력 처리
	            if (i_sel_pos == POS) begin
	                if (i_up)
	                    counter_reg <= (counter_reg == TIMES - 1) ? 0 : counter_reg + 1;
	                else if (i_down)
	                    counter_reg <= (counter_reg == 0) ? TIMES - 1 : counter_reg - 1;
					else
						counter_reg <= counter_reg;
				end
        end else begin // 2. 일반 모드일 때 (평상시 시계 동작)
        	if (i_tick) begin
           		counter_reg <= (counter_reg == TIMES - 1) ? 0 : counter_reg + 1;
        	end
		end
    end
    // Carry 출력 로직: 내가 가득 찼을 때 하위에서 틱이 오면 상위로 Carry 전달
    // ※ 주의: 설정 모드(i_load)일 때는 상위 자리가 같이 바뀌지 않도록 i_load가 아닐 때만 출력
    always @(*) begin
		if (!i_runstop) o_tick = 1'b0;
        else o_tick = (i_tick && (counter_reg == TIMES - 1));
    end

    assign time_counter = counter_reg;
endmodule

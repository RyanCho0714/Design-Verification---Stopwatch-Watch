`timescale 1ns / 1ps

module Top_System (
    input clk,
    input rst,  // Basys3의 Center 버튼 혹은 별도 스위치
    input btnR,
    btnL,
    btnU,
    btnD,
    btnC,
    input [2:0] sw,     // sw[0]: Watch(0) / Stopwatch(1) FND표시전환, sw[1]: msec&sec (0)/ hour&min(1), sw[2]: Watch 설정모드(1일때 Watch Stop하면서)
    output [6:0] final_msec,
    output [5:0] final_sec,
    output [5:0] final_min,
    output [4:0] final_hour
);


    wire watch_run_en ; //1 : IDLE_RUN & 0 : SET MODE;
    wire [6:0] w_msec;
	wire [5:0] w_sec, w_min;
	wire [4:0] w_hour;
    wire [1:0] w_sel_pos;

    control_unit_watch U_WATCH_CU (
        .clk(clk),
        .rst(rst),
        .sw1(sw[1]), 
        .sw2(sw[2]), 
        .btnR_p(btnR && !sw[0]),
        .btnL_p(btnL && !sw[0]),
        .sel_pos(w_sel_pos),
        .watch_run_en(watch_run_en)
    );

    watch_datapath U_WATCH_DP (
        .clk(clk),
        .rst(rst),
        .i_runstop(watch_run_en),
        .i_btnU(btnU),
        .i_btnD(btnD),
        .i_btnC(btnC),
        .i_sel_pos(w_sel_pos),
        .msec(w_msec),
        .sec(w_sec),
        .min(w_min),
        .hour(w_hour)
    );

    // --- 3. Stopwatch (스탑워치) 파트 ---
    wire sw_runstop, sw_clear, sw_mode_toggle;
    wire [6:0] s_msec;
	wire [5:0] s_sec, s_min;
	wire [4:0] s_hour;

    control_unit_stopwatch U_SW_CU (
        .clk(clk),
        .rst(rst),
        .i_run_stop(btnR && sw[0]), // 스탑워치 모드일 때만 동작, sw[0] = 1일 때
        .i_clear(btnL && sw[0]),
        .i_mode(btnD && sw[0]),
        .o_run_stop(sw_runstop),
        .o_clear(sw_clear),
        .o_mode(sw_mode_toggle)
    );

    stopwatch_datapath U_SW_DP (
        .clk(clk),
        .rst(rst),
        .i_runstop(sw_runstop),
        .i_clear(sw_clear),
        .i_mode(sw_mode_toggle),
        .msec(s_msec),
        .sec(s_sec),
        .min(s_min),
        .hour(s_hour)
    );

    // --- 4. 데이터 선택 MUX (Watch vs SW) ---
    assign final_msec = sw[0] ? s_msec : w_msec;
    assign final_sec = sw[0] ? s_sec : w_sec;
    assign final_min = sw[0] ? s_min : w_min;
    assign final_hour = sw[0] ? s_hour : w_hour;


endmodule



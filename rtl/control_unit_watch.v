`timescale 1ns / 1ps

module control_unit_watch (
    input clk,
    input rst,
    input sw2,  // 1: 설정 모드/ 0: 설정 불가(정상작동 상태)
    input sw1,   // 0: msec/sec / 1 : min/hour 
    input btnL_p,  // Edge detector를 거친 펄스 신호
    input btnR_p,  // Edge detector를 거친 펄스 신호 
	output [1:0] sel_pos,  // 00:mSec, 01:Sec, 10:Min, 11:Hour
    output watch_run_en  // IDLE_RUN : 1 / SET_MODE = 0 (시계 작동여부 결정)
);

    // 상태 정의
    parameter IDLE_RUN = 1'b0;
    parameter SET_MODE = 1'b1;
    reg state, next_state;
    reg [1:0] sel_pos_reg;

    // 1. State Register (상태 전이)
    always @(posedge clk or posedge rst) begin
        if (rst) state <= IDLE_RUN;
        else state <= next_state;
    end

    // 2. Next State Logic (상태 결정)
    always @(*) begin
        case (state)
            IDLE_RUN:
            if (sw2) next_state = SET_MODE;
            else next_state = IDLE_RUN;
            SET_MODE:
            if (!sw2) next_state = IDLE_RUN;
            else next_state = SET_MODE;
            default: next_state = SET_MODE;
        endcase
    end

    //3. Output Logic (제어 신호 생성 및 자릿수 이동 로직)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sel_pos_reg <= 2'd0;
        end else begin
			if (state == SET_MODE) begin
            //sw1에 따라 이동범위 제한
         	   if (sw1 == 1'b0) begin // 화면: sec & msec
            	   	if (sel_pos_reg >= 2'd2) begin
                	   	sel_pos_reg <= 2'd0; 
                	end else if (btnL_p|btnR_p) begin
                   		if(sel_pos_reg ==2'd1)begin
                        	sel_pos_reg <= 2'd0; 
                   		end else if(sel_pos_reg ==2'd0) begin
                        	sel_pos_reg <= 2'd1; 
                   		end                               
           	   		end
				end else begin // 화면: 분(2), 시(3)
                 	if (sel_pos_reg < 2'd2) begin
                    	sel_pos_reg <= 2'd2; 
                 	end else if (btnL_p|btnR_p) begin
                   		if(sel_pos_reg ==2'd3) begin
                       		sel_pos_reg <= 2'd2;
                   		end else if(sel_pos_reg ==2'd2)begin
                       		sel_pos_reg <= 2'd3; 
                   		end                          
   					end
				end
			end
		end
	end
    // 현재 상태가 SET_MODE일 때만 시계를 멈추지 않게 수정함
    assign watch_run_en = (state == IDLE_RUN) ? 1'b1 : 1'b0;
    assign sel_pos = sel_pos_reg;

    
endmodule

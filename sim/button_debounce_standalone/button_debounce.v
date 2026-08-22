`timescale 1ns / 1ps


module button_debounce(
		input clk,
		input rst,
		input i_tick,
		input i_btn,
		output o_btn
    );

	//synchronizer
	reg [7:0] sync_reg;
	reg debounce;	

	always @(posedge clk or posedge rst) begin
        if (rst) begin
            sync_reg <= 8'b0;
            debounce <= 1'b0;
        end else begin
            if (i_tick) begin
                sync_reg <= {i_btn, sync_reg[7:1]};
                
                if (&{i_btn, sync_reg[7:1]}) begin
                    debounce <= 1'b1;
                end else begin
                    debounce <= 1'b0;
                end
            end
        end
    end

	reg edge_reg;

	// rising edge detect
	always @(posedge clk, posedge rst) begin
		if(rst) begin
			edge_reg <=1'b0;
		end else begin
			edge_reg <= debounce;
		end
	end
	
	assign o_btn = debounce & (~edge_reg);			

endmodule

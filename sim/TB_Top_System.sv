`timescale 1ns / 1ps

class transaction;
    rand bit btnR;
    rand bit btnL;
    rand bit btnU;
    rand bit btnD;
    rand bit btnC;
    rand bit [2:0] sw;     
    bit [6:0] final_msec;
    bit [5:0] final_sec;
    bit [5:0] final_min;
    bit [4:0] final_hour;

endclass

class transaction_single extends transaction;
	constraint c_single {
        (btnR + btnL + btnU + btnD + btnC) <= 1;
    }
endclass

interface wsw_interface();
   	bit clk;
    bit rst;  
    bit btnR;
    bit btnL;
    bit btnU;
    bit btnD;
    bit btnC;
    bit [2:0] sw;     // sw[0]: Watch(0) / Stopwatch(1) FND표시전환, sw[1]: msec&sec (0)/ hour&min(1), sw[2]: Watch 설정모드(1일때 Watch Stop하면서)
    bit [6:0] final_msec;
    bit [5:0] final_sec;
    bit [5:0] final_min;
    bit [4:0] final_hour;
endinterface

class generator;
	transaction tr;
	transaction_single tr_s;
	mailbox #(transaction) gen2drv_mbox;
	event event_task_next;
	
	function new(mailbox #(transaction) gen2drv_mbox,
				event event_task_next);
		this.gen2drv_mbox = gen2drv_mbox;
		this.event_task_next = event_task_next;
	endfunction

	task run(int count);
		repeat(count) begin
			tr=new;
			tr.randomize;
			gen2drv_mbox.put(tr);
			$display("[GEN] tr has occured %t", $time);
			@(event_task_next);
		end
	endtask
	
	task run1(int count);
		repeat(count) begin
			tr_s=new;
			tr_s.randomize;
			gen2drv_mbox.put(tr_s);
			$display("[GEN] tr_s has occured %t", $time);
			@(event_task_next);
		end
	endtask

endclass

class driver;
	transaction tr;
	mailbox #(transaction) gen2drv_mbox;
	virtual wsw_interface wsw_vinf;
	event event_task_next;

	function new(mailbox #(transaction) gen2drv_mbox,
				virtual wsw_interface wsw_vinf,
				event event_task_next);
		this.gen2drv_mbox = gen2drv_mbox;
		this.wsw_vinf = wsw_vinf;
		this.event_task_next = event_task_next;
	endfunction

	task preset();
		wsw_vinf.rst = 1;
		wsw_vinf.btnR = 0;
    	wsw_vinf.btnL = 0;
    	wsw_vinf.btnU = 0;
    	wsw_vinf.btnD = 0;
    	wsw_vinf.btnC = 0;
    	wsw_vinf.sw = 3'b000;
		repeat(2) @(posedge wsw_vinf.clk);
		wsw_vinf.rst = 0;
		@(negedge wsw_vinf.clk);
		//assertion check for the reset of Stopwatch & Watch
		
		assert(!wsw_vinf.final_msec) $display("[DRV Assert] reset pass : %t", $time);
		else $display("[DRV Assert] reset fail : %t", $time);
	endtask

	task scene1(int count); // U need to check between timing & $time by the btn type. 
		repeat(count) begin
			tr=new;
			gen2drv_mbox.get(tr);
			@(posedge wsw_vinf.clk);
			wsw_vinf.btnR = tr.btnR;
			wsw_vinf.btnL = tr.btnL;
			wsw_vinf.btnU = tr.btnU;
			wsw_vinf.btnD = tr.btnD;
			wsw_vinf.btnC = tr.btnC;
			if($urandom_range(0,99) < 50)
				wsw_vinf.sw = 3'b001;
			else
				wsw_vinf.sw = 3'b011;
			@(posedge wsw_vinf.clk);
			wsw_vinf.btnR = 0;
			wsw_vinf.btnL = 0;
			wsw_vinf.btnU = 0;
			wsw_vinf.btnD = 0;
			wsw_vinf.btnC = 0;
			$display("[DRV] scenario 1: %t, btnR = %d, btnL = %d, btnU = %d, btnD = %d, btnC = %d, sw = %b", 
					$time, tr.btnR, tr.btnL, tr.btnU, tr.btnD, tr.btnC, wsw_vinf.sw); 

			repeat(10) @(posedge wsw_vinf.clk);
			-> event_task_next;
		end
	endtask

	task scene2(int count); //g00d randomize
		repeat(count) begin
			gen2drv_mbox.get(tr);
			@(posedge wsw_vinf.clk);

			wsw_vinf.btnR = tr.btnR;
			wsw_vinf.btnL = tr.btnL;
			wsw_vinf.btnU = tr.btnU;
			wsw_vinf.btnD = tr.btnD;
			wsw_vinf.btnC = 0;
			if($urandom_range(0,99) < 50)
				wsw_vinf.sw = 3'b010;
			else
				wsw_vinf.sw = 3'b000;
			@(posedge wsw_vinf.clk);
			wsw_vinf.btnR = 0;
			wsw_vinf.btnL = 0;
			wsw_vinf.btnU = 0;
			wsw_vinf.btnD = 0;
			wsw_vinf.btnC = 0;

			$display("[DRV] scenario 2: %t, btnR = %d, btnL = %d, btnU = %d, btnD = %d, btnC = %d, sw = %b", 
					$time, tr.btnR, tr.btnL, tr.btnU, tr.btnD, tr.btnC, wsw_vinf.sw); 

			repeat(10) @(posedge wsw_vinf.clk);
			-> event_task_next;
		end
	endtask

	task scene3(int count); //The change of the final_sec and final_msec by btn press.
		repeat(count) begin
			gen2drv_mbox.get(tr);
			@(posedge wsw_vinf.clk);
			wsw_vinf.btnR = tr.btnR;
			wsw_vinf.btnL = tr.btnL;
			wsw_vinf.btnU = tr.btnU;
			wsw_vinf.btnD = tr.btnD;
			wsw_vinf.btnC = tr.btnC;


			wsw_vinf.sw = 3'b100;
			@(posedge wsw_vinf.clk);
			wsw_vinf.btnR = 0;
			wsw_vinf.btnL = 0;
			wsw_vinf.btnU = 0;
			wsw_vinf.btnD = 0;
			wsw_vinf.btnC = 0;
			$display("[DRV] scenario 3: %t, btnR = %d, btnL = %d, btnU = %d, btnD = %d, btnC = %d, sw = %b", 
					$time, tr.btnR, tr.btnL, tr.btnU, tr.btnD, tr.btnC, wsw_vinf.sw); 
			repeat(10) @(posedge wsw_vinf.clk);
			-> event_task_next;
		end
	endtask


	task scene4(int count); //The change of the final_hour and final_min by btn press.
		repeat(count) begin
			gen2drv_mbox.get(tr);
			@(posedge wsw_vinf.clk);
			wsw_vinf.btnR = tr.btnR;
			wsw_vinf.btnL = tr.btnL;
			wsw_vinf.btnU = tr.btnU;
			wsw_vinf.btnD = tr.btnD;
			wsw_vinf.btnC = tr.btnC;
			wsw_vinf.sw = 3'b110;
			@(posedge wsw_vinf.clk);
			wsw_vinf.btnR = 0;
			wsw_vinf.btnL = 0;
			wsw_vinf.btnU = 0;
			wsw_vinf.btnD = 0;
			wsw_vinf.btnC = 0;
			$display("[DRV] scenario 4: %t, btnR = %d, btnL = %d, btnU = %d, btnD = %d, btnC = %d, sw = %b", 
					$time, tr.btnR, tr.btnL, tr.btnU, tr.btnD, tr.btnC, wsw_vinf.sw); 
			repeat(10) @(posedge wsw_vinf.clk);
			-> event_task_next;
		end
	endtask

	task scene5(int count); //good randomize!
		repeat(count) begin 
			gen2drv_mbox.get(tr);
			@(posedge wsw_vinf.clk);
			wsw_vinf.btnR = tr.btnR;
			wsw_vinf.btnL = tr.btnL;
			wsw_vinf.btnU = tr.btnU;
			wsw_vinf.btnD = tr.btnD;
			wsw_vinf.btnC = tr.btnC;
			if($urandom_range(0,99) < 50)
				wsw_vinf.sw = 3'b101;
			else
				wsw_vinf.sw = 3'b111;
			@(posedge wsw_vinf.clk);
			wsw_vinf.btnR = 0;
			wsw_vinf.btnL = 0;
			wsw_vinf.btnU = 0;
			wsw_vinf.btnD = 0;
			wsw_vinf.btnC = 0;

			$display("[DRV] scenario 5: %t, btnR = %d, btnL = %d, btnU = %d, btnD = %d, btnC = %d, sw = %b", 
					$time, tr.btnR, tr.btnL, tr.btnU, tr.btnD, tr.btnC, wsw_vinf.sw); 
			repeat(10) @(posedge wsw_vinf.clk);
			-> event_task_next;
		end
	endtask
endclass

class monitor;
	transaction tr;
	mailbox #(transaction) mon2scb_mbox;
	virtual wsw_interface wsw_vinf;

	function new(mailbox #(transaction) mon2scb_mbox,
				virtual wsw_interface wsw_vinf);
		this.mon2scb_mbox = mon2scb_mbox;
		this.wsw_vinf = wsw_vinf;
	endfunction

	task run();
		forever begin
			tr = new;
			#1;
		    tr.btnR = wsw_vinf.btnR;
   			tr.btnL = wsw_vinf.btnL;
   			tr.btnU = wsw_vinf.btnU;
   			tr.btnD = wsw_vinf.btnD;
   			tr.btnC = wsw_vinf.btnC;
   			tr.sw = wsw_vinf.sw;     
   			tr.final_msec = wsw_vinf.final_msec;
   			tr.final_sec = wsw_vinf.final_sec;
   			tr.final_min = wsw_vinf.final_min;
   			tr.final_hour = wsw_vinf.final_hour;
			mon2scb_mbox.put(tr);
			$display("[MON] Received the value, sir %t", $time);
			repeat(2) @(posedge wsw_vinf.clk);
		end
	endtask
endclass

class scoreboard;
	transaction tr;
	mailbox #(transaction) mon2scb_mbox;

	function new(mailbox #(transaction) mon2scb_mbox);
		this.mon2scb_mbox = mon2scb_mbox;
	endfunction

	task run();
		forever begin
			#2;
			mon2scb_mbox.get(tr);
			$display("[SCB] - Time is %t, %d:%d:%d:%d.", 
					$time, tr.final_hour, tr.final_min, tr.final_sec, tr.final_msec);
			//-> event_task_next;	
		end
	endtask
endclass

class environment;
	generator gen;
	driver drv;
	monitor mon;
	scoreboard scb;
	mailbox #(transaction) gen2drv_mbox;
	mailbox #(transaction) mon2scb_mbox;
	event event_task_next;

	function new(virtual wsw_interface wsw_vinf);
		gen2drv_mbox = new;
		mon2scb_mbox = new;
		gen = new(gen2drv_mbox, event_task_next);
		drv = new(gen2drv_mbox, wsw_vinf, event_task_next);
		mon = new(mon2scb_mbox, wsw_vinf);
		scb = new(mon2scb_mbox);
	endfunction

	task run();
		drv.preset();
		fork
			begin
				gen.run1(100);
				gen.run(20);
				gen.run1(20);
				gen.run1(20);
				gen.run1(20);
			end
			begin
				drv.scene1(100);
				drv.scene2(20);
				drv.scene3(20);
				drv.scene4(20);
				drv.scene5(20);
			end
			mon.run();
			scb.run();
		join_any
		#100;
		$display("TB for SW/W ended");
		$stop;
	endtask
endclass
 
module TB_Top_System();
    wsw_interface wsw_inf();
	environment env;

	Top_System dut(	
		.clk(wsw_inf.clk),
		.rst(wsw_inf.rst),  
		.btnR(wsw_inf.btnR),
    	.btnL(wsw_inf.btnL),
    	.btnU(wsw_inf.btnU),
    	.btnD(wsw_inf.btnD),
    	.btnC(wsw_inf.btnC),
    	.sw(wsw_inf.sw),     
    	.final_msec(wsw_inf.final_msec),
    	.final_sec(wsw_inf.final_sec),
    	.final_min(wsw_inf.final_min),
    	.final_hour(wsw_inf.final_hour)
	);


	always #5 wsw_inf.clk = ~wsw_inf.clk;

	initial begin
		wsw_inf.clk = 0;
		env = new(wsw_inf);
		env.run();
	end
endmodule

`timescale 1ns / 1ps

class transaction;
		rand bit i_btn;
		bit o_btn;
endclass

interface btn_interface();
		bit clk;
		bit rst;
		bit i_btn;
		bit o_btn;
		bit dut_o_tick;
endinterface

class generator;
	transaction tr;
	mailbox #(transaction) gen2drv_mbox;
	event event_gen_next;

	function new(mailbox #(transaction) gen2drv_mbox,
				event event_gen_next);
		this.gen2drv_mbox = gen2drv_mbox;
		this.event_gen_next = event_gen_next;
	endfunction

	task run(int count);
		repeat(count) begin
			tr = new;
			tr.randomize;
		//	$display("[GEN] tr generated, %t", $time);
			gen2drv_mbox.put(tr);
			@(event_gen_next);
		end
	endtask
endclass

class driver;
	transaction tr;
	mailbox #(transaction) gen2drv_mbox;
	event event_gen_next;
	virtual btn_interface btn_vinf;

	function new(mailbox #(transaction) gen2drv_mbox,
				event event_gen_next,
				virtual btn_interface btn_vinf);
		this.gen2drv_mbox = gen2drv_mbox;
		this.event_gen_next = event_gen_next;
		this.btn_vinf = btn_vinf;
		endfunction

	task preset();
		btn_vinf.rst = 1;
		btn_vinf.i_btn = 0;
		repeat(2) @(posedge btn_vinf.clk);
		btn_vinf.rst = 0;
	endtask

	task run();
		forever begin
			gen2drv_mbox.get(tr);
			//$display("[DRV] tr received, %t", $time);
			@(negedge btn_vinf.clk);
			#2;
			btn_vinf.i_btn = ($urandom_range(1,100) <= 80) ? 1 : (($urandom_range(1,100) <= 50) ? 0 : tr.i_btn);
			->event_gen_next;
		end
	endtask
endclass

class monitor;
	transaction tr;
	mailbox #(transaction) mon2scb_mbox;
	event event_mon_next;
	virtual btn_interface btn_vinf;
	
	function new(mailbox #(transaction) mon2scb_mbox,
				event event_mon_next,
				virtual btn_interface btn_vinf);
		this.mon2scb_mbox = mon2scb_mbox;
		this.event_mon_next = event_mon_next;
		this.btn_vinf = btn_vinf;
	endfunction

	task run();
		forever begin
			tr=new;
			@(negedge btn_vinf.dut_o_tick);
			tr.i_btn = btn_vinf.i_btn;
			#5;
			tr.o_btn = btn_vinf.o_btn;		
			-> event_mon_next;
			$display("[MON] result receiver at the o_btn activated, %t", $time);
			mon2scb_mbox.put(tr);
		end
	endtask	
endclass

class scoreboard;
	transaction tr;
	mailbox #(transaction) mon2scb_mbox;
	event event_mon_next;
	int count_i_tick = 0;
	int count_i_btn = 0;
	int count_o_btn = 0;
	int pass_cnt = 0;
	int fail_cnt = 0;
	const int THRESHOLD = 8;

	function void check(transaction tr);
		if(tr.o_btn) begin
			count_o_btn++;
			$display("[KongTest] %d", count_o_btn);
		end

		if(tr.i_btn) begin
			count_i_btn++;
			$display("[ChoTest] %d, %d",tr.o_btn,count_i_btn);
		end

		if(tr.i_btn) begin
			if(count_i_btn < THRESHOLD) begin
				$display("WAIT : Btn_Debouncer is wating or working. Time is %t, Count is %d, %d.", $time, count_i_btn, count_o_btn);
			end
			if(count_i_btn == THRESHOLD) begin  //THRESHOLD = 8
				$display("Count is %d, %d", count_i_btn, count_o_btn); 
					if(count_o_btn) begin
						pass_cnt ++;
						$display("PASS : Btn_Debouncer worked well!, Time is %t, Count is %d , %d.", $time, pass_cnt, count_i_btn);
					end
			end else if(count_i_btn > THRESHOLD) begin
				$display("o_btn already sent");
			end 
		end else begin
			if(count_i_btn >= THRESHOLD) begin
				count_i_btn = 0;
				count_o_btn = 0;
				$display("RESET : Complete, Count is %d,%d", count_i_btn, count_o_btn);
				if(count_o_btn) begin
					fail_cnt ++;	
					$display("FAIL : Btn_Debouncer has failed, Time is %t, Count is %d.", $time, fail_cnt);
				end
			end 
			if(count_i_btn > 0 & count_i_btn < THRESHOLD) begin
				count_i_btn = 0;
				count_o_btn = 0;
				$display("RESET : Complete, Count is %d,%d", count_i_btn, count_o_btn);
				if(count_o_btn) begin
					fail_cnt ++;	
					$display("FAIL : Btn_Debouncer has failed, Time is %t, Count is %d.", $time, fail_cnt);
				end
			end
		end
	endfunction
		

	function new(mailbox #(transaction) mon2scb_mbox,
				event event_mon_next);
		this.mon2scb_mbox = mon2scb_mbox;
		this.event_mon_next = event_mon_next;
	endfunction

	task run();
		forever begin
			@(event_mon_next);
			mon2scb_mbox.get(tr);
			check(tr);
			$display("-----------------------------------------------");
			$display("Total Pass : %0d, Total Fail : %0d", pass_cnt, fail_cnt);
			$display("-----------------------------------------------");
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
	event event_gen_next, event_mon_next;

	function new(virtual btn_interface btn_vinf);
		gen2drv_mbox = new;
		mon2scb_mbox = new;
		gen = new(gen2drv_mbox, event_gen_next);
		drv = new(gen2drv_mbox, event_gen_next, btn_vinf);
		mon = new(mon2scb_mbox, event_mon_next, btn_vinf);
		scb = new(mon2scb_mbox, event_mon_next);
	endfunction
	
	task run();
		drv.preset();
			fork
				gen.run(100_000_000);
				drv.run();
				mon.run();
				scb.run();
			join_any
		$display("[The END] Testbench for Button Debouncer %t", $time);
			
	endtask

endclass

module TB_Button_Debounce();
	btn_interface btn_inf();
	environment env;	

	Top_System dut_btn(	
		.clk(btn_inf.clk),
		.rst(btn_inf.rst),
		.i_btn(btn_inf.i_btn),
		.o_btn(btn_inf.o_btn)
    );

	assign btn_inf.dut_o_tick = dut_btn.U_TICK_GEN.o_tick;

	always #5 btn_inf.clk = ~btn_inf.clk;

	initial begin
		btn_inf.clk = 0;
		env = new(btn_inf);
		env.run();
		$stop;	
	end

endmodule

`timescale 1ns / 1ps
module homework2_tb();
	reg clk;
	reg rst;
	wire [3:0]cnt1;
	wire [7:0]cnt2;
	homework2 uut(.clk(clk),.rst(rst),.cnt1(cnt1),.cnt2(cnt2));
	initial begin
		clk=0;rst=1;
		#3 rst=0;
		#10000 $finish;
	end
	always #5 clk=~clk;
endmodule

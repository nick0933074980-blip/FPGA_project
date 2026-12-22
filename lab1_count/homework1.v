`timescale 1ns / 1ps
module homework2(
	input clk,
	input rst,
	output [3:0] cnt1,
	output [7:0] cnt2);
	
	wire cnt1_done_w;
	wire cnt2_done_w;
	wire star1_w, star2_w; 
	
	counter1 U1(
		.clk(clk), 
		.rst(rst), 
		.star(star1_w), 
		.done(cnt1_done_w), 
		.cnt1(cnt1)
	);
	
	counter2 U2(
		.clk(clk), 
		.rst(rst), 
		.star(star2_w), 
		.done(cnt2_done_w), 
		.cnt2(cnt2)
	);
	
	FSM U3(
		.clk(clk), 
		.rst(rst), 
		.cnt1_done(cnt1_done_w), 
		.cnt2_done(cnt2_done_w), 
		.star1(star1_w), 
		.star2(star2_w)
	);
endmodule

module counter1(
	input clk,
	input rst,
	input star,          
	output reg done,
	output reg [3:0] cnt1);
	
	always @(posedge clk or posedge rst) begin
		if (rst) begin
			cnt1 <= 4'd0;
			done <= 1'd0;  
		end
		else begin
			if (star) begin
				if (cnt1 == 4'd9) begin
					cnt1 <= 4'd0;
					done <= 1'd1;
				end
				else begin
					cnt1 <= cnt1 + 4'd1;
					done <= 1'd0;
				end
			end
			else begin
				cnt1 <= 4'd0;
				done <= 1'd0;
			end
		end
	end
endmodule

module counter2(
	input clk,
	input rst,
	input star,          
	output reg done,
	output reg [7:0] cnt2);
	
	always @(posedge clk or posedge rst) begin
		if (rst) begin
			cnt2 <= 8'd253;
			done <= 1'd0;  
		end
		else begin
			if (star) begin
				if (cnt2 == 8'd17) begin
					cnt2 <= 8'd253;
					done <= 1'd1;
				end
				else begin
					cnt2 <= cnt2 - 8'd1;
					done <= 1'd0;
				end
			end
			else begin
				cnt2 <= 8'd253;
				done <= 1'd0;
			end
		end
	end
endmodule

module FSM(
	input clk,
	input rst,
	input cnt1_done,
	input cnt2_done,
	output reg star1,
	output reg star2
);
	parameter s1 = 1'd0,
	          s2 = 1'd1;
	reg state, n_state;

	always @(posedge clk or posedge rst) begin
		if (rst) begin
			state <= s1;
		end
		else begin
			state <= n_state;
		end
	end
	always @(*) begin
		n_state = state;
		star1 = 1'd0;
		star2 = 1'd0;
		
		case (state)
			s1: begin
				star1 = 1'd1; 
				star2 = 1'd0;
				if (cnt1_done) begin
					n_state = s2;
				end
			end
			
			s2: begin
				star1 = 1'd0;
				star2 = 1'd1; 
				if (cnt2_done) begin
					n_state = s1;
				end
			end
			
			default: begin
				n_state = s1;
			end
		endcase
		
		if (n_state == s2) begin
			star1 = 1'd0;
			star2 = 1'd1;
		end
		else begin
			star1 = 1'd1;
			star2 = 1'd0;
		end
	end
endmodule
`timescale 1ns / 1ps
module homework2_2(
	input clk,
	input rst,
	input [7:0]frequency,
	input switch,
	output led,
	input s_speed
);
	wire click_w;
	wire [1:0]sw_color_w;
	wire [9:0]speed_cnt_w;
	wire in_w;
	wire in_s_w;
	wire change_speed_w;
	breathing_led u1(.clk(click_w),.rst(rst),.led(led),.frequency(frequency));
	color		  u3(.clk(clk),.rst(rst),.switch(in_w),.sw_color(sw_color_w));
	button		  u4(.clk(clk),.rst(rst),.switch(switch),.in(in_w),.s_speed(s_speed),.in_s(in_s_w));
	speed_change  u5(.clk(clk),.rst(rst),.s_speed(in_s_w),.speed_cnt(speed_cnt_w));
	div			  u8(.clk(clk),.rst(rst),.click(click_w));
endmodule

module breathing_led (
    input wire clk,    
    input wire rst,    
    output reg led,      
	input [7:0]frequency,
	input [9:0]chaange_speed_cnt
);
    reg [7:0] pwm_cnt;               
    reg [7:0] duty;                  
    reg dir;                         
    reg [16:0] speed_cnt;     
	wire duty_en = (speed_cnt == 17'd100000);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            speed_cnt <= 17'd0;
        end 
		else begin
			if(speed_cnt<17'd100000) begin
				speed_cnt <= speed_cnt + 1'b1;
			end
			else begin
				speed_cnt<=17'd0;
			end
            
        end
    end
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            duty <= 8'd0;
            dir  <= 1'b1;
        end 
		else if (duty_en) begin
            if (dir) begin
                if (duty >= frequency) begin
                    dir <= 1'b0; 
					duty<=duty-1'b1;
				end
                else
                    duty <= duty + 1'b1;
            end 
			else begin
                if (duty == 8'd0) begin
                    dir <= 1'b1;
					duty <= duty + 1'b1;
				end
                else
                    duty <= duty - 1'b1;
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pwm_cnt <= 8'd0;
        end 
		else begin
            if (pwm_cnt >= frequency)
                pwm_cnt <= 8'd0;
            else
                pwm_cnt <= pwm_cnt + 1'b1;
        end
    end
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            led <= 1'b0;
        end 
		else begin
            led <= (pwm_cnt < duty) ? 1'b1 : 1'b0;
        end
    end

endmodule

module speed_change(
	input clk,
	input rst,
	input s_speed,
	output reg [9:0]speed_cnt);
	always@(posedge clk or posedge rst) begin
		if(rst) begin
			speed_cnt<=10'b1111111111;
		end
		else begin
			if(s_speed) begin
				if(speed_cnt==10'd0) begin
					speed_cnt<=10'b1111111111;
				end
				else begin
					speed_cnt<=speed_cnt-10'd1;
				end
			end
			else begin
				speed_cnt<=speed_cnt;
			end
		end
	end
endmodule

module color(
	input clk,
	input rst,
	input switch,
	output reg [1:0]sw_color
	);
	reg [1:0]state,n_state;
	parameter red=2'd0,
			  green=2'd1,
			  blue=2'd2;
	always@(posedge clk or posedge rst) begin
		if(rst) begin
			state<=2'd0;
		end
		else begin
			state<=n_state;
		end
	end
	always@(*)begin
		if(switch) begin
			case(state)
				red		:begin
					sw_color=2'd0;
					n_state=green;
				end
				green	:begin
					sw_color=2'd1;
					n_state=blue;
				end 
				blue	:begin
					sw_color=2'd2;
					n_state=red;
				end 
				default	:begin
					sw_color=2'd0;
					n_state=red;
				end
			endcase
		end
		else begin
			n_state=state;
			sw_color=state;
		end
	end
endmodule

module button(
	input clk,
	input rst,
	input switch,
	input s_speed,
	output reg in_s,
	output wire in);
	reg [23:0]decnt,decnt2;
	reg sig_dly,sig;
	parameter bound=24'h200000;
	//parameter bound=24'h000000;
	assign in=sig&~sig_dly;
	always@(posedge clk or posedge rst) begin
		if(rst) begin
			decnt<=24'd0;
			sig<=1'd0;
		end
		else begin
			if(switch) begin
				if(decnt<bound) begin
					sig<=1'd0;
					decnt<=decnt+1;
				end
				else begin
					sig<=1'd1;
					decnt<=decnt;
				end
			end
			else begin
				sig<=1'd0;
				decnt<=24'd0;
			end
		end
	end		
	always@(posedge clk or posedge rst) begin
		if(rst) begin
			sig_dly<=1'd0;
		end
		else begin
			sig_dly<=sig;
		end
	end
	
	always@(posedge clk or posedge rst) begin
		if(rst) begin
			in_s<=1'd0;
			decnt2<=24'd0;
		end
		else begin
			if(s_speed) begin
				if(decnt2<bound) begin
					in_s<=1'd0;
					decnt2<=decnt2+1;
				end
				else begin
					in_s<=1'd1;
					decnt2<=24'd0;
				end
			end
			else begin
				in_s<=1'd0;
				decnt2<=24'd0;
			end
		end
	end
			
	
endmodule

module div(
	input clk,
	input rst,
	output wire click);
	reg [26:0]cnt;
	assign click=cnt[0];
	always@(posedge clk or posedge rst) begin
		if(rst) begin
			cnt<=27'd0;
		end
		else begin
			cnt<=cnt+1;
		end
	end
endmodule
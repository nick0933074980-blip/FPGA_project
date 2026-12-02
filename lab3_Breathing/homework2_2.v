`timescale 1ns / 1ps
module homework2_2(
	input clk,
	input rst,
	input [7:0]frequency,
	output led
);
	wire click_w;
	wire in_w;
	wire in_s_w;
	breathing_led u1(.clk(click_w),.rst(rst),.led(led),.frequency(frequency));
	div			  u2(.clk(clk),.rst(rst),.click(click_w));
endmodule

module breathing_led (
    input wire clk,    
    input wire rst,    
    output reg led,      
	input [7:0]frequency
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
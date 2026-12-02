`timescale 1ns / 1ps
module homework3(clk,rst,hsync,vsync,vga_r,vga_g,vga_b,move);
    input clk,rst;
	input [1:0]move;
    output hsync,vsync;
    output [3:0] vga_r,vga_g,vga_b;
    wire vga_clk;
	wire bound_x_w;
	wire bound_y_w;
	wire [3:0]color_r_w;
	wire [3:0]color_g_w;
	wire [3:0]color_b_w;
    division_clock 	u1(.clk(clk),.rst(rst),.vga_clk(vga_clk));
    VGA 			u2(.clk(vga_clk),.rst(rst),.vga_r(vga_r),.vga_g(vga_g),.vga_b(vga_b),.hsync(hsync),.vsync(vsync),
					   .move(move),.bound_x(bound_x_w),.bound_y(bound_y_w),.color_r(color_r_w),.color_g(color_g_w),.color_b(color_b_w));
	color_change 	u3(.clk(vga_clk),.rst(rst),.bound_x(bound_x_w),.bound_y(bound_y_w),.color_r(color_r_w),.color_g(color_g_w),.color_b(color_b_w));
endmodule
    
module VGA(vga_r,vga_g,vga_b,hsync,vsync,clk,rst,move,bound_x,bound_y,color_r,color_g,color_b);
    output reg [3:0]vga_r,vga_g,vga_b;
    output hsync,vsync;
    input clk,rst;
    input [1:0]move;
	input [3:0]color_r,color_g,color_b;
	output reg bound_x,bound_y;
    parameter H_SYNC = 96,
              H_SYNC_BACK_Porch = 48,
              H_SYNC_addr_xESSABLE_VIDEO = 640,
              H_SYNC_FRONT_PORCH = 16,
              H_SYNC_PERIOD = H_SYNC + H_SYNC_BACK_Porch + H_SYNC_addr_xESSABLE_VIDEO + H_SYNC_FRONT_PORCH;
              
    parameter V_SYNC = 2,
              V_SYNC_BACK_Porch = 33,
              V_SYNC_addr_xESSABLE_VIDEO = 480,
              V_SYNC_FRONT_PORCH = 10,
              V_SYNC_PERIOD = V_SYNC + V_SYNC_BACK_Porch + V_SYNC_addr_xESSABLE_VIDEO + V_SYNC_FRONT_PORCH;
              
    reg [9:0] h_counter, v_counter;
	reg signed [9:0]addr_x,addr_y;
	
    wire valid_flag;
    
    wire [9:0] x,y;
	wire signed [11:0] cx,cy;
    wire signed [11:0] signed_x,signed_y ;
    wire signed [11:0] dx,dy; 
	wire move_x,move_y;
	
	assign x = h_counter - (H_SYNC + H_SYNC_BACK_Porch);
	assign y = v_counter - (V_SYNC + V_SYNC_BACK_Porch);
	assign cx = 320+addr_x;
	assign cy = 240+addr_y;
	assign signed_x = {2'b00, x};
	assign signed_y = {2'b00, y};
	assign dx = signed_x - cx;
	assign dy = signed_y - cy;
	assign move_x=move[0];
	assign move_y=move[1];
    always @(posedge clk or posedge rst) begin
        if(rst) begin
            h_counter <= 10'd0;
        end 
		else begin
            if (h_counter == H_SYNC_PERIOD - 1)
                h_counter <= 10'd0;
            else
                h_counter <= h_counter + 1;
        end
    end
    
    always @(posedge clk or posedge rst) begin
        if(rst) begin
            v_counter <= 10'd0;
        end 
		else begin
            if (v_counter == V_SYNC_PERIOD - 1 && h_counter == H_SYNC_PERIOD - 1)
                v_counter <= 10'd0;
            else if(h_counter == H_SYNC_PERIOD - 1)
                v_counter <= v_counter + 1;
        end
    end
    always@(posedge clk or posedge rst) begin
		if(rst) begin
			bound_x<=1'd0;
			bound_y<=1'd0;
			addr_x<=10'd0;
			addr_y<=10'd0;
		end
		else begin
			if(v_counter==0&&h_counter==0) begin
				//x
				if(move_x) begin
					if(bound_x) begin
						addr_x<=addr_x-1;
						if(addr_x<=-269) begin
							bound_x<=1'd0;
						end
						else begin
							bound_x<=bound_x;
						end
					end
					else begin
						addr_x<=addr_x+1;
						if(addr_x>=269) begin
							bound_x<=1'd1;
						end
						else begin
							bound_x<=bound_x;
						end
					end
				end
				else begin
					addr_x<=addr_x;
					bound_x<=bound_x;
				end
				//y
				if(move_y) begin
					if(bound_y) begin
						addr_y<=addr_y-1;
						if(addr_y<=-189) begin
							bound_y<=1'd0;
						end
						else begin
							bound_y<=bound_y;
						end
					end
					else begin
						addr_y<=addr_y+1;
						if(addr_y>=189) begin
							bound_y<=1'd1;
						end
						else begin
							bound_y<=bound_y;
						end
					end
				end
				else begin
					addr_y<=addr_y;
					bound_y<=bound_y;
				end
			end
			else begin
				bound_x<=bound_x;
				bound_y<=bound_y;
				addr_x<=addr_x;
				addr_y<=addr_y;
			end

		end
	end
    always @(posedge clk or posedge rst) begin
        if(rst) begin
            vga_r <= 4'h0;
            vga_g <= 4'h0;
            vga_b <= 4'h0;
        end 
		else begin
            if(valid_flag) begin
				if((dx>=-49)&&(dx<=49)&&(dy>=-49)&&(dy<=49)) begin
					vga_r <= color_r;
					vga_g <= color_g;
					vga_b <= color_b;
				end
				else begin
					vga_r <= 4'h0;
					vga_g <= 4'h0;
					vga_b <= 4'h0;
				end
            end else begin
                vga_r <= 4'h0;
                vga_g <= 4'h0;
                vga_b <= 4'h0;
            end
        end
    end
    
    assign hsync = (h_counter < H_SYNC) ? 1'b0 : 1'b1;
    assign vsync = (v_counter < V_SYNC) ? 1'b0 : 1'b1;
    
    assign valid_flag = (h_counter >= (H_SYNC + H_SYNC_BACK_Porch)) &&
                        (h_counter < (H_SYNC + H_SYNC_BACK_Porch + H_SYNC_addr_xESSABLE_VIDEO)) &&
                        (v_counter >= (V_SYNC + V_SYNC_BACK_Porch)) &&
                        (v_counter < (V_SYNC + V_SYNC_BACK_Porch + V_SYNC_addr_xESSABLE_VIDEO));
endmodule

module division_clock(
    output vga_clk,
    input  clk,
    input  rst
);
    reg [27:0] cnt;
    assign vga_clk = cnt[1];
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt <= 28'd0;       
        end 
		else begin
            cnt <= cnt + 1'b1;  
        end
    end
endmodule

module color_change(
	input clk,
	input rst,
	input bound_x,
	input bound_y,
	output reg [3:0]color_r,
	output reg [3:0]color_g,
	output reg [3:0]color_b
);
	reg bound_x_dly,bound_y_dly;
	reg change;
	reg [2:0]state;
	parameter red=3'd0,
			  green=3'd1,
			  blue=3'd2,
			  white=3'd3,
			  pink=3'd4;
	always@(posedge clk or posedge rst) begin
		if(rst) begin
			bound_x_dly<=1'd0;
			bound_y_dly<=1'd0;
			change<=1'd0;
			state<=red;
		end
		else begin
			bound_x_dly<=bound_x;
			bound_y_dly<=bound_y;
			if((bound_x!=bound_x_dly)||(bound_y!=bound_y_dly)) begin	
				if(state>=4)begin
					state<=3'd0;
				end
				else begin
					state<=state+1;
				end
			end
			else begin
				state<=state;
			end
		end
	end
	always@(*) begin
		if(rst) begin
			color_r=4'd0;
			color_g=4'd0;
			color_b=4'd0;
		end
		else begin
			case(state)
				red: begin
					color_r=4'hf;
					color_g=4'h0;
					color_b=4'h0;
				end
				green: begin
					color_r=4'h0;
					color_g=4'hf;
					color_b=4'h0;
				end
				blue:begin
					color_r=4'h0;
					color_g=4'h0;
					color_b=4'hf;
				end
				white: begin
					color_r=4'hf;
					color_g=4'hf;
					color_b=4'hf;
				end
				pink: begin
					color_r=4'hf;
					color_g=4'h0;
					color_b=4'hf;
				end
				default: begin
					color_r=4'hf;
					color_g=4'h0;
					color_b=4'h0;
				end
			endcase
		end
	end
endmodule
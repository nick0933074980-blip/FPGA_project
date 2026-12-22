`timescale 1ns / 1ps

module homework4(
	input clk,
	input rst,
	input [1:0]button,
	output [7:0]led,
	output [3:0]vga_r,
	output [3:0]vga_g,
	output [3:0]vga_b,
	output hsync,
	output vsync
);
	wire move_right_w;
	wire serving_w;
	wire click_tick_w;
	wire [2:0]right_point_w;
	wire [2:0]left_point_w;
	wire left_button_out_w;
	wire right_button_out_w;
	wire vga_clk_w;
	wire gameover_w;
	wire game_star_w;
	wire start_game_w;
	wire [3:0]color_r_w;
	wire [3:0]color_g_w;
	wire [3:0]color_b_w;

	// 撌血隞餅          
	assign start_game_w = right_button_out_w || left_button_out_w;

	move			u1(.clk(clk), .rst(rst), .click_tick(click_tick_w), .led(led), .move_right(move_right_w), .serving(serving_w), .game_star(game_star_w));
	getpoint		u2(.clk(clk), .rst(rst), .click_tick(click_tick_w), .button({right_button_out_w, left_button_out_w}), .move_right(move_right_w), .serving(serving_w),
					   .right_point(right_point_w), .left_point(left_point_w), .led(led), .gameover(gameover_w), .game_star(game_star_w));
	div				u3(.clk(clk), .rst(rst), .click_tick(click_tick_w), .vga_clk(vga_clk_w));
	
	bt_bound		u4(.clk(clk), .rst(rst), .button(button[0]), .button_out(right_button_out_w)); //   摰嗆   
	bt_bound		u5(.clk(clk), .rst(rst), .button(button[1]), .button_out(left_button_out_w)); // 撌衣摰嗆   
	
	// 撠  led     VGA嚗       祕擃  LED   郊
	VGA				u7(.clk(vga_clk_w), .rst(rst), .led(led), .vga_r(vga_r), .vga_g(vga_g), .vga_b(vga_b), .hsync(hsync), .vsync(vsync),
					   .right_point(right_point_w), .left_point(left_point_w),.color_r(color_r_w),.color_g(color_g_w),.color_b(color_b_w));
	game			u8(.clk(clk), .rst(rst), .gameover(gameover_w), .star(start_game_w), .game_star(game_star_w));
	color_change 	u9(.clk(vga_clk_w),.rst(rst),.bound_x(move_right_w),.color_r(color_r_w),.color_g(color_g_w),.color_b(color_b_w));
endmodule

module game(
	input clk,
	input rst,
	input gameover,
	input star,
	output reg game_star
);
	reg state, n_state;

	always@(posedge clk or posedge rst) begin
		if(rst) begin
			state <= 1'd0;
		end
		else begin
			state <= n_state;
		end
	end

	always@(*) begin
		case(state)
			1'd0: begin
				game_star = 1'd0;
				if(star)
					n_state = 1'd1;
				else
					n_state = 1'd0;
			end
			1'd1: begin
				game_star = 1'd1;
				if(gameover)
					n_state = 1'd0;
				else
					n_state = 1'd1;
			end
			default: begin
				n_state   = 1'd0;
				game_star = 1'b0;
			end
		endcase
	end	
endmodule

module move(
	input clk,
	input rst,
	input click_tick,
	input move_right,
	input serving,
	input game_star,
	output reg [7:0]led
);
	always@(posedge clk or posedge rst) begin
		if(rst) begin
			led <= 8'b00000001; //   蔭     蝡舐    
		end
		else begin
			if(game_star) begin
				if(serving) begin
					if(move_right == 1'b0) begin
						led <= 8'b00000001; //        
					end
					else begin
						led <= 8'b10000000; // 撌阡     
					end
				end
				else begin
					if(click_tick) begin
						if(move_right) begin
							led <= led >> 1;
						end
						else begin
							led <= led << 1;
						end
					end
				end
			end
			else begin
				led <= 8'b00000001; //        蝡 
			end
		end
	end
endmodule

module getpoint(
	input clk,
	input rst,
	input click_tick,
	input [1:0]button, // button[1]:   摰嗆   , button[0]: 撌衣摰嗆   
	input [7:0]led,
	input game_star,
	output reg move_right,
	output reg serving,
	output reg [2:0]right_point,
	output reg [2:0]left_point,
	output reg gameover
);
	reg [1:0] btn_dly;
	wire right_press = button[1] && ~btn_dly[1];
	wire left_press  = button[0] && ~btn_dly[0];

	always@(posedge clk or posedge rst) begin
		if(rst) begin
			btn_dly     <= 2'b0;
			move_right  <= 1'b0;
			serving     <= 1'b1;
			right_point <= 3'd0;
			left_point  <= 3'd0;
			gameover    <= 1'd0;
		end
		else begin
			btn_dly <= button;

			if(~game_star) begin
				right_point <= 3'd0;
				left_point  <= 3'd0;
				gameover    <= 1'b0;
				move_right  <= 1'b0;
				serving     <= 1'b1;
			end
			else begin
				if((right_point == 3'd5) || (left_point == 3'd5)) begin
					gameover <= 1'd1;
				end
				else begin
					gameover <= 1'd0;

					if(serving) begin
						if(move_right == 1'b0) begin
							if(right_press) begin
								serving <= 1'b0;
							end
						end
						else begin
							if(left_press) begin
								serving <= 1'b0;
							end
						end
					end
					else begin
						if(move_right == 1'b0) begin //   迤敺 撌阡   
							if(led == 8'b10000000) begin // 撌阡 迤蝣箸    
								if(left_press) begin
									move_right <= 1'b1;
								end
							end
							else if(led == 8'b10000000 && click_tick) begin // 頞      
								right_point <= right_point + 1'b1;
								serving     <= 1'b1;
								move_right  <= 1'b0;
							end
							else begin //    楝憌 葉
								if(left_press) begin // 撌阡        ->  閬仃   
									right_point <= right_point + 1'b1;
									serving     <= 1'b1;
									move_right  <= 1'b0;
								end
							end
						end
						else begin //   迤敺      
							if(led == 8'b00000001) begin //    迤蝣箸    
								if(right_press) begin
									move_right <= 1'b0;
								end
							end
							else if(led == 8'b00000001 && click_tick) begin // 頞      
								left_point <= left_point + 1'b1;
								serving    <= 1'b1;
								move_right <= 1'b1;
							end
							else begin //    楝憌 葉
								if(right_press) begin //           ->  閬仃   
									left_point <= left_point + 1'b1;
									serving    <= 1'b1;
									move_right <= 1'b1;
								end
							end
						end
					end
				end
			end
		end
	end
endmodule

module div(
	input clk,
	input rst,
	output reg click_tick,
	output wire vga_clk
);
	reg [24:0] cnt;
	assign vga_clk = cnt[1];

	always@(posedge clk or posedge rst) begin
		if(rst) begin
			cnt        <= 25'd0;
			click_tick <= 1'b0;
		end
		else begin
			cnt <= cnt + 1'b1;
			if(cnt == 25'd25000000) begin
				cnt        <= 25'd0;
				click_tick <= 1'b1;
			end
			else begin
				click_tick <= 1'b0;
			end
		end
	end
endmodule

module bt_bound(
	input clk,
	input rst,
	input button,
	output wire button_out
);
	assign button_out = (sig & ~sig_dly);
	reg sig, sig_dly;
	reg [23:0]cnt;
	parameter bound = 24'h0186A0;

	always@(posedge clk or posedge rst) begin
		if(rst) begin
			sig <= 1'd0;
			cnt <= 24'd0;
		end
		else begin
			if(button) begin
				if(cnt >= bound) begin
					sig <= 1'd1;
				end
				else begin
					cnt <= cnt + 1;
					sig <= 1'd0;
				end
			end
			else begin
				cnt <= 24'd0;
				sig <= 1'd0;
			end
		end
	end

	always@(posedge clk or posedge rst) begin
		if(rst) begin
			sig_dly <= 1'd0;
		end
		else begin
			sig_dly <= sig;
		end
	end
endmodule

module VGA(
	input clk,
	input rst,
	input [7:0]led,
	input [2:0]right_point,
	input [2:0]left_point,
	input [3:0]color_r,
	input [3:0]color_g,
	input [3:0]color_b,
	output reg [3:0]vga_r,
	output reg [3:0]vga_g,
	output reg [3:0]vga_b,
	output wire hsync,
	output wire vsync
);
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
	wire [9:0] pixel_x, pixel_y;
	wire valid_flag;
	reg [6:0] r_seg, l_seg;
	wire left_a, left_b, left_c, left_d, left_e, left_f, left_g;
	wire right_a, right_b, right_c, right_d, right_e, right_f, right_g;
	wire show_r_num;
	wire show_l_num;

	assign pixel_x = h_counter - (H_SYNC + H_SYNC_BACK_Porch);
	assign pixel_y = v_counter - (V_SYNC + V_SYNC_BACK_Porch);

	// ===== 銝 嚗 8    LED   郊   漣璅  (銝剖   y = 120, 瘥撖  80px) =====
	wire ball_y_in    = (pixel_y >= 100 && pixel_y < 140); //     擃漲 40px
	wire ball_y_frame = (pixel_y >= 96  && pixel_y < 144); //   漣憭  漲 48px

	wire [7:0] slot_in;
	wire [7:0] slot_frame;

	// led[7] (  撌 )   led[0] (   )
	assign slot_in[0] = ball_y_in && (pixel_x >= 20  && pixel_x < 60);
	assign slot_in[1] = ball_y_in && (pixel_x >= 100 && pixel_x < 140);
	assign slot_in[2] = ball_y_in && (pixel_x >= 180 && pixel_x < 220);
	assign slot_in[3] = ball_y_in && (pixel_x >= 260 && pixel_x < 300);
	assign slot_in[4] = ball_y_in && (pixel_x >= 340 && pixel_x < 380);
	assign slot_in[5] = ball_y_in && (pixel_x >= 420 && pixel_x < 460);
	assign slot_in[6] = ball_y_in && (pixel_x >= 500 && pixel_x < 540);
	assign slot_in[7] = ball_y_in && (pixel_x >= 580 && pixel_x < 620);

	assign slot_frame[0] = ball_y_frame && (pixel_x >= 16  && pixel_x < 64);
	assign slot_frame[1] = ball_y_frame && (pixel_x >= 96  && pixel_x < 144);
	assign slot_frame[2] = ball_y_frame && (pixel_x >= 176 && pixel_x < 224);
	assign slot_frame[3] = ball_y_frame && (pixel_x >= 256 && pixel_x < 304);
	assign slot_frame[4] = ball_y_frame && (pixel_x >= 336 && pixel_x < 384);
	assign slot_frame[5] = ball_y_frame && (pixel_x >= 416 && pixel_x < 464);
	assign slot_frame[6] = ball_y_frame && (pixel_x >= 496 && pixel_x < 544);
	assign slot_frame[7] = ball_y_frame && (pixel_x >= 576 && pixel_x < 624);

	wire active_ball_pixel = |(slot_in & led); //    漁韏瑞   
	wire any_slot_in       = |slot_in;         // 隞颱   漣  
	wire any_slot_frame    = |slot_frame;      // 隞颱   漣憭  

	// ===== 銝 嚗 挾憿舐內   摨扳   (pixel_y: 280 ~ 440) =====
	assign left_a = (pixel_x >= 135 && pixel_x < 185) && (pixel_y >= 280 && pixel_y < 300);
	assign left_b = (pixel_x >= 165 && pixel_x < 185) && (pixel_y >= 300 && pixel_y < 350);
	assign left_c = (pixel_x >= 165 && pixel_x < 185) && (pixel_y >= 370 && pixel_y < 420);
	assign left_d = (pixel_x >= 135 && pixel_x < 185) && (pixel_y >= 420 && pixel_y < 440);
	assign left_e = (pixel_x >= 135 && pixel_x < 155) && (pixel_y >= 370 && pixel_y < 420);
	assign left_f = (pixel_x >= 135 && pixel_x < 155) && (pixel_y >= 300 && pixel_y < 350);
	assign left_g = (pixel_x >= 135 && pixel_x < 185) && (pixel_y >= 350 && pixel_y < 370);

	assign right_a = (pixel_x >= 455 && pixel_x < 505) && (pixel_y >= 280 && pixel_y < 300);
	assign right_b = (pixel_x >= 485 && pixel_x < 505) && (pixel_y >= 300 && pixel_y < 350);
	assign right_c = (pixel_x >= 485 && pixel_x < 505) && (pixel_y >= 370 && pixel_y < 420);
	assign right_d = (pixel_x >= 455 && pixel_x < 505) && (pixel_y >= 420 && pixel_y < 440);
	assign right_e = (pixel_x >= 455 && pixel_x < 475) && (pixel_y >= 370 && pixel_y < 420);
	assign right_f = (pixel_x >= 455 && pixel_x < 475) && (pixel_y >= 300 && pixel_y < 350);
	assign right_g = (pixel_x >= 455 && pixel_x < 505) && (pixel_y >= 350 && pixel_y < 370);

	assign show_r_num = (right_a && r_seg[6]) || (right_b && r_seg[5]) || (right_c && r_seg[4]) || (right_d && r_seg[3]) ||
						(right_e && r_seg[2]) || (right_f && r_seg[1]) || (right_g && r_seg[0]);

	assign show_l_num = (left_a && l_seg[6]) || (left_b && l_seg[5]) || (left_c && l_seg[4]) || (left_d && l_seg[3]) ||
						(left_e && l_seg[2]) || (left_f && l_seg[1]) || (left_g && l_seg[0]);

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

	always@(*) begin
		if(right_point==0)      r_seg = 7'b1111110;
		else if(right_point==1) r_seg = 7'b0110000;
		else if(right_point==2) r_seg = 7'b1101101;
		else if(right_point==3) r_seg = 7'b1111001;
		else if(right_point==4) r_seg = 7'b0110011;
		else                    r_seg = 7'b1011011; // 5

		if(left_point==0)      l_seg = 7'b1111110;
		else if(left_point==1) l_seg = 7'b0110000;
		else if(left_point==2) l_seg = 7'b1101101;
		else if(left_point==3) l_seg = 7'b1111001;
		else if(left_point==4) l_seg = 7'b0110011;
		else                   l_seg = 7'b1011011; // 5
	end

	always @(posedge clk or posedge rst) begin
		if(rst) begin
			vga_r <= 4'h0;
			vga_g <= 4'h0;
			vga_b <= 4'h0;
		end 
		else begin
			if(valid_flag) begin
				if(pixel_y < 238) begin
					// ===== 銝 嚗＊蝷箄   LED   郊    8      =====
					if(active_ball_pixel) begin
						vga_r <= color_r;
						vga_g <= color_g;
						vga_b <= color_b;
					end
					else if(any_slot_in) begin
						//      漣  嚗楛  嚗 
						vga_r <= 4'h2;
						vga_g <= 4'h2;
						vga_b <= 4'h2;
					end
					else if(any_slot_frame) begin
						//   漣憭  椰       蝝 /    內嚗擗 獢  
						if(slot_frame[7]) begin
							vga_r <= 4'hf;
							vga_g <= 4'h3;
							vga_b <= 4'h3;
						end
						else if(slot_frame[0]) begin
							vga_r <= 4'h3;
							vga_g <= 4'h6;
							vga_b <= 4'hf;
						end
						else begin
							vga_r <= 4'h8;
							vga_g <= 4'h8;
							vga_b <= 4'h8;
						end
					end
					else begin
						// 銝   嚗 嚗 
						vga_r <= 4'h0;
						vga_g <= 4'h0;
						vga_b <= 4'h0;
					end
				end
				else if(pixel_y < 242) begin
					// ===== 銝剖亢      嚗  =====
					vga_r <= 4'hf;
					vga_g <= 4'hf;
					vga_b <= 4'hf;
				end
				else begin
					// ===== 銝 嚗＊蝷箏椰  摰嗅  =====
					if(pixel_x <= 320) begin
						if(show_l_num) begin
							vga_r <= 4'hf;
							vga_g <= 4'hf;
							vga_b <= 4'hf;
						end
						else begin
							vga_r <= 4'hf;
							vga_g <= 4'h0;
							vga_b <= 4'h0;
						end
					end
					else begin
						if(show_r_num) begin
							vga_r <= 4'hf;
							vga_g <= 4'hf;
							vga_b <= 4'hf;
						end
						else begin
							vga_r <= 4'h0;
							vga_g <= 4'h0;
							vga_b <= 4'hf;
						end
					end
				end
			end 
			else begin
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

module color_change(
	input clk,
	input rst,
	input bound_x,
	output reg [3:0]color_r,
	output reg [3:0]color_g,
	output reg [3:0]color_b
);
	reg bound_x_dly;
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
			change<=1'd0;
			state<=red;
		end
		else begin
			bound_x_dly<=bound_x;
			if(bound_x!=bound_x_dly) begin	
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
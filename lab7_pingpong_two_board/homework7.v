`timescale 1ns / 1ps

module homework7(
    input clk,              // 100MHz 系統時脈 (Y9)
    input rst,              // 同步重置鍵 (BTNC = P16)，按任一板即重置雙板
    input player,           // 身分開關 (SW0 = F22): 0 -> 左板(1號板), 1 -> 右板(2號板)
    input [1:0] button,     // button[1]: 左玩家 (BTNU = T18), button[0]: 右玩家 (BTND = R16)
    inout link_io,          // 跨板雙向通訊腳位 (JA2 Pin 19 = Y11)
    output [7:0] led        // 8 顆實體 LED 輸出 (LED7~LED0)
);

    wire is_board1;
    wire move_tick;
    wire rst_pulse;
    wire btn_left_pulse;
    wire btn_right_pulse;
    wire active_hit_btn;

    wire link_out_en;
    wire link_out_data;
    wire link_in_data;

    // 1. 決定板子身分 (2 級同步器，避免亞穩態)
    choose_board u_choose (
        .player(player),
        .choose_board(is_board1)
    );

    // 2. BTNC 重置鍵除彈跳與單脈衝 (避免拿原始 rst 切斷自身發送計數)
    button_bound u_btn_rst (
        .clk(clk),
        .button(rst),
        .button_b(rst_pulse)
    );

    // 3. 球速除頻器 (每 0.25 秒移動一格)
    div u_div (
        .clk(clk),
        .rst_pulse(rst_pulse),
        .move_tick(move_tick)
    );

    // 4. 擊球按鈕除彈跳與單週期脈衝
    button_bound u_btn_left (
        .clk(clk),
        .button(button[1]),
        .button_b(btn_left_pulse)
    );

    button_bound u_btn_right (
        .clk(clk),
        .button(button[0]),
        .button_b(btn_right_pulse)
    );

    assign active_hit_btn = is_board1 ? btn_right_pulse : btn_left_pulse;

    // 5. 單線雙向三態緩衝器 (平時為 1'bz 輸入接收，發送時才輸出 1'b1，不會互相短路)
    assign link_io      = link_out_en ? link_out_data : 1'bz;
    assign link_in_data = link_io;

    // 6. 跨板乒乓球核心控制邏輯 (含單線雙板同步重置)
    pong_core_1wire u_core (
        .clk(clk),
        .rst_pulse(rst_pulse),
        .move_tick(move_tick),
        .is_board1(is_board1),
        .hit_btn(active_hit_btn),
        .link_in(link_in_data),
        .link_out_en(link_out_en),
        .link_out(link_out_data),
        .led(led)
    );

endmodule

module choose_board(
    input player,
    output wire choose_board
);
    assign choose_board = player;
endmodule

// ==========================================
// 模組 2: 球速除頻器 (0.25 秒產生一次 move_tick)
// ==========================================
module div(
    input clk,
    input rst_pulse,
    output wire move_tick
);
    reg [24:0] speed_cnt = 25'd0;
    localparam SPEED_MAX = 25'd25_000_000; // 0.25 秒 @ 100MHz
    assign move_tick = (speed_cnt == SPEED_MAX);

    always @(posedge clk) begin
        if (rst_pulse || speed_cnt >= SPEED_MAX)
            speed_cnt <= 25'd0;
        else
            speed_cnt <= speed_cnt + 1'b1;
    end
endmodule

// ==========================================
// 模組 3: 按鈕雙級同步、除彈跳與單脈衝輸出
// ==========================================
module button_bound(
    input clk,
    input button,
    output wire button_b
);
    reg btn_s0 = 1'b0;
    reg btn_s1 = 1'b0;
    reg [20:0] cnt = 21'd0;
    reg sig = 1'b0;
    reg sig_dly = 1'b0;
    localparam BOUND = 21'd1_000_000; // 約 10ms 除彈跳 (@100MHz)

    assign button_b = sig && ~sig_dly;

    always @(posedge clk) begin
        btn_s0 <= button;
        btn_s1 <= btn_s0;

        if (btn_s1) begin
            if (cnt < BOUND)
                cnt <= cnt + 1'b1;
            else
                sig <= 1'b1;
        end else begin
            cnt <= 21'd0;
            sig <= 1'b0;
        end

        sig_dly <= sig;
    end
endmodule

// ==========================================
// 模組 4: 精準脈衝跨板乒乓球核心邏輯 (含單線同步重置)
// ==========================================
module pong_core_1wire(
    input clk,
    input rst_pulse,
    input move_tick,
    input is_board1,
    input hit_btn,
    input link_in,
    output wire link_out_en,
    output wire link_out,
    output reg [7:0] led = 8'b0000_0000
);
    localparam S_WAIT     = 2'd0;
    localparam S_SERVE    = 2'd1;
    localparam S_PLAY     = 2'd2;
    localparam S_GAMEOVER = 2'd3;

    localparam WIN_SCORE  = 3'd5;

    // 精準脈衝時間參數 (@ 100MHz，27-bit 可計數至 1.34 秒)
    localparam PULSE_BALL    = 27'd10_000_000;  // 0.10 秒 = 傳球脈衝
    localparam PULSE_SCORE   = 27'd30_000_000;  // 0.30 秒 = 失分通知脈衝
    localparam PULSE_RST     = 27'd90_000_000;  // 0.90 秒 = 跨板同步重置脈衝
    localparam MIN_VALID     = 27'd2_000_000;   // 0.02 秒 = 濾除雜訊門檻
    localparam THRESHOLD_BS  = 27'd20_000_000;  // 0.20 秒 = 傳球 vs 得分分界
    localparam THRESHOLD_RST = 27'd45_000_000;  // 0.45 秒 = 觸發同步重置門檻
    localparam RX_CNT_MAX    = 27'd100_000_000; // 1.00 秒 = 計數飽和上限
    localparam GUARD_CYCLES  = 20'd100_000;     // 1 ms   = 發送/重置後保護窗

    reg [1:0]  state       = S_WAIT;
    reg [2:0]  left_point  = 3'd0;
    reg [2:0]  right_point = 3'd0;
    reg        ball_dir    = 1'b0;
    reg        hit_latch   = 1'b0;
    reg        blink_flag  = 1'b0;
    reg [3:0]  init_cnt    = 4'd0;
    reg        init_done   = 1'b0;
    reg        rst_lockout = 1'b0; // 收到對方重置後鎖定，等線路回 0 才解鎖

    // 發送端獨立計數器與保護窗
    reg [26:0] tx_cnt    = 27'd0;
    reg [19:0] guard_cnt = 20'd0;
    assign link_out_en = (tx_cnt > 27'd0);
    assign link_out    = (tx_cnt > 27'd0);

    // 接收端同步器與脈衝寬度測量
    reg [2:0]  rx_sync     = 3'b000;
    reg [26:0] rx_high_cnt = 27'd0;
    wire rx_level        = rx_sync[1];
    wire rx_fall         = !rx_sync[1] && rx_sync[2];
    wire rx_ready        = (tx_cnt == 27'd0) && (guard_cnt == 20'd0);
    wire remote_rst_trig = rx_ready && !rst_lockout && rx_level && (rx_high_cnt >= THRESHOLD_RST);

    // 合法擊球區間判斷
    wire is_valid_hit = (!is_board1 && ball_dir == 1'b0 && led == 8'b1000_0000) ||
                        ( is_board1 && ball_dir == 1'b1 && led == 8'b0000_0001);

    always @(posedge clk) begin
        rx_sync <= {rx_sync[1:0], link_in};
    end

    // 所有狀態都持續測量高電位寬度，以便隨時偵測對方的重置脈衝
    always @(posedge clk) begin
        if (rst_pulse || remote_rst_trig) begin
            rx_high_cnt <= 27'd0;
        end else if (rx_ready && !rst_lockout && rx_level) begin
            if (rx_high_cnt < RX_CNT_MAX)
                rx_high_cnt <= rx_high_cnt + 1'b1;
        end else begin
            rx_high_cnt <= 27'd0;
        end
    end

    always @(posedge clk) begin
        if (rst_pulse) begin
            // 1. 本板按下 BTNC：重置本板並送出 0.90 秒脈衝同步重置另一板
            left_point  <= 3'd0;
            right_point <= 3'd0;
            hit_latch   <= 1'b0;
            tx_cnt      <= PULSE_RST;
            guard_cnt   <= GUARD_CYCLES;
            rst_lockout <= 1'b0;
            state       <= S_WAIT;
            led         <= 8'b0000_0000;
            ball_dir    <= 1'b0;
            blink_flag  <= 1'b0;
            init_cnt    <= 4'd0;
            init_done   <= 1'b0;
        end else if (remote_rst_trig) begin
            // 2. 收到對方重置脈衝：同步重置本板（不回傳，避免無限迴圈）
            left_point  <= 3'd0;
            right_point <= 3'd0;
            hit_latch   <= 1'b0;
            tx_cnt      <= 27'd0;
            guard_cnt   <= GUARD_CYCLES;
            rst_lockout <= 1'b1;
            state       <= S_WAIT;
            led         <= 8'b0000_0000;
            ball_dir    <= 1'b0;
            blink_flag  <= 1'b0;
            init_cnt    <= 4'd0;
            init_done   <= 1'b0;
        end else begin
            // 發送計數器、重置解鎖與保護窗倒數
            if (tx_cnt > 27'd0) begin
                tx_cnt    <= tx_cnt - 1'b1;
                guard_cnt <= GUARD_CYCLES;
            end else if (rst_lockout && !rx_level) begin
                rst_lockout <= 1'b0;
                guard_cnt   <= GUARD_CYCLES;
            end else if (guard_cnt > 20'd0) begin
                guard_cnt <= guard_cnt - 1'b1;
            end

            // 檢查是否達成 5 分勝利條件 (等最後一顆失分長脈衝送完才進入結束畫面)
            if ((left_point >= WIN_SCORE || right_point >= WIN_SCORE) && tx_cnt == 27'd0) begin
                if (state != S_GAMEOVER) begin
                    state      <= S_GAMEOVER;
                    blink_flag <= 1'b0;
                    led        <= {1'b0, left_point, 1'b0, right_point};
                end else if (move_tick) begin
                    blink_flag <= ~blink_flag;
                    led        <= blink_flag ? {1'b0, left_point, 1'b0, right_point} : 8'b0000_0000;
                end
            end else begin
                case (state)
                    // ----------------------------------
                    // 狀態 0: 等待開局初始化或對方訊息
                    // ----------------------------------
                    S_WAIT: begin
                        led       <= 8'b0000_0000;
                        hit_latch <= 1'b0;

                        if (!init_done) begin
                            // 等發送結束、線路回歸低電位且穩定後，只決定一次開局發球板
                            if (rx_ready && !rx_level && !rst_lockout) begin
                                if (init_cnt < 4'd15) begin
                                    init_cnt <= init_cnt + 1'b1;
                                end else begin
                                    init_done <= 1'b1;
                                    if (!is_board1) begin
                                        state    <= S_SERVE;
                                        led      <= 8'b1000_0000; // 1 號板亮 LED7 等待發球
                                        ball_dir <= 1'b1;
                                    end
                                end
                            end else begin
                                init_cnt <= 4'd0;
                            end
                        end else if (rx_ready && !rst_lockout && rx_fall && rx_high_cnt > MIN_VALID && rx_high_cnt < THRESHOLD_RST) begin
                            if (rx_high_cnt < THRESHOLD_BS) begin
                                // 收到 0.10 秒短脈衝：球飛過來了
                                state <= S_PLAY;
                                if (!is_board1) begin
                                    led      <= 8'b0000_0001; // 1 號板從 LED0 接回球
                                    ball_dir <= 1'b0;
                                end else begin
                                    led      <= 8'b1000_0000; // 2 號板從 LED7 接球
                                    ball_dir <= 1'b1;
                                end
                            end else begin
                                // 收到 0.30 秒長脈衝：對方失誤 -> 我方得分並取得發球權
                                if (!is_board1) begin
                                    left_point <= left_point + 1'b1;
                                    if (left_point + 1'b1 < WIN_SCORE) begin
                                        led      <= 8'b1000_0000; // 1 號板得分，亮 LED7 待機
                                        ball_dir <= 1'b1;
                                        state    <= S_SERVE;
                                    end
                                end else begin
                                    right_point <= right_point + 1'b1;
                                    if (right_point + 1'b1 < WIN_SCORE) begin
                                        led      <= 8'b0000_0001; // 2 號板得分，亮 LED0 待機
                                        ball_dir <= 1'b0;
                                        state    <= S_SERVE;
                                    end
                                end
                            end
                        end
                    end

                    // ----------------------------------
                    // 狀態 1: 得分者發球待機
                    // ----------------------------------
                    S_SERVE: begin
                        hit_latch <= 1'b0;
                        if (hit_btn)
                            state <= S_PLAY;
                    end

                    // ----------------------------------
                    // 狀態 2: 球在本板移動 (含提早揮拍失分判定)
                    // ----------------------------------
                    S_PLAY: begin
                        // 提早揮拍失分判定
                        if (hit_btn && !is_valid_hit) begin
                            if (!is_board1)
                                right_point <= right_point + 1'b1;
                            else
                                left_point <= left_point + 1'b1;
                            tx_cnt    <= PULSE_SCORE;
                            led       <= 8'b0000_0000;
                            hit_latch <= 1'b0;
                            state     <= S_WAIT;
                        end else begin
                            // 合法擊球鎖存
                            if (hit_btn && is_valid_hit)
                                hit_latch <= 1'b1;

                            // 球體移動與跨板傳送
                            if (move_tick) begin
                                if (!is_board1) begin
                                    // --- 1 號板 (左板) ---
                                    if (ball_dir == 1'b1) begin
                                        if (led == 8'b0000_0001) begin
                                            tx_cnt    <= PULSE_BALL; // 傳給 2 號板
                                            led       <= 8'b0000_0000;
                                            hit_latch <= 1'b0;
                                            state     <= S_WAIT;
                                        end else begin
                                            led <= led >> 1;
                                        end
                                    end else begin
                                        if (led == 8'b1000_0000) begin
                                            if (hit_latch || hit_btn) begin
                                                ball_dir  <= 1'b1;
                                                led       <= led >> 1;
                                                hit_latch <= 1'b0;
                                            end else begin
                                                right_point <= right_point + 1'b1;
                                                tx_cnt      <= PULSE_SCORE;
                                                led         <= 8'b0000_0000;
                                                hit_latch   <= 1'b0;
                                                state       <= S_WAIT;
                                            end
                                        end else begin
                                            led <= led << 1;
                                        end
                                    end
                                end else begin
                                    // --- 2 號板 (右板) ---
                                    if (ball_dir == 1'b0) begin
                                        if (led == 8'b1000_0000) begin
                                            tx_cnt    <= PULSE_BALL; // 傳回 1 號板
                                            led       <= 8'b0000_0000;
                                            hit_latch <= 1'b0;
                                            state     <= S_WAIT;
                                        end else begin
                                            led <= led << 1;
                                        end
                                    end else begin
                                        if (led == 8'b0000_0001) begin
                                            if (hit_latch || hit_btn) begin
                                                ball_dir  <= 1'b0;
                                                led       <= led << 1;
                                                hit_latch <= 1'b0;
                                            end else begin
                                                left_point <= left_point + 1'b1;
                                                tx_cnt     <= PULSE_SCORE;
                                                led        <= 8'b0000_0000;
                                                hit_latch  <= 1'b0;
                                                state      <= S_WAIT;
                                            end
                                        end else begin
                                            led <= led >> 1;
                                        end
                                    end
                                end
                            end
                        end
                    end

                    default: state <= S_WAIT;
                endcase
            end
        end
    end
endmodule
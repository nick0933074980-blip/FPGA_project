`timescale 1ns / 1ps

module homework2_2(
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] frequency,
    output wire       led
);
    wire click_w;

    // 除頻器
    div u_div (
        .clk   (clk),
        .rst   (rst),
        .click (click_w)
    );

    // 呼吸燈 PWM 核心（模擬時可將 SPEED_MAX 調小，例如 10，方便快速觀察波形）
    breathing_led #(
        .SPEED_MAX(17'd20)
    ) u_breathing_led (
        .clk       (click_w),
        .rst       (rst),
        .frequency (frequency),
        .led       (led)
    );

endmodule

module breathing_led #(
    parameter SPEED_MAX = 17'd100000 // 上板用 100000；模擬時建議改成 5 或 10
)(
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] frequency,
    output reg        led
);
    reg [7:0]  pwm_cnt;
    reg [7:0]  duty;
    reg        dir;
    reg [16:0] speed_cnt;

    wire duty_en = (speed_cnt == SPEED_MAX);

    // 1. 呼吸速度計數器
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            speed_cnt <= 17'd0;
        end else if (speed_cnt < SPEED_MAX) begin
            speed_cnt <= speed_cnt + 1'b1;
        end else begin
            speed_cnt <= 17'd0;
        end
    end

    // 2. 三角波工作週期 (Duty Cycle) 調變
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            duty <= 8'd0;
            dir  <= 1'b1;
        end else if (duty_en) begin
            if (dir) begin
                if (duty >= frequency) begin
                    dir  <= 1'b0;
                    duty <= duty - 1'b1;
                end else begin
                    duty <= duty + 1'b1;
                end
            end else begin
                if (duty == 8'd0) begin
                    dir  <= 1'b1;
                    duty <= duty + 1'b1;
                end else begin
                    duty <= duty - 1'b1;
                end
            end
        end
    end

    // 3. PWM 載波計數器
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pwm_cnt <= 8'd0;
        end else if (pwm_cnt >= frequency) begin
            pwm_cnt <= 8'd0;
        end else begin
            pwm_cnt <= pwm_cnt + 1'b1;
        end
    end

    // 4. PWM 比較輸出
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            led <= 1'b0;
        end else begin
            led <= (pwm_cnt < duty) ? 1'b1 : 1'b0;
        end
    end

endmodule

module div(
    input  wire clk,
    input  wire rst,
    output wire click
);
    reg [26:0] cnt;

    assign click = cnt[0]; // 2 除頻

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt <= 27'd0;
        end else begin
            cnt <= cnt + 1'b1;
        end
    end
endmodule
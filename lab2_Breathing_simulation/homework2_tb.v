`timescale 1ns / 1ps

module tb_homework2_2;

    reg        clk;
    reg        rst;
    reg  [7:0] frequency;
    wire       led;

    homework2_2 uut (
        .clk       (clk),
        .rst       (rst),
        .frequency (frequency),
        .led       (led)
    );

    // 產生 50MHz 時脈 (週期 20ns)
    always #10 clk = ~clk;

    initial begin
        clk       = 0;
        rst       = 1;
        frequency = 8'd10; // PWM 週期設為 10 階，波形比例最清晰

        // 解除重置
        #100;
        rst = 0;

        // SPEED_MAX = 20、frequency = 10 時，完成一次「0 -> 10 -> 0」呼吸循環約需 17us
        // 這裡跑 40us，可以完整看到兩次漸亮漸暗的呼吸波形
        #40_000;

        $display("=== 模擬結束 ===");
        $stop;
    end

endmodule
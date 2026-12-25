# FPGA 專題實習 (FPGA_project)

本專案收錄 **FPGA 專題實習** 課程之 Verilog HDL 實作與模擬作業，內容涵蓋有限狀態機（FSM）、PWM 呼吸燈、按鍵去彈跳、VGA 時序控制與雙人乒乓球遊戲整合應用。

- **作者**：彭宏九（C113112132）
- **使用工具**：Verilog HDL / Xilinx Vivado

---

## 專案總覽與 Demo 影片

> 點擊「Demo 影片」欄位連結即可跳轉至 YouTube 觀看實機展示。

| 實驗 | 資料夾 | 主題與核心功能 | 驗證方式 | Demo 影片 |
| :--- | :--- | :--- | :--- | :--- |
| **Lab 1** | [`lab1_count`](./lab1_count) | **雙計數器與 FSM 交替控制**：`0→9` 上數與 `253→17` 下數交替運作 | Testbench 模擬 | — |
| **Lab 2** | [`lab2_Breathing_simulation`](./lab2_Breathing_simulation) | **參數化 PWM 呼吸燈模擬**：三角波工作週期調變漸亮漸暗 | Testbench 模擬 | — |
| **Lab 3** | [`lab3_Breathing`](./lab3_Breathing) | **進階 PWM 呼吸燈**：整合除頻、按鍵去彈跳、速度調整與 RGB 變色 | 實機驗證 | [前往 YouTube 觀看](https://youtube.com/shorts/4y2JS-fue5Y?feature=share) |
| **Lab 4** | [`lab4_VGA`](./lab4_VGA) | **VGA 移動變色方塊**：640×480@60Hz 掃描、邊界反彈與 5 色循環 | 實機驗證 | [前往 YouTube 觀看](https://youtube.com/shorts/W6ev11xE8og?feature=share) |
| **Lab 5** | [`lab5_pingpong`](./lab5_pingpong) | **雙人 LED 乒乓球遊戲**：發球／擊球／犯規判定與 5 分制 VGA 計分板 | 實機驗證 | [前往 YouTube 觀看](https://youtube.com/shorts/_2NNiiHup-w?feature=share) |
| **Lab 6** | [`lab6_pingpong+VGA`](./lab6_pingpong+VGA) | **乒乓球遊戲 + VGA 同步顯示**：上半部同步 8 顆球位變色、下半部紅藍底七段計分板 | 實機驗證 | [前往 YouTube 觀看](https://youtu.be/dxlvNxsr6mY) |
| **Lab 7** | [`lab7_pingpong_two_board`](.lab7_pingpong_two_board) | **雙版乒乓球** : 發球／擊球／犯規判定與 5 分制 LED顯示與板子互傳 | 實機驗證 | [前往 YouTube 觀看](https://youtube.com/shorts/uGxWaGPchSI?feature=share) |

---

## 目錄結構

```text
FPGA_project/
├── lab1_count/                 # 雙計數器與 FSM（含 Testbench 與模擬波形）
├── lab2_Breathing_simulation/  # 參數化呼吸燈模擬（含 Testbench 與模擬波形）
├── lab3_Breathing/             # 進階呼吸燈實作（按鍵控制速度與顏色）
├── lab4_VGA/                   # VGA 顯示與碰撞變色方塊
├── lab5_pingpong/              # 雙人 LED 乒乓球遊戲與計分板
├── lab6_pingpong+VGA/          # 乒乓球遊戲整合 VGA 同步球位顯示
├── lab7_pingpong_two_board/    # 雙板乒乓球
└── README.md                   # 專案總覽與 Demo 影片連結

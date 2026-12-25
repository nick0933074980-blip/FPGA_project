# FPGA 專題實習 - Lab 7 單線雙向通訊跨板乒乓球系統

* **姓名**：彭宏九
* **學號**：C113112132
* **頂層模組名稱**：`homework7`
* **適用平台**：雙片 Xilinx FPGA 開發板（例如 ZedBoard，系統時脈 $100\text{ MHz}$）

---

## 1. 專案簡介

本專案實作一套**僅需單一條訊號線（`link_io`）即可進行雙向通訊的跨板乒乓球對戰系統**。兩片 FPGA 開發板透過身分開關 `SW0`（`player`）設定為「左板（1 號板）」與「右板（2 號板）」，雙方使用**脈衝寬度編碼（Pulse Width Encoding）**在單一 `inout` 腳位上傳遞「傳球」、「失分通知」與「跨板同步重置」三種訊號，並搭配三態緩衝器（Tri-state Buffer）防止兩板同時輸出造成硬體短路。

---

## 2. 系統總覽與頂層接腳定義

| 訊號名稱 | 方向 | 位寬 | 腳位說明 | 功能說明 |
| :--- | :--- | :--- | :--- | :--- |
| `clk` | Input | 1-bit | `Y9` | $100\text{ MHz}$ 系統主時脈輸入 |
| `rst` | Input | 1-bit | `BTNC` (`P16`) | 同步重置鍵（按下任一板即可透過單線同步重置雙板） |
| `player` | Input | 1-bit | `SW0` (`F22`) | 身分切換開關：`0` 為左板（1 號板）、`1` 為右板（2 號板） |
| `button` | Input | 2-bit | `BTNU` (`T18`), `BTND` (`R16`) | `button[1]` 為左玩家擊球鍵、`button[0]` 為右玩家擊球鍵 |
| `link_io` | Inout | 1-bit | `JA2 Pin 19` (`Y11`) | 跨板單線雙向通訊腳位（平時為高阻抗 `1'bz`） |
| `led` | Output | 8-bit | `LED7 ~ LED0` | 8 顆實體 LED，呈現球體移動與結束比分 |

---

## 3. 系統架構與週邊模組說明

![Lab 7 系統架構圖](./architecture.png)

頂層模組 `homework7` 整合了五個功能模組：

1. **身分選擇 `choose_board (u_choose)`**
   * 將開關訊號 `player` 輸出為 `is_board1`（`0` 代表 1 號左板，`1` 代表 2 號右板），藉此決定該板要讀取 `button[1]` 還是 `button[0]` 作為 `active_hit_btn`，並切換 `pong_core_1wire` 內部的發球、傳球與得分方向。

2. **除彈跳與單脈衝產生器 `button_bound (u_btn_rst, u_btn_left, u_btn_right)`**
   * 內建雙級正反器（`btn_s0`、`btn_s1`）進行跨時脈域同步，降低亞穩態風險。
   * 當按鍵穩定維持高電位達門檻值 `BOUND = 1,000,000`（約 $10\text{ ms} @ 100\text{ MHz}$）後拉高 `sig`，再利用 `sig && ~sig_dly` 輸出**單一時脈週期**的正緣脈衝，避免長按重複觸發。

3. **球速除頻器 `div (u_div)`**
   * 維護 25-bit 計數器 `speed_cnt`，每當數至 `SPEED_MAX = 25,000,000`（$0.25\text{ s} @ 100\text{ MHz}$）時產生一次單週期節拍 `move_tick`，控制球體在 LED 上移動的速度以及遊戲結束時比分閃爍的頻率。

4. **單線雙向三態緩衝器（Tri-state Buffer）**
   ```verilog
   assign link_io      = link_out_en ? link_out_data : 1'bz;
   assign link_in_data = link_io;
   ```
   * **平時接收態**：`link_out_en = 0`，本板將 `link_io` 設為高阻抗 `1'bz`，不驅動線路。
   * **主動發送態**：僅在 `tx_cnt > 0` 期間拉高 `link_out_en = 1`，輸出高電位脈衝，避免兩片板子同時強推高低電位造成短路。

5. **跨板乒乓球核心 `pong_core_1wire (u_core)`**
   * 負責所有通訊協定編解碼、重置鎖定保護、有限狀態機（FSM）以及遊戲勝負判定。

---

## 4. 核心模組詳解：`pong_core_1wire`

`pong_core_1wire` 是整個系統最複雜的核心，主要解決三個工程問題：**單線多訊號傳輸**、**防誤觸與防迴圈重置**、以及**雙板非同步遊戲狀態同步**。

### 4.1 單線脈衝寬度通訊協定（Pulse Width Protocol）

由於兩板之間只有一條 `link_io`，本設計以**高電位脈衝維持的時間長度**來區分三種不同的控制指令（以下時間基準皆為 $100\text{ MHz}$，1 週期 $= 10\text{ ns}$）：

| 指令類型 | 發送脈衝寬度 (`tx_cnt`) | 接收判斷門檻 (`rx_high_cnt`) | 意義與接收端動作 |
| :--- | :--- | :--- | :--- |
| **雜訊濾除** | — | $\le 0.02\text{ s}$ (`MIN_VALID`) | 視為線路毛刺雜訊，直接忽略 |
| **傳球脈衝** | $0.10\text{ s}$ (`PULSE_BALL`) | $0.02\text{ s} < t < 0.20\text{ s}$ | 球已飛離對方板子，本板切換為 `S_PLAY` 接球 |
| **失分通知** | $0.30\text{ s}$ (`PULSE_SCORE`) | $0.20\text{ s} \le t < 0.45\text{ s}$ | 對方揮空或提早揮拍，我方得分並取得發球權 |
| **同步重置** | $0.90\text{ s}$ (`PULSE_RST`) | $t \ge 0.45\text{ s}$ (`THRESHOLD_RST`) | 對方按下 `BTNC`，本板立即同步重置 |

### 4.2 接收同步、保護窗與防無限重置機制

1. **三級同步器與邊緣偵測**：
   * 使用 `rx_sync[2:0]` 對外部輸入 `link_in` 取樣：`rx_level = rx_sync[1]` 代表穩定電位，`rx_fall = !rx_sync[1] && rx_sync[2]` 則捕捉脈衝結束的**負緣瞬間**，在負緣時依據累計的 `rx_high_cnt` 解碼該脈衝是「傳球」還是「得分」。
   * **例外**：`remote_rst_trig` 在高電位期間只要 `rx_high_cnt >= THRESHOLD_RST`（$0.45\text{ s}$）就會**立即觸發重置**，不需等待負緣，以確保在任何狀態下都能最優先響應重置。

2. **發送後保護窗（`guard_cnt`）**：
   * 當本板正在發送（`tx_cnt > 0`）或剛發送／重置完成後，`guard_cnt` 會倒數 `GUARD_CYCLES = 100,000`（約 $1\text{ ms}$）。
   * 只有當 `rx_ready = (tx_cnt == 0) && (guard_cnt == 0)` 成立時才允許接收，防止本板把自己送出的脈衝或線路殘留電位誤判為對方傳來的訊息。

3. **單向重置鎖定（`rst_lockout`）**：
   * 當 A 板按下 `BTNC` 送出 $0.90\text{ s}$ 重置脈衝時，B 板在 $0.45\text{ s}$ 時便會偵測到並執行重置。
   * 此時 B 板會將 `rst_lockout` 拉高且**不回傳**重置脈衝（避免兩板互相重置陷入無限迴圈），並持續鎖定直到 `link_io` 真正回到低電位（`!rx_level`）後才解鎖，防止剩下那 $0.45\text{ s}$ 的高電位把 B 板重複觸發重置。

### 4.3 有限狀態機（FSM）運作流程

模組內部由 4 個狀態構成：

#### (1) `S_WAIT`（待機、開局初始化與接收等待）
* 此狀態下本板 `led` 全暗，並持續監聽 `link_io`。
* **開局初始化（`!init_done`）**：當線路穩定為低電位連續 16 個時脈週期（`init_cnt == 4'd15`）後，設定 `init_done <= 1'b1`。僅有 **1 號左板（`!is_board1`）** 會自動進入 `S_SERVE` 並點亮 `LED7`（`8'b1000_0000`）等待開球；2 號右板則繼續停留在 `S_WAIT` 等待球飛過來。
* **接收解碼（`init_done`）**：在 `rx_fall` 負緣瞬間解碼：
  * 若為 **0.10 秒短脈衝**：進入 `S_PLAY`。左板從 `LED0` 接球往左移（`ball_dir <= 0`）；右板從 `LED7` 接球往右移（`ball_dir <= 1`）。
  * 若為 **0.30 秒長脈衝**：我方分數加 1。若分數未達 5 分（`WIN_SCORE`），則點亮我方發球端 LED 並進入 `S_SERVE` 準備下一球。

#### (2) `S_SERVE`（得分者發球待機）
* 球體停留在發球端，等待本板玩家按下 `hit_btn`；一旦按下即切換至 `S_PLAY` 開始移動。

#### (3) `S_PLAY`（球體移動、擊球判定與跨板傳送）
* **合法擊球區間（`is_valid_hit`）**：
  * 左板：球正往左飛（`ball_dir == 0`）且抵達最左端 `LED7`（`8'b1000_0000`）。
  * 右板：球正往右飛（`ball_dir == 1`）且抵達最右端 `LED0`（`8'b0000_0001`）。
* **提早揮拍失分**：若 `hit_btn && !is_valid_hit`，代表球還在半路玩家就提前揮拍，直接判對方加 1 分、啟動 `tx_cnt <= PULSE_SCORE` 送出 $0.30\text{ s}$ 失分脈衝給對方，並退回 `S_WAIT`。
* **合法擊球鎖存（`hit_latch`）**：玩家只要在球停留在端點的 $0.25\text{ s}$ 視窗內按下按鍵，就會將 `hit_latch` 鎖存為 `1`；等到下一次 `move_tick` 到來時，檢查 `hit_latch || hit_btn` 為真即可成功反彈球體並反轉 `ball_dir`。
* **跨板傳球**：當球體朝對方板子移動並抵達交界處（左板的 `LED0` 或右板的 `LED7`）時，於 `move_tick` 觸發 `tx_cnt <= PULSE_BALL`（$0.10\text{ s}$）、熄滅本板 LED，並切換回 `S_WAIT` 將球權交給對方。

#### (4) `S_GAMEOVER`（遊戲結束與比分顯示）
* 當任一方分數達到 `WIN_SCORE = 5` 分，且**最後一顆失分長脈衝已發送完畢（`tx_cnt == 27'd0`）**後，才會進入 `S_GAMEOVER`。
* 進入後將 LED 以二進位形式編碼顯示雙方分數：
  $$\text{led}[7:0] = \{1\text{'b0},\ \text{left\_point}[2:0],\ 1\text{'b0},\ \text{right\_point}[2:0]\}$$
* 並隨著每次 `move_tick` 交替明滅閃爍，直到任一板按下 `BTNC` 同步重置。
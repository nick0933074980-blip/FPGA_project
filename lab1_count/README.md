# FPGA 專題實習 - Lab 1 雙計數器與有限狀態機 (FSM) 模擬驗證

* **姓名**：彭宏九
* **學號**：C113112132
* **頂層模組名稱**：`homework2`
* **測試平台名稱**：`homework2_tb`

---

## 1. 專案簡介

本專案透過 Verilog HDL 實作一套由**有限狀態機（FSM）**協調控制的**雙計數器交替計數系統**，並使用 Testbench 進行功能模擬驗證（Behavioral Simulation）。

* **狀態 `s1`**：啟動上數計數器 `counter1 (U1)`，從十進位 $0$ 上數至 $9$（八進位顯示為 `00` $\rightarrow$ `11`），完成後切換至狀態 `s2`。
* **狀態 `s2`**：啟動下數計數器 `counter2 (U2)`，從十進位 $253$ 下數至 $17$（八進位顯示為 `375` $\rightarrow$ `021`），完成後切換回狀態 `s1`，形成無限交替循環。

---

## 2. 系統總覽與頂層接腳定義

| 訊號名稱 | 方向 | 位寬 | 說明 |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1-bit | 系統主時脈輸入（模擬週期為 $10\text{ ns}$，對應 $100\text{ MHz}$） |
| `rst` | Input | 1-bit | 非同步高態有效重置訊號（Active-High Reset） |
| `cnt1` | Output | 4-bit | 上數計數器輸出（十進位範圍 $0 \sim 9$） |
| `cnt2` | Output | 8-bit | 下數計數器輸出（十進位範圍 $253 \sim 17$） |

---

## 3. 系統架構與訊號流向

![Lab 1 RTL 架構圖](./architecture.png)

頂層模組 `homework2` 內部由三個子模組透過內部連線（`wire`）互連構成：

1. **`FSM (U3)`**：接收系統 `clk`、`rst` 以及兩個計數器的完成旗標 `cnt1_done`、`cnt2_done`，依狀態輸出致能訊號 `star1`（連接至 `U1.star`）與 `star2`（連接至 `U2.star`），確保同一時間只有一個計數器在運作。
2. **`counter1 (U1)`**：受 `star1_w` 控制進行 $0 \rightarrow 9$ 的上數計數；達最大值 `4'd9` 時將 `cnt1` 歸零並輸出一個週期的完成訊號 `cnt1_done_w`。
3. **`counter2 (U2)`**：受 `star2_w` 控制進行 $253 \rightarrow 17$ 的下數計數；達最小值 `8'd17` 時將 `cnt2` 重置回 `8'd253` 並輸出一個週期的完成訊號 `cnt2_done_w`。

---

## 4. 各模組運作原理詳解

### 4.1 有限狀態機：`FSM (U3)`

* **功能**：負責在 `counter1` 與 `counter2` 之間進行交替切換控制。
* **運作邏輯**：
  * 採用兩段式狀態機（時序邏輯更新 `state`、組合邏輯決定 `n_state` 與輸出）。
  * **重置狀態**：`rst = 1` 時強制回到 `s1`（`1'd0`）。
  * **狀態轉移條件**：
    * 處於 `s1` 時，`star1 = 1`、`star2 = 0`；一旦偵測到 `cnt1_done = 1`，次態 `n_state` 切換至 `s2`。
    * 處於 `s2` 時，`star1 = 0`、`star2 = 1`；一旦偵測到 `cnt2_done = 1`，次態 `n_state` 切換回 `s1`。
  * **即時切換設計**：程式碼最後依據 `n_state` 直接更新 `star1` 與 `star2`，使計數器完成瞬間即可無延遲地啟動另一組計數器。

### 4.2 上數計數器：`counter1 (U1)`

* **功能**：執行 4-bit 十進位上數（範圍 $0 \sim 9$）。
* **運作邏輯**：
  * 重置（`rst = 1`）或未致能（`star = 0`）時，維持 `cnt1 = 4'd0`、`done = 1'd0`。
  * 當 `star = 1` 且 `cnt1 == 4'd9` 時，下一個時脈正緣將 `cnt1` 歸零並拉高 `done <= 1'd1`。
  * 其餘情況執行 `cnt1 <= cnt1 + 4'd1` 並保持 `done <= 1'd0`。

### 4.3 下數計數器：`counter2 (U2)`

* **功能**：執行 8-bit 下數（範圍 $253 \sim 17$）。
* **運作邏輯**：
  * 重置（`rst = 1`）或未致能（`star = 0`）時，維持 `cnt2 = 8'd253`、`done = 1'd0`。
  * 當 `star = 1` 且 `cnt2 == 8'd17` 時，下一個時脈正緣將 `cnt2` 重置回 `8'd253` 並拉高 `done <= 1'd1`。
  * 其餘情況執行 `cnt2 <= cnt2 - 8'd1` 並保持 `done <= 1'd0`。

---

## 5. 模擬測試平台 (Testbench) 與波形驗證

### 5.1 Testbench 設定 (`homework2_tb`)

* 時脈產生：`always #5 clk = ~clk;`，產生週期 $T = 10\text{ ns}$ 的方波。
* 重置與結束：`t = 0 ns` 時設定 `rst = 1`，經過 `3 ns` 後將 `rst` 拉低為 `0` 開始運作，總模擬時間為 `10000 ns`。

### 5.2 波形驗證結果分析

*(註：模擬軟體波形視窗以**八進位 (Octal)** 顯示 `cnt1` 與 `cnt2` 數值)*

#### (1) 起始階段與 `cnt1` $\rightarrow$ `cnt2` 切換點 (`0 ns ~ 160 ns`)

![起始與切換波形圖](./wave_start.png)

* `0 ns ~ 3 ns`：`rst = 1`，`cnt1` 維持 `00`（0）、`cnt2` 維持 `375`（253）。
* `5 ns ~ 95 ns`：`rst = 0` 後，每個 `clk` 正緣 `cnt1` 依序從 `00` $\rightarrow$ `01` $\rightarrow$ `02` $\rightarrow \dots \rightarrow$ `07` $\rightarrow$ `10`（8） $\rightarrow$ `11`（9）遞增，期間 `cnt2` 保持在 `375`。
* `105 ns` 後：`cnt1` 達上限並歸零回到 `00`，同時狀態機切換啟動 `counter2`，`cnt2` 開始依序下數：`374`（252） $\rightarrow$ `373`（251） $\rightarrow$ `372`（250） $\rightarrow$ `371`（249） $\rightarrow$ `370`（248） $\rightarrow$ `367`（247）。

#### (2) `cnt2` 結束與回到 `cnt1` 循環點 (`2,360 ns ~ 2,510 ns`)

![結束與循環波形圖](./wave_end.png)

* `2,360 ns ~ 2,460 ns`：`cnt2` 持續下數至終點 `025`（21） $\rightarrow$ `024`（20） $\rightarrow$ `023`（19） $\rightarrow$ `022`（18） $\rightarrow$ `021`（17），期間 `cnt1` 保持在 `00`。
* `2,465 ns` 後：`cnt2` 抵達下限 `021`（17）後重置回 `375`（253），狀態機再次切換回 `s1`，`cnt1` 重新從 `00` $\rightarrow$ `01` $\rightarrow$ `02` $\rightarrow$ `03` $\rightarrow$ `04` 開始新一輪上數循環，驗證設計邏輯完全正確。
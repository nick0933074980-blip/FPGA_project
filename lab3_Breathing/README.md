\# FPGA 專題實習 - HW-3 呼吸燈 (Breathing LED)

* \*\*姓名\*\*：彭宏九
* \*\*學號\*\*：C113112132

\---

\## 1. 系統總覽與頂層架構

| 訊號名稱 | 方向 | 位寬 | 說明 |

\| :--- | :--- | :--- | :--- |

| `clk` | Input | 1-bit | 系統主時脈輸入 |

| `rst` | Input | 1-bit | 非同步高態有效重置訊號（Active-High Reset） |

| `frequency` | Input | 8-bit | 設定 PWM 週期上限（決定呼吸燈最大亮度階數與週期） |

| `led` | Output | 1-bit | 呼吸燈 PWM 輸出訊號 |

\---

\## 2. 系統架構圖

\> \*\*提示\*\*：若要在 GitHub 顯示架構圖，請將簡報第 3 頁的電路圖另存為 `architecture.png` 並放在同一個資料夾中。

![HW-3 系統架構圖](./architecture.png)

* \*\*訊號連接關係\*\*：
* 頂層輸入 `clk` 與 `rst` 連接至時脈除頻器 `div (u2)`，產生降頻時脈訊號 `click` 輸出給呼吸燈模組 `breathing\_led (u1)`。
* 頂層輸入 `rst` 與 `frequency[7:0]` 直接連接至 `breathing\_led (u1)`，最終由 `u1` 輸出 `led` 訊號。

\---

\## 3. Module 拆解

\### 3.1 時脈除頻器：`div (u2)`

* \*\*功能\*\*：對系統主時脈進行分頻，提供呼吸燈模組較低頻的操作時脈。
* \*\*運作邏輯\*\*：內部維護一個 27-bit 上數計數器 `cnt`，直接輸出最低位元 `cnt[0]` 作為 `click`（即系統時脈的 2 除頻）。

\### 3.2 呼吸燈 PWM 控制：`breathing\_led (u1)`

* \*\*功能\*\*：透過雙層計數器動態調整 PWM 工作週期（Duty Cycle），實現 LED 漸亮與漸暗的呼吸效果。
* \*\*運作邏輯\*\*：
* `speed\_cnt` 每累計 100,000 個 `click` 週期產生一次 `duty\_en` 致能訊號，驅動 `duty` 依據方向旗標 `dir` 在 `0` 與 `frequency` 之間來回增減（形成三角波調變）。
* 同時 `pwm\_cnt` 從 `0` 循環計數至 `frequency`，當 `pwm\_cnt < duty` 時輸出高電位 `led = 1`。

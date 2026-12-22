# FPGA 專題實習 - HW-4 VGA 移動與碰撞變色方塊

* **姓名**：彭宏九
* **學號**：C113112132
* **頂層模組名稱**：`homework3`

---

## 1. 專案簡介

本專案利用 FPGA 實作標準 **VGA ($640 \times 480 @ 60\text{Hz}$)** 影像輸出控制系統。在螢幕畫面中繪製一個大小為 $99 \times 99$ 像素的彩色方塊，使用者可透過外部開關訊號 `move[1:0]` 獨立控制方塊在水平（X 軸）與垂直（Y 軸）方向上的移動。當方塊觸及螢幕四個邊界時會自動反彈，並同步觸發顏色狀態機，使方塊在**紅、綠、藍、白、粉紅**五種顏色之間循環切換。

---

## 2. 系統總覽與頂層接腳定義

| 訊號名稱 | 方向 | 位寬 | 說明 |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1-bit | 系統主時脈輸入（$100\text{ MHz}$） |
| `rst` | Input | 1-bit | 非同步高態有效重置訊號（Active-High Reset） |
| `move` | Input | 2-bit | 方塊移動致能控制（`move[0]` 控制水平 X 軸移動、`move[1]` 控制垂直 Y 軸移動） |
| `hsync` | Output | 1-bit | VGA 水平同步訊號（Negative Polarity） |
| `vsync` | Output | 1-bit | VGA 垂直同步訊號（Negative Polarity） |
| `vga_r` | Output | 4-bit | VGA 紅色色階訊號輸出（16 階，4-bit DAC） |
| `vga_g` | Output | 4-bit | VGA 綠色色階訊號輸出（16 階，4-bit DAC） |
| `vga_b` | Output | 4-bit | VGA 藍色色階訊號輸出（16 階，4-bit DAC） |

---

## 3. 系統架構與訊號流向

> **提示**：若要在 GitHub 網頁顯示架構圖，請將簡報第 3 頁的 RTL 架構圖另存為 `architecture.png` 並放在同一個資料夾中。

![HW-4 系統架構圖](./architecture.png)

系統由頂層模組 `homework3` 串接三個子模組構成：
1. **`division_clock (u1)`**：接收 $100\text{ MHz}$ 系統主時脈 `clk`，進行 4 除頻產生 $25\text{ MHz}$ 的像素時脈 `vga_clk` 供給 `u2` 與 `u3` 使用。
2. **`VGA (u2)`**：負責產生標準 VGA 掃描時序、計算方塊移動座標與邊界碰撞反彈，並將碰撞狀態旗標 `bound_x`、`bound_y` 傳送給 `u3`；同時接收 `u3` 回傳的 `color_r`、`color_g`、`color_b` 進行像素上色。
3. **`color_change (u3)`**：偵測 `bound_x` 與 `bound_y` 的電位變化（邊緣觸發概念），每當發生邊界碰撞時便切換下一個顏色狀態並輸出對應的 12-bit RGB 數值。

---

## 4. 各模組運作原理與程式碼詳解

### 4.1 時脈除頻器：`division_clock (u1)`
* **設計目的**：VGA $640 \times 480 @ 60\text{Hz}$ 標準所需的像素時脈（Pixel Clock）為 $25.175\text{ MHz}$，實作上將開發板提供的 $100\text{ MHz}$ 時脈除以 4（得到 $25\text{ MHz}$）即可穩定驅動螢幕。
* **運作邏輯**：
  * 內部維護一個 28-bit 上數計數器 `cnt`，每個 `clk` 正緣加 1。
  * 直接取 `cnt[1]` 作為 `vga_clk` 輸出（`cnt[0]` 為 2 除頻 $50\text{ MHz}$，`cnt[1]` 為 4 除頻 $25\text{ MHz}$）。

```verilog
assign vga_clk = cnt[1]; // 100MHz / 4 = 25MHz
```

---

### 4.2 VGA 顯示與碰撞控制器：`VGA (u2)`

#### (1) VGA 掃描時序參數與有效顯示區判斷
* **水平時序（總週期 `H_SYNC_PERIOD` = 800 pixels）**：
  * 同步脈衝 `H_SYNC` = 96
  * 顯示後肩 `H_SYNC_BACK_Porch` = 48
  * 有效顯示區 `H_SYNC_addr_xESSABLE_VIDEO` = 640
  * 顯示前肩 `H_SYNC_FRONT_PORCH` = 16
* **垂直時序（總週期 `V_SYNC_PERIOD` = 525 lines）**：
  * 同步脈衝 `V_SYNC` = 2
  * 顯示後肩 `V_SYNC_BACK_Porch` = 33
  * 有效顯示區 `V_SYNC_addr_xESSABLE_VIDEO` = 480
  * 顯示前肩 `V_SYNC_FRONT_PORCH` = 10
* 透過 `h_counter` 與 `v_counter` 循環計數，當掃描位置落在有效顯示區內時，內部旗標 `valid_flag` 為 `1`，並將掃描計數值換算為螢幕實際座標 `(x, y)`（範圍為 $x \in [0, 639]$、$y \in [0, 479]$）。

#### (2) 方塊移動與邊界反彈機制
* **中心點與偏移量定義**：
  * 方塊初始中心位於螢幕正中央 `(320, 240)`，透過有號暫存器 `addr_x` 與 `addr_y` 記錄相對於螢幕中心的偏移量，因此即時中心座標為：
    $$cx = 320 + \text{addr\_x}, \quad cy = 240 + \text{addr\_y}$$
* **畫面更新頻率控制（60 FPS）**：
  * 僅在每張畫面的起始點（`v_counter == 0 && h_counter == 0`）更新一次座標，確保方塊每秒穩定移動 60 個像素。
* **邊界門檻計算**：
  * 由於方塊半徑為 49 像素（總寬度 $-49 \sim +49$ 共 $99\text{ pixels}$），為避免方塊超出畫面：
    * **水平移動邊界**：$320 \pm 269$，對應左右邊緣分別為 $51 - 49 = 2$ 與 $589 + 49 = 638$，保留 1~2 像素緩衝。當 `addr_x >= 269` 或 `addr_x <= -269` 時，反轉方向旗標 `bound_x`。
    * **垂直移動邊界**：$240 \pm 189$，對應上下邊緣分別為 $51 - 49 = 2$ 與 $429 + 49 = 478$。當 `addr_y >= 189` 或 `addr_y <= -189` 時，反轉方向旗標 `bound_y`。

#### (3) 方塊圖形繪製邏輯
* 計算當前掃描點 `(signed_x, signed_y)` 與方塊中心 `(cx, cy)` 的距離差 `dx`、`dy`。
* 在 `valid_flag == 1` 的前提下，若同時滿足 `dx` 與 `dy` 皆介於 `-49` 到 `+49` 之間（即 $99 \times 99$ 矩形範圍內），便輸出當前的顏色訊號 `color_r`、`color_g`、`color_b`；其餘區域則輸出黑色（`4'h0`）。

```verilog
if(valid_flag) begin
    if((dx >= -49) && (dx <= 49) && (dy >= -49) && (dy <= 49)) begin
        vga_r <= color_r;
        vga_g <= color_g;
        vga_b <= color_b;
    end
    else begin
        vga_r <= 4'h0; vga_g <= 4'h0; vga_b <= 4'h0; // 背景黑色
    end
end
```

---

### 4.3 碰撞變色狀態機：`color_change (u3)`

* **邊緣變化偵測（Edge Detection）**：
  * 利用暫存器 `bound_x_dly` 與 `bound_y_dly` 延遲一個時脈週期記錄前一次的邊界方向狀態。
  * 當 `(bound_x != bound_x_dly) || (bound_y != bound_y_dly)` 成立時，代表方塊在該瞬間剛撞擊邊界並反轉方向，此時觸發狀態變數 `state` 遞增（若達到最大值 `4` 則歸零）。

* **顏色狀態對照表（FSM Output）**：

| 狀態名稱 (`state`) | 狀態編碼 | 顏色 | `color_r` | `color_g` | `color_b` |
| :--- | :---: | :--- | :---: | :---: | :---: |
| `red` | `3'd0` | 紅色 (Red) | `4'hF` | `4'h0` | `4'h0` |
| `green` | `3'd1` | 綠色 (Green) | `4'h0` | `4'hF` | `4'h0` |
| `blue` | `3'd2` | 藍色 (Blue) | `4'h0` | `4'h0` | `4'hF` |
| `white` | `3'd3` | 白色 (White) | `4'hF` | `4'hF` | `4'hF` |
| `pink` | `3'd4` | 粉紅色 (Pink) | `4'hF` | `4'h0` | `4'hF` |
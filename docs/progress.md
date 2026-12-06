# ROOM 404 開發進度

## 2026-12-06｜碰撞、牆面與小地圖

- 玩家步長採正負對稱的定點取整。保留先 X 後 Y 的碰撞判斷，正撞不側移，
  斜撞只保留可行的切向位移。碰撞測試逐拍檢查玩家四角，並驗證長按、滑牆與邊界。
- 牆面用 DDA 命中側決定亮度，以命中距離和光線切向分量求接縫。地圖標記色
  與接縫位元隨欄資料雙緩衝。未使用貼圖。
- SW1 控制 VGA 左上角 64×64 小地圖，每個地圖格佔 8×8 像素。玩家位置和
  面向每幀於消隱鎖存，疊圖只接至 VGA 輸出。
- 模擬比對 240 條光線的高度、亮度側、材質與接縫，並驗證疊圖開關、
  玩家位置、面向及 VGA 時序。實體 Basys 3 上的 v0.2 畫面和操作待驗證。


## 2026-12-06｜Playable 3D Room v0.1

- `rtl/raycasting/` 保留原五狀態 FSM，改用 8 位小數的定點數座標和方向。
  DDA 用交叉乘積比較下一條邊界，命中後用逐位整數除法取得相機深度。
  零分量不步進，雙零、越界及達步數上限時回傳無命中。精確零距離命中夾到
  一個最低有效位元，以保留零作為無命中值。
- `ray_controller.sv` 每幀取樣同一組位置與朝向，逐條投影 80 欄。每欄
  對應 8 像素，水平視角約 67 度。雙欄緩衝在垂直消隱時交換。
- `rtl/world/player_controller.sv` 使用 32 方向查表、5 ms 防抖與 16 Hz
  按鍵更新。用 1/8 格半徑的玩家範圍查地圖，分別解析 X、Y 移動以支援貼牆滑動。
- `rtl/top/` 和 `constraints/basys3.xdc` 整合 Basys 3 時脈、SW0、四個按鈕和 VGA。
  VGA 像素時脈為 25.1875 MHz，總掃描 800×525，有效區 640×480。
  腳位來源為 [Digilent Basys 3 Master XDC](https://github.com/Digilent/digilent-xdc/blob/master/Basys-3-Master.xdc)。

Vivado Simulator 2022.1 已通過 `tb_ray_engine`、`tb_ray_engine_step_limit`、
`tb_map_rom`、`tb_player_controller` 與 `tb_playable_room`。整合測試以獨立
參考模型比對 3 組各 80 欄的投影，並驗證像素順序、同步脈衝、垂直消隱換頁
以及玩家移動、轉向後的畫面更新。

`tb_board_smoke` 使用 Vivado 的 UNISIM 模型，驗證 MMCM 鎖定、SW0 重設和
3.811414 µs 的 Hsync 脈寬。

Vivado 2022.1 已對 `xc7a35tcpg236-1` 完成合成、佈局繞線和 bitstream 產生。
將玩家碰撞判斷分拍後，繞線後 WNS 為 +0.948 ns、WHS 為 +0.115 ns，
setup 與 hold 均無失敗端點。使用 666 LUT、594 registers、4 DSP、0 BRAM tiles。
DRC 無錯誤，有 10 條 DSP 管線建議。可從 `build/room404_top.bit` 取得產物，
上板操作與重建步驟見 [README](../README.md)。實體 Basys 3、VGA 螢幕和按鍵操作待上板驗證。

## 2026-12-05｜基本 DDA 追蹤終止

`ray_engine.sv` 在跨格前檢查 8×8 地圖邊界，並以 `MAX_STEPS` 限制每條光線的有效跨格數，預設 14 步。無命中終止時，`done` 與 `wallDist = 0` 同拍有效，座標保留在最後的有效格。最後一步若命中牆，優先回傳命中距離。

Vivado Simulator 2022.1 已執行 `tb_ray_engine`、`tb_ray_engine_step_limit` 和 `tb_map_rom`。X 上界與 Y 下界、四步上限及上限當步命中均通過。原有兩軸命中、連續 Start、Reset 和地圖讀值回歸均符合預期。DDA 仍使用固定測試參數，定點數計算、合成與上板驗證待進行。

## 2026-12-03｜Milestone 1 牆壁距離輸出

[ray_engine.sv](../rtl/raycasting/ray_engine.sv) 已在 `STEP` 記錄 `last_side`，並在 `CHECK` 命中時鎖存對應軸的 `sideDist - deltaDist`。本次保留這段 RTL 和原有 FSM，更新 [ray_engine_tb.sv](../tb/ray_engine_tb.sv) 補足回歸測試。

Vivado Simulator 2022.1 的結果如下。

- `tb_ray_engine` 通過。從 `(1,3)` 命中 `(2,2)`，Y 側距離為 2。從 `(6,3)` 命中 `(7,3)`，X 側距離為 1。
- 兩次 Start 之間無 Reset，兩筆結果正確，`done` 各維持一拍。
- 測試暫時將 `wall` 維持在 0，確認 `CHECK` 回到 `STEP`，`done` 為 0，`wallDist` 保留上一筆命中值。
- 啟動時的 Reset 及追蹤中的非同步 Reset 都通過。追蹤中的 Reset 清除座標、`last_side`、`wallDist` 和 `done`，FSM 回到 `WAIT`。
- `tb_map_rom` 讀值依序為 `1、0、1`，符合地圖。

`INIT` 仍使用固定的 `sideDistX/Y = 1/2`、`deltaDistX/Y = 2/4` 和 `step_x/y = 1/0`（向右、向上）。無牆測試以 Reset 結束。越界保護、最大步數限制及定點數 DDA 參數計算待後續階段處理。合成與上板驗證尚未執行。

## 2026-12-06｜課堂範例對照

參照課堂資料 Lab 5 Advanced 的 `Lab5_adv/vga_controller.sv`，
以名稱區分可視區、前肩、同步脈衝及後肩。參照
`Lab5_adv/SampleCode_VGA/demo1/pixel_gen.sv` 的組合像素選色結構，
將 ROOM404 的 RGB 選色與輸出暫存分開。RGB 與同步仍在同一個像素使能更新。

Vivado Simulator 2022.1 的 tb_playable_room 通過，驗證 VGA 掃描、雙緩衝與小地圖疊圖。

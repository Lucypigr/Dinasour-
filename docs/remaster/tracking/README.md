# 混養水槽的動物觀察

2026-12-26 台灣時間。基準 9b17304。在大型水槽引進鯨鯊和礁蝠魟，選取礁蝠魟並切到近距離觀察。進入時會優先從相鄰大型動物的另一側取景。若游動途中再擋住鏡頭，會沿水平環繞方向調整，每秒最多 1.33 弧度。拖曳或使用旋轉按鈕後優先保留玩家角度，重新取景時恢復自動判斷。雙指縮放保持原本功能。

## 重現與判讀

[三秒連續追蹤影片](follow.mp4)上為 9b17304，下為此版，各使用遊戲主迴圈錄製 90 幀。核對第 0、15、30、45、60、75 幀兩隻動物的位置皆相同。另抽看起始、中段、轉向到結束的影格。鏡頭角度在前段微調後穩定，未消除尾端的局部重疊。

[同一時刻的 16 個環繞角度](sweep.jpg)由左至右，每格增加 22.5 度。[取景迭代](angles.jpg)上為 9b17304，中為只根據前方遮擋修正，下為增加初始角度選擇。下圖可辨認追蹤的礁蝠魟，仍有尾端局部重疊。這是觀察鏡頭修正，保留遊戲模擬、路徑、動物數量、儲存資料及其他動物的顯示。

ParkCamera.gd 將鄰近動物沿身體軸取五個點，估算視線受阻範圍，並排除主體後方的點。只在行進中遇到遮擋時才額外比較環繞角度。判斷使用物種尺寸與姿勢近似，無法保證全角度的鰭尖、尾端或重疊個體完全分開。自由環繞仍可能帶入設備或其他動物。

Godot 4.7.2 Compatibility，Linux llvmpipe，844 × 390，種子 470。兩版均用 tools/remaster_tank_bench.gd，使用沙盒、建造與交易所函式。兩邊各含 4 隻動物與 1 位遊客。按下列命令分別重現角度、追蹤與測量。每次用新的 XDG_DATA_HOME 避免讀寫既有存檔。

```sh
mkdir -p /tmp/shots
XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --fixed-fps 30 -s tools/remaster_tank_bench.gd -- /tmp/shots/angle follow angles
XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --fixed-fps 30 -s tools/remaster_tank_bench.gd -- /tmp/shots/ray follow film
XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --fixed-fps 30 -s tools/remaster_tank_bench.gd -- /tmp/tank.png follow
```

## 效能尚未達標

前十幀暖機後量 60 幀，FPS 依實際經過時間計算。量測段不寫入截圖。首幀含建造與購買，不含 Godot 程序啟動。static bytes 是 Godot 靜態記憶體，不含裝置 GPU。三次使用同一個初始園區與追蹤目標，實際角度隨鏡頭策略不同，不能將差值單獨歸因於鏡頭演算法。

| 版本 | FPS | P95 ms | 模擬 P95 ms | static bytes | 首幀 ms | draw calls 中位數 |
|---|---:|---:|---:|---:|---:|---:|
| 9b17304 | 2.77 | 614.63 | 5.92 | 151247777 | 11277 | 317 |
| 只修正前景 | 2.48 | 606.43 | 7.67 | 151230960 | 11379 | 236 |
| 同時調整初始角度 | 2.26 | 716.64 | 5.41 | 151238352 | 10119 | 256 |

本輪追蹤可見性有所改善，軟體繪圖幀時間更長。需隔離玻璃、投影、動畫與背景幾何成本，在瀏覽器和實機重測。iPhone 尚未驗證。

## 驗證

Godot 4.7.2 匯入、主場景 headless 120 幀和單執行緒 Web release 匯出成功，index.pck 為 22,908,040 bytes。瀏覽器前一輪確認過交易所，混養鏡頭這一版尚未在瀏覽器或 iPhone 直接操作。

7 套相依測試 934 項通過。每套獨立 XDG_DATA_HOME，使用 godot --headless -s tests/套名.gd，記錄結束碼、PASS 行數和錯誤數。swimmer_camera 已加入中途遮擋必須漸進轉動的檢查，取最新一次重跑結果，不重複計入先前的 17 項。

```text
swimmer_camera rc=0 pass=18 errors=0
water_catalog rc=0 pass=54 errors=0
phase18 rc=0 pass=432 errors=0
phase39 rc=0 pass=247 errors=0
shore rc=0 pass=45 errors=0
savanna rc=0 pass=18 errors=0
remaster rc=0 pass=120 errors=0
```

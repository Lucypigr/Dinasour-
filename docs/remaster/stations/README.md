# 園區服務街｜2026-12-26

對照基準為 remaster-v2 的 cefbd65，並非線上 V1.5。保留原本的建造價格、單格佔地、旋轉、服務容量及道路邏輯。木格柵、折板屋面、遮陽棚、植栽與結構框架依用途生成，每種建築共用一份網格。招牌朝向入口，營運標籤隨鏡頭轉動。屋面板、透光窗與玻璃用色塊及幾何表現，尚無室內透視或動態反射。

[舊版 16 款](before.jpg) · [新版 16 款](after.jpg)

| 第一欄 | 第二欄 | 第三欄 | 第四欄 |
| --- | --- | --- | --- |
| 售票 | 小食 | 飲料 | 廁所 |
| 餐廳 | 紀念品 | 休憩亭 | 解說站 |
| 備料室 | 員工室 | 維修站 | 清潔站 |
| 研究室 | 孵化中心 | 獸醫中心 | 遊客中心 |

## 營運對照

[街道實錄](visits.mp4) 上舊下新，從第 251 步起連續取 100 幀。每步 0.1 秒、園區三倍速、每秒播放 10 幀。此為固定步長的遊戲渲染，無法反推即時 FPS。檢視過程發現日照較強時門前地板過白，改為沿用園區鋪磚材質。近景仍可看到遊客擋住部分櫃台，斜視角下解說站會被觀景棚擋住。

[建造後](street.jpg) · [營業中](trading.jpg) · [重載後](loaded.jpg) 為上舊下新。[直向小食店](narrow.jpg) 為左舊右新。畫面隱藏 HUD 以觀察街道，保留動態人數。使用 Park.tscn 建立起始園區，由測試程式透過既有建造函式在道路旁依序付費建七間設施。起始現金 5,000，以三倍速推進 350 次 0.1 秒。兩版均有 52 次服務、182 元商店收入、結餘 4,928。重新實例化園區讀檔後，比對現金、設施類別與通往原道路的入口。未以觸控逐店購買，未覆蓋所有員工服務與特殊建築。

| 同鏡頭取樣 | draw calls 舊 → 新 | 圖元舊 → 新 |
| --- | ---: | ---: |
| 16 張獨立建築加總 | 274 → 230 | 41,576 → 71,788 |
| 1024 × 542 建造後 | 213 → 203 | 202,732 → 215,890 |
| 844 × 390 營業中 | 340 → 330 | 269,520 → 282,678 |
| 390 × 844 近景 | 110 → 104 | 116,120 → 124,430 |
| 1024 × 542 重載後 | 384 → 374 | 276,982 → 290,140 |

Godot 4.7.2 Compatibility，Linux Xvfb、Mesa llvmpipe。每張取一幀，包含地面、陰影及可見場景，僅比較同列。新增細節提高圖元量。仍須量測密集建築遠景、低角度與背光、招牌縮小後的辨識度、滿載排隊及 iPhone GPU 成本。

## 重現

在已匯入資源的專案根目錄執行。對照舊版時將兩份視覺腳本複製至基準工作副本。

```sh
godot --audio-driver Dummy --disable-vsync -s tools/visual_stations.gd -- /tmp/shops
# 新版使用一張透明圖集，按 ParkArchitecture.LABELS 的順序排列
godot --audio-driver Dummy --disable-vsync -s tools/visual_stations.gd -- res://art --icons
XDG_DATA_HOME=$(mktemp -d) POND_VISUAL_DIR=/tmp/street POND_STREET_MOVIE=1 godot --audio-driver Dummy --disable-vsync -s tools/visual_services.gd
XDG_DATA_HOME=$(mktemp -d) godot --headless -s tools/visual_services.gd
```

## 驗證範圍

- Godot 4.7.2，phase34 257、phase15 24、remaster 158、phase24 133、phase07 36、phase08 45、phase10 132、phase12 34、phase28 155，共 974 項通過。此批使用調整容量字距前的版本。
- tools/visual_services.gd 兩版各通過 22 項，含拍攝及重載檢查。圖集由 16 個原生透明背景渲染結果縮為各 128 × 128，工具按建築代號順序寫入 512 × 512。若重新排列 LABELS 需重建圖集。動物休息區及員工休息室使用不同圖示。
- 調整容量字距後重新匯入、啟動 120 幀、單執行緒 Web 匯出（PCK 43,372,208 位元組），115 種百科取景通過。尚未執行全遊戲回歸。
- 容量字距修正後另跑 phase34、phase15、remaster 共 439 項，全部通過。Chromium SwiftShader 使用 Playwright 匯入 Phase 33 demo.pond，[直向 390 × 844](touch.jpg) 點暫停 → 服務 → 餐飲 → 步道旁空格 → 確認 45。縮圖下方的「1人」保持同一行，現金 3,072 → 3,027，出現小食店。[橫向 844 × 390](rotate.jpg) 點取消退出連續放置，已付費的小食店仍在，未再扣款。腳本 python3 tools/remaster_web.py 8239 /tmp/proof --stations 在本機 HTTP 伺服器上執行，結束碼 0，已檢視畫面。手機尺寸與觸控模擬，不代表 Safari 實機結果。

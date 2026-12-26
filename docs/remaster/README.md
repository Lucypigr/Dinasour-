# 池畔手記 V2.0 開發中畫面與驗收

[本次交付範圍｜1.6.1 行動介面與園區景觀](park/README.md)

[六座生涯園區及挑戰入口](journeys/README.md)

[斑鬣狗](hyena/README.md) · [灰狼、赤狐與澳洲野犬](canids/README.md)

[園區服務建築、縮圖與街道營運實錄](stations/README.md)

[最高容量 CPU 取樣與抽查結果](load/README.md)

2026-12-26（台灣）。來源為 Phase 33 候選 1d89872，其父系包括 main 2c41e0a。這是開發證據，保留 V1.6 版本標籤，未發布 V2.0。

[混養水槽追蹤](tracking/README.md) · [鯊魚、礁蝠魟與海洋百科](pelagic/README.md) · [四種珊瑚礁魚與觀察畫面](reef/README.md) · [池岸與水族館](water/README.md) · [遊客和員工](people/README.md) · [圍欄、步道、橋梁與建造介面](edges/README.md) · [草原動物與交易所](savanna/README.md) · [樹木、季節與遠景](grove/README.md) · [直向工具列與子選單](hud/README.md) · [逐項驗收表](acceptance.md) · [物種索引](species.csv) · [動作來源與實際長度](clips.csv) · [動作新舊對照](residents.mp4)

| 實際遊戲 | Phase 33 | 開發版 |
| --- | --- | --- |
| 首頁（重新構圖） | [橫向](v16/title.png) [直向](v16/portrait.png) | [橫向](wip/title.png) [直向](wip/portrait.png) |
| 四線示範園區 | [全景](v16/park.png) | [全景](wip/park.png) |
| 水豚 | [近景](v16/resident.png) | [近景](wip/resident.png) |
| 起始棲地 | [晴天](v16/day.png) [夜晚](v16/night.png) [雨天](v16/rain.png) | [晴天](wip/day.png) [夜晚](wip/night.png) [雨天](wip/rain.png) |

Godot 4.7.2 Compatibility，Xvfb，Mesa 25.0.7 llvmpipe，LP_NUM_THREADS=2。把本分支 tools/remaster_capture.gd 複製到兩個已匯入工作樹，以隔離 XDG_DATA_HOME 呼叫 `godot --audio-driver Dummy -s tools/remaster_capture.gd -- /tmp/output`。舊、新、新、舊交錯執行，四線示範存檔、844×390、種子 3333、固定更新 1/30 秒、暖機 10 幀、量測 60 幀。前兩次提供截圖。其後增加休息與覓食動作，尚待最終重測。

| [原始紀錄](bench.txt) | FPS | P95 ms | 模擬 P95 ms | 靜態記憶體 bytes | draw calls | 載入園區至首幀 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 舊 1 | 6.31 | 273.32 | 5.93 | 152182768 | 987 | 3419 |
| 新 1 | 6.58 | 272.88 | 6.03 | 151144898 | 556 | 3925 |
| 新 2 | 6.14 | 248.05 | 6.25 | 151144898 | 556 | 3306 |
| 舊 2 | 5.59 | 295.73 | 7.14 | 152182768 | 987 | 3364 |

背景有測試負載，FPS、載入時間與模擬開銷有波動。只確認本鏡頭 draw calls 減少 431。靜態計數器不含瀏覽器整體用量，首幀從載入 Park.tscn 前開始，未計網路下載。固定步長不代表即時遊玩。天候截圖由測試設定時刻及氣候後呼叫實際氣候系統。

## 水豚第二輪

[新舊動作](capybara/compare.mp4) · [新版首頁](capybara/title.png) · [直向](capybara/portrait.png) · [近景](capybara/resident.png) · [全景](capybara/park.png) · [晴天](capybara/day.png) · [夜晚](capybara/night.png) · [降雨](capybara/rain.png)

此輪更新接續 e2dd926。上方全物種影片保留初查結果，水豚以本節為準。四段各 12 個相位、每秒 8 張，未保留原速。新網格 2,812 頂點、5,392 三角形，沿用原始骨架與動畫。五份圖集均只改水豚所在的第 3 格。起始床和玩家建造的休息區共用草墊。尚須改善休息時頭部與身體的交疊、腿根轉折、遠距離細節及 iPhone 效能。

### 觸地量測

先用 Godot 4.7.2 匯入，以圖形模式執行 `godot --audio-driver Dummy -s tools/remaster_contact.gd`。每段等分 24 次，等待渲染後烘出當前骨架網格，取身體節點座標系中的最低頂點。以公尺記錄 [修正前](capybara/contact-2.txt) 與 [修正後](capybara/contact-3.txt)。進食最低點從 −0.0295 回到 0，奔跑從 −0.0220 回到 0 並保留最高 0.0257 的騰空。行走各採樣點在 ±0.0001 內。這項測試不涵蓋坡地、水平滑步、動作混合或每一隻腳的接觸。上方園區靜態圖拍攝於調整休息與觸地前，對照影片採用調整後的動作。

### 開發驗證

[58 組舊有測試](development-tests.txt) 共 8,239 個 PASS，執行期間持續修改，僅作診斷。觸地修正後 [重跑 7 組](capybara/checks.txt) 共 800 個 PASS，各自隔離 XDG_DATA_HOME，執行 `godot --headless -s tests/名稱.gd` 並檢查 FAIL、ERROR、SCRIPT ERROR。另檢查啟動 8 幀及單執行緒 Web 匯出。PCK 18,239,492 bytes，SHA-256 `c4df23c4390a881fee3582223898c77928df6cb7e506cb2ac5802630dc60b9ab`。仍需在發布候選版完整重跑。

## 動物

執行 `godot -s tools/remaster_species.gd -- /tmp/frames`。可在目錄後列出物種 ID 做局部複驗。舊版使用同一支工具。以 `python tools/remaster_reel.py /tmp/old /tmp/new /tmp/residents.mp4` 串接原生渲染。每段取 12 個等距相位並正規化為一秒。此影片供比對骨架與模型，未保留遊戲內原速或交互判定。初查發現 24 個休息及 5 個水中覓食片段只有一張相異畫面，補動作後重取這 29 種的四段。未通過半寫實品質、原速步態或全部動態驗收。

## 交通與操作

[70 日長測](transport-70d.txt) 使用切換表現層前的示範測試，將 tools/verify_phase33.gd 的 16800 步改為 84000 步，每步 0.1 秒。現金 3068 → 9945。完成乘坐 1054 次，遊獵車 794、小火車 85、纜車 21、船 154。 [首尾存檔檢查](route-samples.txt) 顯示三線起始距離超出可視範圍，只有遊獵車具觀景條件。第 71 天已有 6 次死亡，存活 0 隻，最後事件為自然死亡。保留壽命設定。此情境不能證明長期動物照護合格。隔離資料目錄後使用 `godot --headless -s tools/remaster_routes.gd -- /path/to/save.pond` 複驗。

早期 Web 建置的 Chromium 觸控模擬，後續渲染改動需重驗。 [首頁](web/webtitle.png) → [匯入](web/imported.png) → [進園](web/parkweb.png) → [直向暫停與建造](web/buildweb.png) → [轉橫向開交通](web/transit.png) → [票價 1 改 2](web/fare.png) → [轉直向](web/transit_vertical.png)。截圖未證明 iPhone Safari 實機結果。

### 觸地修正後的 Web 操作

Chromium 軟體渲染與觸控模擬。[首頁](capybara/web/webfinaltitle.png) → [選擇 demo.pond](capybara/web/select2.png) → [直向進園](capybara/web/inside2.png) → [暫停與建造](capybara/web/construction2.png) → [轉橫向](capybara/web/construction3.png) → [交通票價 1](capybara/web/transport2.png) → [點票價加到 2](capybara/web/fare2.png) → [返回](capybara/web/return2.png)。直向 390 × 844 的橫捲列末端可見部分按鈕，需改善。橫向 844 × 390。未驗 iPhone Safari、實際放置或重載後票價。將本機測試步驟整理為 `python tools/remaster_web.py 8154 /tmp/pond-captures`，需先在 127.0.0.1:8154 提供匯出目錄，逐圖核對結果。

[49 種穩定偏移修正與地面對照](rest/README.md) 使用下列初查資料。
## 蒙皮輪廓初查

[各動作最低頂點與總高度範圍](pose-bounds.csv)。使用 Godot 4.7.2 圖形環境執行 `godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_bounds.gd -- /tmp/posebounds.csv`。各取 12 個等分相位，115 種共 460 段。高度以物種顯示原點為基準，未加入地形、跳躍、樹棲、個體基因比例或水域位移。海洋 20 種及鳥園 15 種另列。其餘 80 種若一段的全程最低值低於 −0.05 m 或高於 0.05 m 則優先複查，共 53 種、74 段。此門檻只用於排序。最低點可能是下顎、腹部或尾巴，尚須在玩家視角檢查接觸、肢體與動作混合。

- 2026-12-26 [混養追蹤及隧道](tank-performance/README.md) 已檢查遠樹切換與透明面方向，首幀、幀率與真機待驗。

- 2026-12-26 [五種海洋哺乳動物及平台](mammals/README.md) 動畫抽驗及三種往返，待群游、異深與手機檢查。

- 2026-12-26 [綠蠵龜與玳瑁](turtles/README.md) 三視角與上岸已抽驗，混養、幼體和手機待驗。

- 2026-12-26 [章魚、水母及史前海生動物](deep/README.md) 已初測。20 種海洋動物各有 17 個動作，待完整群游、不同深度與實機驗證。
- 2026-12-26 [管理、財務、研究](office/README.md) 分頁與搜尋，Web 管理點選和旋轉。
- 2026-12-26 [四種鸚鵡與巨嘴鳥](canopy/README.md) 鳥園模型、動作對照及平台頂面修正。
- 2026-12-26 [孔雀、白頭海鵰、雪鴞與倉鴞](plumage/README.md) 及九種鳥飲水、直橫向百科。
- 2026-12-26 [大白鵜鶘、白鸛及北島褐鷸鴕](waders/README.md)，池岸、撈魚與涉水實測。
- 2026-12-26 [無齒翼龍、風神翼龍與喙嘴翼龍](pterosaurs/README.md)，翼膜、前肢支撐、滑翔與取景。
- 2026-12-26 [南方跳岩企鵝、大紅鶴及水下觀景](marsh/README.md)，池底、浮環與單腳休息。

- 2026-12-26 [歐亞水獺、美洲河狸、鴨嘴獸與香蒲](river/README.md)，附陸地、水域影像及原生接地檢查。
- 2026-12-26 [尼羅鱷、美洲短吻鱷與十種濕地設施](crocs/README.md)，含購入位置及固定鏡頭潛伏路徑。

- [綠森蚺、紅耳龜與北極熊](flood/README.md) 完成模型初版、陸水動作取樣與北極熊岸線檢查。累計 49／115 種初版，群體行為與最終驗收待辦。

- [大熊貓、小熊貓、馬來熊和吊掛式餵食器](forest/README.md) 累計 52／115 種初版。檢查陸地和爬梯動作、使用中拆除。不同年齡及靈長類接觸待驗。

- [六種貓科](cats/README.md) 累計 58／115 種模型初版。追蹤相機拍攝引入位置，兩種體型測步幅。夜間和斜坡等情境待驗。

- [40 種動物及雌孔雀圖集](atlas/README.md) 比對 1,920 組固定鏡頭畫面，記錄解碼資料量、Web 包和未覆蓋項目。

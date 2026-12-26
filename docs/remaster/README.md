# 池畔手記 V2.0 開發中畫面與驗收

2026-12-26（台灣）。來源為 Phase 33 候選 1d89872，其父系包括 main 2c41e0a。這是開發證據，保留 V1.6 版本標籤，未發布 V2.0。

[逐項驗收表](acceptance.md) · [物種索引](species.csv) · [動作來源與實際長度](clips.csv) · [動作新舊對照](residents.mp4)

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

## 動物

執行 `godot -s tools/remaster_species.gd -- /tmp/frames`。可在目錄後列出物種 ID 做局部複驗。舊版使用同一支工具。以 `python tools/remaster_reel.py /tmp/old /tmp/new /tmp/residents.mp4` 串接原生渲染。每段取 12 個等距相位並正規化為一秒。此影片供比對骨架與模型，未保留遊戲內原速或交互判定。初查發現 24 個休息及 5 個水中覓食片段只有一張相異畫面，補動作後重取這 29 種的四段。未通過半寫實品質、原速步態或全部動態驗收。

## 交通與操作

[70 日長測](transport-70d.txt) 使用切換表現層前的示範測試，將 tools/verify_phase33.gd 的 16800 步改為 84000 步，每步 0.1 秒。現金 3068 → 9945。完成乘坐 1054 次，遊獵車 794、小火車 85、纜車 21、船 154。 [首尾存檔檢查](route-samples.txt) 顯示三線起始距離超出可視範圍，只有遊獵車具觀景條件。第 71 天已有 6 次死亡，存活 0 隻，最後事件為自然死亡。保留壽命設定。此情境不能證明長期動物照護合格。隔離資料目錄後使用 `godot --headless -s tools/remaster_routes.gd -- /path/to/save.pond` 複驗。

早期 Web 建置的 Chromium 觸控模擬，後續渲染改動需重驗。 [首頁](web/webtitle.png) → [匯入](web/imported.png) → [進園](web/parkweb.png) → [直向暫停與建造](web/buildweb.png) → [轉橫向開交通](web/transit.png) → [票價 1 改 2](web/fare.png) → [轉直向](web/transit_vertical.png)。截圖未證明 iPhone Safari 實機結果。

# 綠森蚺、紅耳龜與北極熊

2026-12-26，接續 15519a7。從園區的「動物」進百科，搜尋物種並切換動作。市場引入仍按原本的研究、氣候、乾地及水域條件判定。

- [側視比較](compare.jpg) 上舊下新。[背面與背甲](dorsal.jpg) 可看綠森蚺環斑、龜甲盾紋與熊的肩背。綠森蚺沿 32 段脊柱計算水平與垂直曲線，紅耳龜有紅斑及黃線，北極熊有獨立肩、肘和掌部。各 15 段動作。
- [陸地](ground.mp4) 和 [池水](pond.mp4) 左舊右新。兩邊以相同正交方向拍攝，取景依模型調整。舊版影格沿用 5569d06 時未改動的三種模型。每段取 12 個相位，壓成一秒以便並看。
- [引入位置](clearance.jpg) 上為新模型初稿，下為避開圍欄後，同方向跟隨動物。沿用既有鱷魚的淨空檢查，找不到合適位置時保留原備援。[北極熊行進、入水及返岸](route.mp4) 採 Godot 沙盒濕地，腳本經市場引入並步進水域行為，每 0.2 秒取樣，共 114 張。22.8 秒影片用於核對動作及水線，無法代表完整模擬的幀率。
- 陸上接近池岸時按實際移動距離重定步頻。修正綠森蚺抬頭時身長拉伸及低頭穿地，32 段中最大相對長度誤差約 4.33%。北極熊跑步最低點曾為地下 29 mm，調整足掌與取樣密度後，64 相位實測約 −3.26 至 +0.36 mm。仍有毫米級誤差，未逐幀驗收群體轉身。

## 重現與測試

在專案根目錄使用 Godot 4.7.2 Compatibility，隔離測試存檔。以 Python 重建模型及統計後匯入。四份沿用的圖集只更新第 67、68、69 格（從零起算）。百科界限只套用輸出中對應三筆。

```sh
export XDG_DATA_HOME=$(mktemp -d)
python3 tools/remaster_freshwater.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --flood
godot -s tools/remaster_catalog_bounds.gd -- /tmp/box.gd
godot -s tests/marsh_motion.gd
POND_ROUTE=polar_bear POND_VISUAL_DIR=/tmp/route POND_SPECIES_FILTER=green_anaconda,red_ear_slider,polar_bear godot -s tools/visual_wetland.gd
```

分批 phase35 538、shore 99、phase18 432、phase55 224、phase58 44、remaster 153，共 1490 項通過。另有十種濕地原生動作檢查 128 項及 115 種百科取景通過。岸線涵蓋成幼體深池、淺池觸底。匯入、啟動 120 幀及單執行緒 Web 匯出完成，PCK 由 35,938,368 增至 37,190,036 位元組。仍須驗收手機資源負荷、實機、多物種共池與完整回歸，未上線。

以本機 HTTP 提供 Web 匯出後執行 `python3 tools/remaster_web.py 8209 /tmp/v109 --polar`。Chromium SwiftShader 匯入 Phase 33 園區，觸控操作搭配鍵盤輸入 polar。[390 × 844](portrait.jpg) 搜尋、選擇北極熊、開動作清單、游泳。[844 × 390](wide.jpg) 保留游泳姿態、左轉、縮小、返回園區。已核對截圖，腳本結束碼 0。未測 iOS 鍵盤與 Safari。

# 淡水哺乳類與香蒲｜2026-12-26

接續 dd4da8f。從動物百科搜尋歐亞水獺、美洲河狸、鴨嘴獸。保留既有市場、研究、棲地、繁殖與照養規則。每個新模型有 18 根骨骼、單一材質及 15 段原生動作。河狸改用扁平尾槳和橙色門齒，水獺以漸細長尾、淺色喉部和鬍鬚辨識，鴨嘴獸用分離的上下喙、寬蹼和短肢。

## 畫面和已知問題

[體態前後比較](bodies.jpg) 上排為重建前，下排為新模型。[地面影片](ground.mp4) 與[水域影片](pond.mp4) 各包含三種動物、每種四段動作，左舊右新。Godot 4.7.2 Compatibility 同方向正交取景，距離依模型調整。每個動作抽 12 個相位排成一秒，展示姿勢變化，遊戲內播放速度另依移速調整。

[建造與購買後的棲地實景](park.jpg) 各列依序是水獺、河狸、鴨嘴獸。左岸上右水中，透過遊戲函式驅動。[河狸水線和香蒲](reeds.jpg) 上圖為重建後初測，下圖為調整後同角度。原生 Linux llvmpipe 640×360。此水面鏡頭兩次均為 98 draw calls，圖元由 263949 增至 266885。Web PCK 從 f75fd0d 的 32315340 增至 34043504 位元組，包含期間其他修改。待驗證大量同種個體、遠景、坡岸、日夜及 iPhone 的效能與辨識度。

首版有 10 項動作檢查未通過，鴨嘴獸進食最低點達 −0.0494 公尺。修正頸部與下顎角度及休息姿勢後，進食最低點達 −0.00125 公尺。Phase 35 首跑另有河狸浸水深度失敗，已調整水線及抬頭角度，沿用原斷言重跑通過。香蒲叢共用網格，沿用原造價與格位。

## 重現

使用 Python 3、NumPy、Pillow、FFmpeg 及 Godot。舊圖用 dd4da8f 擷取。重建後將下列目錄位置依執行環境調整。

```sh
python3 tools/remaster_river.py
python3 tools/remaster_rest_fit.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --river
godot -s tools/remaster_catalog_bounds.gd -- /tmp/box.gd
# 核對三種動物在 ParkCatalogBounds.gd 的取景資料並同步
godot --headless --editor --import
godot -s tests/marsh_motion.gd
godot -s tests/catalog_projection.gd
godot -s tools/remaster_species.gd -- /tmp/new eurasian_otter beaver platypus
godot -s tools/remaster_species.gd -- /tmp/new-water --waterfowl eurasian_otter beaver platypus
python3 tools/remaster_canopy_film.py /tmp/old /tmp/old-water /tmp/new /tmp/new-water --river
XDG_DATA_HOME=$(mktemp -d) POND_VISUAL_DIR=/tmp/river POND_SPECIES_FILTER=eurasian_otter,beaver,platypus godot -s tools/visual_wetland.gd
```

五套分批 842 項通過，包含 shore 72、phase35 518、phase38 60、phase58 44、remaster 148。另驗五種動物原生動作 58 項、115 種百科投影與圖集 62、63、64 格，四張圖集其他格未變。完成匯入、120 幀無畫面啟動和單執行緒 Web 匯出。尚未全量回歸，未發布。

## 瀏覽器操作

Chromium SwiftShader，本機單執行緒 Web。以觸控模擬匯入 Phase 33 的 demo.pond，進園後開啟動物百科。[直向 390×844](portrait.jpg) 以鍵盤搜尋 beaver，點選美洲河狸，再選游泳。畫面標示「游泳｜原生動作」。[橫向 844×390](wide.jpg) 左轉、縮小、返回園區，已核對畫面。以本機伺服器提供匯出目錄後執行 python3 tools/remaster_web.py 8196 /tmp/review --beaver。沒有 iPhone Safari 實機或軟鍵盤證據。

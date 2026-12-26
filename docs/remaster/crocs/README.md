# 尼羅鱷、美洲短吻鱷與濕地設備

2026-12-26。從 5569d06 接續。打開動物百科，搜尋尼羅鱷或美洲短吻鱷。完成原本的研究後，從市場引入具備合適水域及乾地的棲地。可觀察靠岸、入水、潛伏、返回與曬背。

## 引擎畫面

- [吻部和上下顎](snouts.jpg) 左為尼羅鱷，右為美洲短吻鱷。以不同頭骨輪廓、齒列、鱗片色帶和背甲區分。兩者各有 10 節尾骨、四肢關節和 15 段原生動作。尼羅鱷另保留觀察、嗅聞及展示。
- [地面](ground.mp4) 與 [水域](pond.mp4) 為左舊右新的 Godot 渲染，四段動作各取 12 個相位。相同正交方向，取景距離隨模型調整。此組比較每段播放一秒，未反映遊戲速度。
- [建造全景](overview.jpg) 同角度，上圖仍使用舊設備，下圖為新版。魚類餵食器有橘蓋料斗和出料槽，過濾器有雙筒及管線。另更新浮木、河狸巢、水下岩石、兩種曬背台、企鵝休息台、玻璃觀景平台及木棧道。沿用原交易成本、格位與儲存 ID。[石面及器材明暗校正](normals.jpg) 上圖是網格面向調整前，下圖為調整後。
- [購入位置](fence.jpg) 最初尼羅鱷吻部穿過圍欄。兩種鱷魚現在優先在具有轉身空間的乾地套用原最大間距規則。沒有合適內格時仍允許原有落點。上下圖均以購買後的動物為中心。這項處理只涵蓋購入時，狹小棲地和長身動物轉彎仍需檢查。

## 量測

Godot 4.7.2 Compatibility，Linux Xvfb llvmpipe。相同工具、相同水池、建立動物前，單次採樣。幾何量上升，不能推論實機 FPS。

| 畫面 | draw calls 前 → 後 | 圖元前 → 後 |
|---|---:|---:|
| 全景 900×506 | 186 → 160 | 498894 → 512694 |
| 建造 390×844 | 219 → 193 | 364243 → 378043 |
| 建造 844×390 | 299 → 273 | 556202 → 570002 |

## 重現

使用 Python 3、NumPy、Pillow、Godot 和 FFmpeg。先在 5569d06 使用相同命令擷取 old 和 old-water。路徑需使用空白輸出目錄。

```sh
python3 tools/remaster_crocodilians.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --crocs
godot -s tools/remaster_catalog_bounds.gd -- /tmp/box.gd
# 核對取景資料，將兩種鱷魚的變更同步至 ParkCatalogBounds.gd
godot --headless --editor --import
godot -s tests/marsh_motion.gd
godot -s tests/catalog_projection.gd
godot -s tools/remaster_species.gd -- /tmp/new nile_crocodile american_alligator
godot -s tools/remaster_species.gd -- /tmp/new-water --waterfowl nile_crocodile american_alligator
python3 tools/remaster_canopy_film.py /tmp/old /tmp/old-water /tmp/new /tmp/new-water --crocs
XDG_DATA_HOME=$(mktemp -d) POND_ROUTE=nile_crocodile POND_VISUAL_DIR=/tmp/route POND_SPECIES_FILTER=nile_crocodile,american_alligator godot -s tools/visual_wetland.gd
ffmpeg -framerate 5 -i /tmp/route/nile_crocodile-%04d.png -pix_fmt yuv420p -crf 17 -movflags +faststart route.mp4
```

## 實際路徑與分批驗證

[尼羅鱷固定鏡頭](route.mp4) 為沙盒透過原有建造與購買函式配置園區後，以濕地控制器驅動並手動推進動畫。每步 0.1 秒，每兩步擷取一幀，157 幀共 31.4 秒，已抽查入水、潛伏、返回、上岸與曬背階段。初次錄影視野過窄，後續以起點和水中目標調整固定鏡頭。未啟動整園即時模擬，不能由此換算玩家 FPS。

phase35 533、phase18 432、shore 78、phase55 224、phase58 44、remaster 150，共 1461 項，分批皆通過。石面明暗修正後另重跑 phase35 與 shore。原生七種動作檢查共 83 項，其中 25 項為兩種鱷魚。百科投影 115 種通過，四張圖集只改動 65、66 格。全遊戲回歸、手機觸控與 iPhone 實機驗收未完成。

完成 Godot 匯入、單執行緒 Web 匯出及 120 幀無畫面啟動，Web PCK 35938368 位元組，前一批 34043504 位元組。前次 Chromium 河狸操作結果屬 5569d06，尚未在本次 Web 產物複驗。

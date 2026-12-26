# 跳岩企鵝、大紅鶴與淡水池｜2026-12-26

從 f0c6609 接續。從動物百科可查看「南方跳岩企鵝」與「大紅鶴」。沿用原有研究、交易與飼養門檻。園區內建造深淺相連的水池，企鵝會在水面移動、下潛、取食及返回岸邊，大紅鶴在淺水覓食。水下玻璃觀景須靠近符合水深的棲地。水中豐容玩具沿用原 ID 和費用，改用帶防滑紋的浮環。

## 引擎畫面

- [地面動作](ground.mp4)、[水域動作](pond.mp4) 左為舊版，右為重建後。原生 Godot 4.7.2 Compatibility，使用相同取景演算法和方向，距離依模型尺寸而定。每個動作取樣 12 個相位後排為一秒。不是遊玩幀率。紅鶴保留既有涉水行為，展示用共用水域動作不表示會主動深潛。
- [企鵝關節](gestures.jpg) 從上到下為梳羽、展示、抖動、潛水，每排四個相位。[棲地實景](park.jpg) 透過遊戲函式建造、購買及移動。[直橫向工具](water-tool.jpg) 為視窗尺寸模擬，尚未在這版執行觸控。
- [豐容玩具與覓食方向](enrichment.jpg) 上排為重建鳥類後，紅鶴與原木箱重疊，下排為改用浮環並朝池內覓食。[河床與玻璃](glass.jpg) 上下排為同一水池、相同取樣時機。外景角度不變，玻璃視野由 70° 調整為 46°，離開恢復原環境及視野。兩個外景的 draw calls 分別由 96、108 增加至 98、110。軟體渲染，不推論手機速度。
- 先前企鵝的額外直立校正與強制替代飲水已移除。新模型直接提供十五段動作，另重新綁定三個既有表情。首輪企鵝圖示冠羽撞到邊界，調整後四張圖集只有 60、61 格改動。原生量測發現四項接地偏差，其中紅鶴休息會套用舊版 −0.05130 公尺校正。更新校正產生器、企鵝上身關節與步伐過渡後，紅鶴休息最低點範圍為 −0.00083 至 0.00103 公尺。

## 重現方式

從專案根目錄執行，需 Python、NumPy、Pillow、FFmpeg、Godot 和圖形環境。歷史 Blender 生成工具保留供舊版使用，這兩種動物以 remaster_marsh.py 為準。對照影片的 old 目錄以 f0c6609 版本的模型擷取。

```sh
python tools/remaster_marsh.py
python tools/remaster_rest_fit.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --marsh
godot -s tools/remaster_catalog_bounds.gd -- /tmp/box.gd
# 比對 ParkCatalogBounds.gd 並同步兩種動物資料，再次匯入
godot -s tests/marsh_motion.gd
godot -s tests/catalog_projection.gd
godot -s tools/remaster_species.gd -- /tmp/new rockhopper flamingo
godot -s tools/remaster_species.gd -- /tmp/new-water --waterfowl rockhopper flamingo
godot -s tools/remaster_species.gd -- /tmp/gestures --penguin rockhopper
python tools/remaster_canopy_film.py /tmp/old /tmp/old-water /tmp/new /tmp/new-water --marsh
XDG_DATA_HOME=$(mktemp -d) POND_VISUAL_DIR=/tmp/marsh POND_SPECIES_FILTER=rockhopper,flamingo godot -s tools/visual_wetland.gd
```

仍待不同池形、坡岸、群體與水下遮擋、完整手機操作、Safari 實機效能和全遊戲回歸。未發布。

## 分批驗證與限制

Linux Godot 4.7.2。動物修正後執行 phase31、phase18、phase55，河床及觀景調整後執行 shore、phase35、phase46、phase38、remaster、phase58。各取最後一次，共九套 1886 項通過，另有原生動作檢查 25 項、百科投影 115 種、場景匯入、120 幀無畫面啟動及單執行緒 Web 匯出。非全遊戲回歸。Phase 58 保留付費開挖、橋下淨空、天候恢復、拆除及讀檔。

Phase 46 每組呼叫 120 次 simulate(0.1)，單位為毫秒。第二次在沒有其他 Godot 渲染工作的情況下單獨重跑。沒有控制所有隨機來源與主機負載，不將差異歸因於單一因素。

| 動物／遊客／員工 | 第一輪 P50 | 第一輪 P95 | 單獨重跑 P50 | 單獨重跑 P95 |
| --- | ---: | ---: | ---: | ---: |
| 24／24／12 | 6.228 | 15.774 | 10.525 | 22.335 |
| 48／80／24 | 12.405 | 27.691 | 18.170 | 40.214 |
| 80／120／32 | 36.987 | 98.380 | 30.200 | 85.287 |

兩次均通過 58 項，但高容量模擬成本仍然偏高。未計入渲染，不能當成實機 FPS。

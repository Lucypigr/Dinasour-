# 藍孔雀、白頭海鵰、雪鴞與倉鴞｜2026-12-26

由 dfebb3e 接續。進入「動物 → 百科」，在搜尋欄輸入「藍孔雀」或 peafowl，選取物種後點「動作 → 求偶」查看四層尾屏。百科以成年雄鳥展示。動物市場和園內個體則依性別與年齡切換羽色及飾羽。海鵰有白頭白尾、黃鉤喙和指狀翼尖。雪鴞與倉鴞各有不同輪廓的臉盤、羽斑、眼色與尾羽。

## 引擎畫面

- [地面 16 秒](ground.mp4) 及 [展翼、求偶、巢穴 28 秒](wings.mp4) 左側為 dfebb3e，右側為新版。Godot 4.7.2 Compatibility，兩版使用相同取景規則，地面視野隨模型高度調整。每個動作均取 12 個相位，統一為一秒供逐姿勢比較。已查看代表影格。實際播放時間依原始動作長度及遊戲速度而異。
- [鳥園中實際入住、起飛、巡航、降落、停棲](aviary.jpg) 以沙盒資金和遊戲函式進行，拍攝於飲水等三段動作分離前，這五個姿態未更動。場景中孔雀為雌鳥。鳥園腳本回傳 0，另有小型鳥遭鋼柱遮擋、白色羽毛高光細節不足的風險。
- [市場雌雄對照](pair.jpg) 以及 [直向百科](catalog.jpg)、[橫向百科](wide.jpg)。百科上半為新模型接入後、調整鏡頭前，下半為調整後，同一批動作。直向搜尋、分類、物種選單移至第二列。展翼或開屏自動加大視野。工具列保留個別按鈕並新增動作選單。
- [九種鳥飲水](drink.jpg) 由左至右為四個相位。首次 Phase 18 的九個飲水案例均失敗。原本與待機首姿相同，取水動作也和啄食共用曲線。已重做飲水起姿、抬頭吞嚥、左右覓食和築巢。原斷言重跑通過。

## 重現

舊版與新版各以獨立資料夾擷取，視覺工具需圖形環境。以下由專案根目錄執行。工具依賴 NumPy、SciPy、Pillow、FFmpeg。重新產生鳥類前保留舊版擷取。本批沒有第三方模型輸入。

```sh
export XDG_DATA_HOME="$(mktemp -d)"
keys="indian_peafowl bald_eagle snowy_owl barn_owl"
python tools/remaster_canopy.py
python tools/remaster_plumage.py
python tests/canopy_skin.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --plumage
godot --headless --editor --import
godot -s tools/remaster_species.gd -- /tmp/new $keys
godot -s tools/remaster_species.gd -- /tmp/new-air --flight $keys
godot -s tools/remaster_species.gd -- /tmp/feed --feeding blue_yellow_macaw scarlet_macaw sulphur_cockatoo african_grey toco_toucan $keys
python tools/remaster_canopy_film.py /tmp/old /tmp/old-air /tmp/new /tmp/new-air --plumage
POND_VISUAL_DIR=/tmp/gallery godot -s tools/remaster_gallery_birds.gd
POND_VISUAL_DIR=/tmp/market godot -s tests/peafowl.gd
POND_VISUAL_DIR=/tmp/aviary POND_SPECIES_FILTER="$(echo "$keys" | tr ' ' ',')" godot -s tools/visual_aviary.gd
```

第一次雌雄測試將接觸陰影視為羽毛網格，造成八個誤報。已改為檢查 motion_model 下的兩個網格，保留顯隱及材質隔離斷言。測試含市場買入雄鳥、切換候選、年齡變更、存檔與重載。GLB 逐幀檢查九種鳥的九段動作，81 項通過。僅驗證模型空間。真實地形、混合過場、群鳥效能、長時間飛行、實機仍待驗。

Godot 4.7.2 headless 使用各自獨立的 XDG_DATA_HOME，執行 tests 內 phase18、phase16、phase55、phase27、peafowl、phase38、remaster、phase49、catalog_layout、phase36、phase37，最後一輪 11 套共 2379 個 PASS，退出碼均為 0，未發現 FAIL、ERROR 或 SCRIPT ERROR。實際渲染另使用 Linux Xvfb 與 Mesa llvmpipe。圖集像素核對僅變更第 75 至 78 格（從零計）。原生匯入、120 幀無畫面啟動、單執行緒 Web 匯出均通過。這些結果只涵蓋本次變更，不構成完整發布驗收。

## 全物種百科及交易所鏡頭

直向增加預覽面積後，第一輪 Chromium 回放發現水豚鼻端和孔雀尾羽被裁掉。[修正前後](framing.jpg) 上排舊取景，下排新取景。現在由實際骨架變形後的網格計算 115 種動物的範圍，另存 14 組空中範圍與孔雀開屏範圍。遊戲只在切換物種、改變視角或視窗尺寸等時機使用預先算好的尺寸，依攝影機軸和視窗長寬比取景。切換飛行動作時隱藏觀察室地板。使用者手動放大時可超出畫面。

替換模型或動作後，在有顯示器的環境執行 `godot -s tools/remaster_catalog_bounds.gd -- /tmp/catalog.gd`，確認回傳 0 及資料完整後，將輸出放到 ParkCatalogBounds.gd。每個入選動作四個相位，只代表抽樣範圍。執行 `godot -s tests/catalog_projection.gd` 檢查四種大小、四個角度、各包圍盒八個角，115 個物種通過。這不是全角度逐幀或全部模型的美術驗收。[水豚、長頸鹿、暴龍、水母取樣](others.jpg)。

以本機 HTTP 根目錄提供單執行緒 Web，執行 `python tools/remaster_web.py 8194 /tmp/preview --catalog`。Chromium SwiftShader 觸控模擬搭配鍵盤輸入，匯入 Phase 33 demo.pond，進園並由動物工具打開百科。[390 × 844 搜尋與選單](web.jpg)，[844 × 390 左右旋轉與返回](web-wide.jpg)。原測試中的 zoom 點位為右轉，不能證明縮放。已在下一批翼龍測試更正點位。未在 iPhone 或 Safari 驗證。

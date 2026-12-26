# 竹林動物與吊掛式餵食器

2026-12-26，從 2d85d34 接續。百科可輸入 giant_panda、red_panda 或 sun_bear，切換待機、進食和休息。園區內沿用研究與市場購買流程。為小熊貓或馬來熊的棲地安裝吊掛式餵食器，備好竹子或水果，可觀察爬梯和高架進食。

## 模型和動作

[舊新對照](compare.jpg) 第 1、2 排依序為舊、新待機，第 3、4 排為舊、新休息。[正面](faces.jpg) 核對眼斑、肩帶、胸斑和耳廓。[影片](ground.mp4) 左舊右新，同方向、依模型取景，待機、行走、進食、休息各取 12 個相位，播放各一秒。這組用於比較動作，沒有按遊戲時鐘播放。

三種各 9 段原生動作。小熊貓有 15 節環紋尾。移除三筆舊休息偏移並以位移控制步頻。原生蒙皮測試初版發現休息穿地最多約 76 mm，調整手肘、腳掌、尾根與低頭角度後，步行和跑步各測 64 相位，其餘各 16 相位，27 項通過，最低點最深約 2.49 mm。涵蓋地平面，仍需驗斜坡和轉身。

## 高架進食

[同角度局部](rack.jpg) 依序為馬來熊修正前、修正後、小熊貓修正前、修正後。[馬來熊](sun_bear.mp4) 和 [小熊貓](red_panda.mp4) 左為新動物搭配舊餵食器，右為新動物與新餵食器。Godot 正交鏡頭固定於餵食器，依序記錄上爬、進食和下降。腳本以 0.1 秒步進，每 0.2 秒取樣，各 37 張。兩次依進入上爬階段開始記錄，可能相差一次步進。無法用此影片推算裝置幀率。

第一次錄影看見動物垂直穿過舊食槽。新設施採單一共用網格，斜梯在木板外側，前方懸掛淺盤。保持原先 1.30 公尺高、使用格位、造價、餵食時間、扣料及預約。修正旋轉方向和登台時機後，測試覆蓋四個方向、角色中心不進入板下、單次扣料、下降接地和中途拆除。仍需驗不同年齡體型、所有靈長類與每根梯棍的接觸。

## 重現

在根目錄執行。渲染項目需要圖形顯示。只有圖集第 40、41、43 格（從零起算）變動。取景輸出僅套用三種對應列。

```sh
export XDG_DATA_HOME=$(mktemp -d)
python3 tools/remaster_forest.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --forest
godot -s tools/remaster_catalog_bounds.gd -- /tmp/box.gd
godot -s tests/marsh_motion.gd -- --forest
godot --headless -s tests/forest_rack.gd
POND_VISUAL_DIR=/tmp/forest godot -s tools/visual_forest.gd
godot -s tests/catalog_projection.gd
```

Godot 4.7.2 Compatibility，Linux Mesa llvmpipe。吊掛式餵食器 39 項與實景腳本 14 項通過，百科取景 115 種通過。匯入、啟動 120 幀與單執行緒 Web 匯出完成。PCK 由 37,190,036 增至 38,625,624 位元組。完整回歸、群體與實機驗收待辦，未發布。

分批測試 phase32 627、phase31 345、phase52 133、phase55 224、remaster 156，共 1485 項通過。最後調整登台時機後重跑直接涵蓋吊掛式餵食器的 phase32，627 項再次通過，未重複計入。

本機 HTTP 提供匯出後，以 `python3 tools/remaster_web.py 8218 /tmp/v118 --forest` 操作 Chromium SwiftShader。匯入 Phase 33 園區，[直向 390×844](portrait.jpg) 觸控開啟百科、鍵盤搜尋 red_panda、選取並切換「飲水」，[橫向 844×390](wide.jpg) 保留動作、旋轉、縮小和返回園區。截圖已核對，腳本結束碼 0。未測 iPhone Safari。

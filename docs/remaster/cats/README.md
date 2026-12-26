# 六種貓科的動作、外觀與引入位置

2026-12-26，從 1e06307 接續。園區 → 動物 → 百科，依序搜尋 tiger、jaguar、leopard、snow_leopard、cheetah、eurasian_lynx。切換動作、左右轉及縮放。依原研究條件在市場購買，進入園區追蹤觀察。

## 實際渲染

- [舊新比較](compare.jpg) 第一、二排為老虎、美洲豹、花豹的舊版和新版。第三、四排為雪豹、獵豹、歐亞猞猁。[正面及趴臥](face.jpg) 可看眼睛、耳簇、臉頰、下顎和尾姿。美洲豹較粗壯且玫瑰斑內有深色斑點，花豹體態較修長。雪豹有灰白厚尾，獵豹臉側有淚痕，猞猁有短尾和耳簇。
- [六種動作對照](ground.mp4) 左舊右新。每種依序待機、走路、進食和休息。相同正交方向，按模型自動取景。每段取 12 個相位、播放一秒。這是正規化比較，沒有按遊戲時鐘播放。
- [購入後追蹤](arrival.jpg) 兩邊均為新模型。左圖用舊引入流程，右圖優先在有四個相通鄰格的乾地引入。以實際市場購買、快速建造和追蹤相機測試，隱藏介面、844 × 390 取景。六個案例原本都靠圍欄轉角，改後都在內側，無適合位置時維持原備援。未修改價格、容量或可購買條件。

## 檢查與重現

第一版老虎跑步最低點從地下 7.8 mm 到離地 28.1 mm。調整支撐期身體高度後，64 相位最低點在 −1.29 至 +0.01 mm 內。相同測試涵蓋其餘五種。第二輪修正尾巴懸空、頸部過細和眼睛被口鼻遮住。新造型依然偏風格化，需再驗收多物種、斜坡、轉身及夜間可讀性。

六種共 54 項原生動作檢查通過，走、跑各 64 相位，其餘各 16。savanna 以兩種體型比對後足在著地段兩點的位移，不能推論所有步態均無滑步。修改生成器後另在獨立目錄重建獅子、長頸鹿及斑馬，核對三份 GLB 位元一致。維持歷史老虎 attack 和 dead 的動作名稱，未加入戰鬥玩法。

```sh
export XDG_DATA_HOME=$(mktemp -d)
python3 tools/remaster_cats.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --cats
godot -s tools/remaster_catalog_bounds.gd -- /tmp/box.gd
godot -s tests/marsh_motion.gd -- --cats
godot --headless -s tests/savanna.gd
POND_VISUAL_DIR=/tmp/field godot -s tools/visual_felids.gd
godot -s tests/catalog_projection.gd
```

圖集只有第 12、13、26、42、52、57 格更新（零起算），取景框只更新對應六種。Linux Godot 4.7.2 Compatibility，圖形測試使用 Mesa llvmpipe。實景腳本 18 項、百科取景 115 種通過。匯入、啟動 120 幀與單執行緒 Web 匯出完成。PCK 由 38,625,624 增至 43,171,472 位元組。尚未做全遊戲回歸、iPhone 實機與正式站驗收。

分批測試 savanna 42、phase32 627、phase14 34、phase34 209、remaster 158、phase22 268、phase29 619、phase35 538，共 2495 項通過。不同分批的驗證僅適用於當時測試範圍。

以 HTTP 提供單執行緒 Web 匯出，執行 `python3 tools/remaster_web.py 8224 /tmp/v124 --tiger`。Chromium SwiftShader 匯入 Phase 33 園區。[直向 390×844](portrait.jpg) 觸控進入百科、鍵盤搜尋 tiger，選取老虎和「休息」。[橫向 844×390](wide.jpg) 保留趴臥，左轉、縮小、返回園區。腳本結束碼 0，已核對截圖。未測 Safari。

新引入位置接線後另重跑 phase32，627 項全部通過，不重複計入。

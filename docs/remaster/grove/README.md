# 林木開發與回歸

固定 Phase 33 存檔、844 × 390、Godot 4.7.2 Compatibility、Linux llvmpipe。基準為 0951edc，取樣方式同[開發測量](../README.md)。每輪 10 幀暖機後取 60 幀，4 隻動物與 1 名遊客。園區首幀從建立 Park 開始，已完成首頁載入。靜態記憶體不含 GPU。單輪結果受軟體渲染與環境排程影響，不能推論 iPhone 幀率。

所有 16 個園外樹種鍵與 4 種灌木鍵改用原創枝幹、分層葉片與針葉。首頁、可建造樹木及園外分區批次共用網格。樹木數量、可建造範圍與遮蔭規則保留。針葉樹使用與闊葉樹不同的葉形、樹冠與季節權重。未涵蓋全部植物與造景。

- [原本首頁](before-title.png) · [這輪首頁](title.png)
- [原本園區](before-park.png) · [這輪園區](park.png)
- [原本起始區](before-day.png) · [這輪起始區](day.png) · [夜間](night.png) · [雨天](rain.png)
- [早期針葉樹分層過度](tiers.png) · [新枝葉風動影片](wind.mp4)。影片為原生渲染檢查場景，使用正式網格及材質，固定 24 fps 共 72 幀。此數字為取樣頻率。
- [春](season0.png) · [夏](season1.png) · [秋](season2.png) · [冬](season3.png)。在隔離資料目錄使用 `godot --audio-driver Dummy -s tools/remaster_capture.gd -- /tmp/grove seasons`。四季採相同晴天日照，關閉飄落粒子以比較葉色。檢查樹木材質參數及重設。手動切換季節供渲染驗證，非跨年自然演進測試。

## 量測

[逐輪數據](timings.md)。基準兩輪 556 次 draw calls。最終俯視替身 508 次，該輪 4.26 FPS、P95 372.3 ms、首幀 9.04 秒。各輪軟體渲染有明顯波動，未證明手機端提升。保留 [交叉平面偏瘦](plane-trial.png) 與 [投影暗帶](shadow-trial.png) 兩個淘汰版本。最終以主相機朝向處理投影，避免陰影 pass 把替身面轉向光源。

俯瞰相機 size 超過 25 時改用 16 格遠景圖集，每棵樹由完整模型換成相同中心與尺寸的雙三角面。縮回 22 以內或切到透視時取回原網格。兩個切換點分開以免雙指縮放在臨界處反覆切換。遠景使用固定角度及預先照明，仍有較軟的輪廓和轉場差異，不能用它驗收特寫。地面陰影、日夜與季節色調由引擎處理。

重跑同局測試可執行 `godot --audio-driver Dummy -s tools/remaster_capture.gd -- /tmp/switch lod`。匯入同一份存檔，暫停營運，以全樹、替身、替身、全樹依序切換。每段排除 6 幀再取 30 幀，每種模式共 60 幀。這項數據只比較樹木表現層，不含經營模擬負載。

[開發測試](tests.txt) 使用 Godot 4.7.2，每組隔離 XDG_DATA_HOME，執行 `godot --headless -s tests/名稱.gd`。7 組 922 項通過，涵蓋植栽鍵與建造範圍、替身切換與材質隔離、園區載入、氣候裝置與交通回歸。原生圖形驗證四季各 16 組樹木材質參數與重設成功。遠景與近景仍需在行動裝置測試轉場、透明邊緣和風動穩定性。

## Chromium 觸控模擬

[首頁](web/webfinaltitle.png) → [直向](web/inside2.png) → [經營](web/manage.png) → [建造](web/construction2.png) → [橫向交通](web/transport2.png) → [票價 2](web/fare2.png) → [返回](web/return2.png)。Web 匯出 PCK 18,624,928 bytes，SHA-256 `f54a132e645d886fb632a5471456c02127f5f421f4bff58d6bf1faa6049c65ed`。透過 `tools/remaster_web.py` 重播，未見 JavaScript 例外或 console error。SwiftShader 下遠景樹冠比原生畫面偏淡，實機需繼續驗證。尚未驗證 iPhone Safari。

[同局交錯數據](compare.txt) 在 4 隻動物、0 名遊客的暫停畫面，[完整網格](full.png) 為 3.57 FPS、P95 406.6 ms、494 draw calls，[遠景替身](overview.png) 為 7.35 FPS、P95 194.8 ms、499 draw calls。兩種呈現用同一份場景。這項量測與上方開啟經營模擬的 4 隻動物、1 名遊客測試分列。

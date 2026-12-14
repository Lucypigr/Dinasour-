# Phase 24.3｜濕地園區、真實水域與半水生動物大型擴充
日期：2026-12-15（Asia/Taipei）

## 玩家入口
建造 → 棲地 → 濕地；選取已圍欄、連通且有安全岸線的地格，再選挖淺水／加深水池／排水。單格或 3×3 筆刷沿用地形高度網格；排水後可用原地形工具重新塑造岸坡。濕地設施分頁共 12 種，水下觀景設於連通道路的水邊，點選後可進入／離開水下視角。市場、研究、百科及3D觀察室包含新增十種動物。設定→版本 24.3、FPS／渲染。

## 本地驗證
- Godot 4.7.2 Compatibility：完整 35 套腳本合計 **4493 PASS**（phase01–34 共 3979、phase35 共 514；較上一版本 +594）。在最終資產修正後跑完整回歸，新增 phase35 擴展後在乾淨專案匯出的隔離 PCK 重跑 514 PASS。新種全部完成研究、交易、圖鑑、九基礎與六水域動作、實際水陸位移、疾病中止水域活動、獸醫治療、出生/孵化及血統、游泳中保存並安全回載；員工補給扣料/扣款、過濾清潔、12 種施工、岸線連通限制及刪除池塘回岸也通過。原 60 種、17 步教學、三挑戰、24 動物／12 員工容量保留。
- 從 Git index 乾淨副本 Godot import、smoke、完整 Web export 及隔離 PCK 啟動成功，無 script parse/error。PCK 9,287,280 bytes（相對上一正式 PCK 8,028,792，+15.67%）；本地 SHA256 `bb17eecf0e15ce46abeb7829bb58d9e292e567a3644c79fd26193931eea13593`。遠端重新匯入的 PCK 雜湊可不同。排除 docs 的驗收圖片，避免相關資源增加 Web 體積。
- Xvfb/Mesa llvmpipe 實跑原遊戲視覺驗收 30 張，另取得 24 張濕地實際遊戲截圖（十種陸/水、園區、390×844 / 844×390、水下觀景；最後兩個外部模型重新匯出後補拍）；見 [實際畫面接觸表](phase24-3-wetland.jpg)、[逐幀渲染統計](phase24-3-render-metrics.json)。濕地樣本 draw calls 189–400，primitives 148406–283246，非同場景同規格效能比較；軟體渲染 1–5 FPS 不代表真機。外部素材原始骨架單位修正後再檢查實際畫面，避免僅 headless 假陽性。
- Web 啟動器將 JS/WASM/PCK 及相關資源複製為內容雜湊命名，HTML 指向新名稱，version.json 顯示 Phase、包檔 SHA 與檔案大小；保留原 index.* 和儲存路徑。HTML 仍受 GitHub Pages 現有快取策略影響。Chromium 本地嘗試受環境 socket 限制無法啟動，未宣稱 WebGL2 瀏覽器、iPhone 真機觸控或 FPS 通過。
- 10 個模型合 13,190 triangles、3,398,264 bytes、10–18 bones（兩個 Gobkit CC0 外部模型、八個原創 Blender 獨立模型）；實際模型雜湊及骨架資料見 tools/wetland_model_stats.json，授權見 ASSET_CREDITS.md。

## 邊界
深度與地形為遊戲化固定水位網格，上限144水格、64濕地設施；水域網格只在編輯及讀取時更新，不使用昂貴反射、水流或蓄水物理。濕地道沿現有遊客道路；玻璃觀景具實際可視/適合度收益及水下鏡頭，但不是完整可施工的地下步行隧道。平台使用既有岸邊行走與休息動畫。既有第三方設施網格共用，特殊設備使用原創組合幾何，不是十二個新增獨立外部模型。尚未進行 iPhone 真機 FPS、觸控、記憶體及長時間行為測試。未開始飛行或海洋水族館。


## 正式發布驗證（2026-12-15）
- [實作 commit](https://github.com/Lucypigr/Dinasour-/commit/733179cef23e7a21248afbc6a7f65fd0f5173e55) 已直接寫入 main；[Godot checks](https://github.com/Lucypigr/Dinasour-/actions/runs/49336611207) 全步驟 success，從實際 job log 計得 4493 PASS、0 FAIL；[Publish Pond Journal](https://github.com/Lucypigr/Dinasour-/actions/runs/49336611279) build/deploy success。
- [正式入口](https://lucypigr.github.io/Dinasour-/) 一般網址及帶查詢參數的 HTML 皆含相同 build SHA，version.json 一般與查詢參數版本完全一致。HTML 指向 pond-12745a97e5a4.js/.wasm/.pck；各资源 HTTP 200，正式 PCK 9,287,360 bytes，SHA256 12745a97e5a4fc149d3d5afea496ecc62c0453919558c68ff9021518a1a10bd8。實際重新下載並隔離執行 phase35，514 PASS。
- 雲端 Chrome 能開啟正式入口及版本 JSON，Godot 啟動頁明確回報缺 WebGL2 硬體支援，未進入 3D 介面；原生 Godot Xvfb/Mesa 截圖與手機佈局已驗證，但 iPhone 瀏覽器的實機觸控／FPS／記憶體仍待驗。正式站 max-age=600，雜湊資源減少舊 PCK 誤載機會，不清除既有存檔。
- 最終文件以純日誌提交 [skip ci] 不觸發重新部署，避免本次已驗證的正式 PCK 雜湊被再次匯出的 UID 改變。

- 正式 PCK 附加驗收：將 [phase24-3-additional-check.gd.txt](phase24-3-additional-check.gd.txt) 儲存為臨時 .gd 檔，用隔離 XDG_DATA_HOME 執行 `godot --headless --main-pack pond-12745a97e5a4.pck --script /path/to/phase24-3-additional-check.gd`，95 PASS／0 FAIL（含原建造前置檢查）。十種動物逐一驗證正常員工派工、付費補料和真實陸地吃料；四種高風險掠食者驗證禁止與紅鶴混養及市場拒絕購買。此獨立驗收不與 CI 4493 項重複加總。

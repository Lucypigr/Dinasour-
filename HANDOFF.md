# 接續開發｜池畔手記（Dinasour-）

- 專案：https://github.com/Lucypigr/Dinasour-
- 遊玩：https://lucypigr.github.io/Dinasour-/
- Godot 4.7.2 / GDScript / Compatibility / single-threaded HTML5 / iPhone landscape first.
- 開發方向：原創動物園＋史前動物經營模擬，參考同類型的玩法，不複製既有遊戲專屬素材。直接實作、測試、推送、確認 GitHub Pages，使用者無需貼 Prompt。

## 接續流程
1. 讀取 AGENTS.md、PLAN.md、ASSET_CREDITS.md 與 GitHub main 最新狀態。
2. 主線已完成 Phase 00–12，Phase 13A 為本次造景、豐容、原創模型材質動畫及合成環境音。程式保存於 main；實際部署狀態由 GitHub Actions 確認。
3. 下一步 Phase 13B：建築、遊客服務設施、觀景平台、正式素材與動畫的視覺提升。優先可在遊戲內操作的完整成果，再進入 Phase 14 地形及效能。
4. 嚴格保留既有營運與獨立沙盒存檔（user://pond-v1.cfg、user://pond-sandbox-v1.cfg）。新資料需有舊存檔預設。
5. 在發布前執行 Godot import、tests/phase01.gd 到 tests/phase14.gd（480 項通過基準）、啟動 smoke 與 Web export。實測畫面／真機效能須獨立報告，不以 headless 通過替代。
6. 主檔 Park.gd 管理時鐘、操作、存檔；ParkPopulation/ParkSpecies 管理動物；ParkConstruction/ParkHabitatMap 管理邊界拓撲；ParkMarket/ParkResearch/ParkCrisis 分別負責市場、研究、危機；ParkHabitatArt 負責造景與豐容，ParkAudio 負責音效。新模組沿用既有生命週期。
7. 新外部素材需確認授權、來源及模型動畫完整性；記錄 ASSET_CREDITS.md。四種自製模型仍非正式寫實骨架素材。維持低多邊形兼容。

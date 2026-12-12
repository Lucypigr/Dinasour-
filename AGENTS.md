# Pond Journal project rules
- Godot 4.7.2, GDScript, Compatibility renderer, single-threaded Web export.
- Mobile landscape and desktop browser; keep touch UI accessible.
- Preserve existing gameplay, original assets and attribution; do not overwrite existing user saves.
- Add only modules needed for the active milestone. Keep simulation time separate from render/input.
- Before changing public main, import, run the milestone tests, smoke startup and export Web. Report browser/device verification separately.
- Do not change deployment workflow unnecessarily. Read PLAN.md for planned milestones.

## 使用者指定：完整交付模式（2026-12-13）
- 收到「好」「繼續」「下一階段」等同意開發指令後，直接讀取 GitHub 最新主線、未完成分支、PLAN.md、HANDOFF.md 與 Notion 交接紀錄，延續尚未完成的階段。
- 在同一次任務中自主實作、執行新增測試與完整回歸、Godot import、啟動 smoke、Web 匯出；遇到錯誤立即修正及重測。不得僅交付規劃、提示詞或未驗證的程式便要求使用者再次說繼續。
- 驗證通過後，已獲使用者持續授權直接合併 main、發布 GitHub Pages、查核部署成功，無須再詢問是否測試、合併或發布。
- 完成後更新 GitHub 開發紀錄與 Notion 交接頁 https://app.notion.com/p/43420ea5ce8b81db91d8fdb5adc858b2 ，回報實際功能、commit、測試與部署結果，以及尚未驗證事項。
- 若工具、權限或測試環境確實阻礙交付，先嘗試可行替代方案；仍無法排除才如實回報，保留安全的正式版本，不虛構測試或發布，不以此授權跳過驗收。真機測試與自動測試分開記錄。

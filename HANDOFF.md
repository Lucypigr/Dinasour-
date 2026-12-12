# 接續開發｜池畔手記（Dinasour-）

- 專案：https://github.com/Lucypigr/Dinasour-
- 遊玩：https://lucypigr.github.io/Dinasour-/
- Godot 4.7.2 / GDScript / Compatibility / single-threaded HTML5 / iPhone landscape first.
- 開發方向：原創動物園＋史前動物經營模擬，參考同類型的玩法，不複製既有遊戲專屬素材。直接實作、測試、推送、確認 GitHub Pages，使用者無需貼 Prompt。

## 最新進度：Phase 15
- ParkAnimalMotion.gd：統一九種動作（idle/walk/eat/run/drink/rest/alert/social/forage），優先使用既有 GLB 原生動畫，缺少動作依骨架補製頭頸動畫（不是正式全身睡姿）；四種原創程序化模型均新增獨立動作。共用物種動畫快取，未更換模型或新增第三方素材。
- 草食探索後嗅聞、肉食巡邏或警戒、健康敏捷者偶爾短跑；維持需求優先、圍欄安全及有限飼料，不額外贈送食物。短跑額外耗體力，疾病或疲累轉步行；棲地巡邏邊界只在拓撲變更時計算。動畫速率跟隨時間倍速及暫停。
- 恐龍測試保留 8 種恐龍，新增奔跑、飲水、休息、警戒四個動作按鈕與原生／補製／自製動作提示，支援視窗內拖曳旋轉及雙指縮放。近看鏡頭按實際體型構圖，動物較易點選，地形上相機不低於地面，原創柔和接觸陰影取代原硬底圓形。
- 新增 tests/phase18.gd 106 項，自動測試涵蓋 17 物種各九動作、真實骨架差異、巡邏／奔跑、需求優先、暫停倍速、GUI 拖曳、手機橫屏佈局與存檔。實際 iPhone 動畫觀感及 FPS 尚未測量。下一步深化經營成長、目標與遊客體驗。

## 最新進度：Phase 14
- 園區造景 → 點分類直到「地形」→ 點地面，選 1×1 或 3×3 筆刷，升高／降低／平整。每次 0.5m，±2m 高度，保護道路、圍欄及其周邊地格、既有設施、蛋、景物。平整逐次回到 0m。保留起始園區。
- ParkTerrain.gd 生成真正的 3D 地面，ParkConstruction.gd 共用高度頂點、三角插值和存檔；ParkCamera.gd 地表拾取；動物、逃脫個體、員工及新生個體貼地移動。非平地拒絕新的路／欄／設施；快建選擇平地。地形繪製最多 4 個材質表面、8,712 三角形，僅變更或載入時建構；無地形時沿用原低成本地面。手機實機 FPS 尚未測量。
- 裝飾可放平坦園區空地，地表選項顯示首隻棲地動物的偏好與適合度；不適合地表會溫和提高壓力目標。非現實照護標準。豐容功能仍限棲地。
- 新增 tests/phase17.gd 的 42 項自動測試。舊存檔及沙盒相容；先讀原始碼、CI 與本頁最新段落確認部署狀態。下一步根據手機實際試玩，優先改善動物動畫、美術／經營節奏。

## 接續流程
1. 讀取 AGENTS.md、PLAN.md、ASSET_CREDITS.md 與 GitHub main 最新狀態。
2. Phase 00–13A 已完成。Phase 13B 加入可建造且有實際效果的觀景台、遊客 FIFO 服務排隊與容量、設施使用狀態、店面／員工／研究／孵化／醫療外觀與遊客行走動畫。遊客工具選「觀景台」再點起始觀景步道或鄰接棲地的連通觀景步道；查看模式可選設施，顯示排隊人數和容量。
3. Phase 13C：已新增可跳過／重開的新手引導（7 步，實際操作推進；舊存檔不強制開始），以及頂部「恐龍測試」8 種現有模型獨立觀察室（旋轉、縮放、待機/行走/進食，部分外部模型沿用現有替代動作）。觀察室暫停園區並復原速度，不交易、無新增動物、不切換存檔。教學進度保存於 park.tutorial_step。Phase 14 已接續，見上方最新段落。四種原創暫代模型仍待合法且經驗證的動畫資源替換（老虎、大象、腕龍、棘龍），可獨立整合，不阻斷現有經營功能。
4. 嚴格保留既有營運與獨立沙盒存檔（user://pond-v1.cfg、user://pond-sandbox-v1.cfg）。新資料需有舊存檔預設；觀景台保存於 guest_sim.platforms，排隊為瞬時狀態，載入後重新規劃，不重複收費。
5. Phase 13C 本地 Godot import、tests/phase01.gd 到 tests/phase16.gd（553 項 PASS）、啟動 smoke、Web PCK 匯出與 pack 啟動均通過；完整 HTML/JS/WASM 匯出及部署由既有 Pages workflow 產生。實際發布狀態以 Actions 為準；手機真機／FPS／記憶體未驗證。
6. 主檔 Park.gd 管理時鐘、操作、存檔；ParkPopulation/ParkSpecies 管理動物；ParkConstruction/ParkHabitatMap 管理邊界拓撲；ParkGuests 管理連通道路、平台、觀景及服務排隊；ParkMarket/ParkResearch/ParkCrisis 分別負責市場、研究、危機；ParkHabitatArt 負責造景與豐容，ParkAudio 負責音效。新模組沿用既有生命週期。
7. 新外部素材需確認授權、來源、模型動畫完整性；記錄 ASSET_CREDITS.md。四種自製模型仍非正式寫實骨架素材。維持低多邊形兼容。

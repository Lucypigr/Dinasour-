# Phase 24.5｜海洋水族館與史前海洋生態驗收（2026-12-16）
- 基準 main f46104697ca177418c4adc51a1971150d283189a；85物種、5710 PASS、正式PCK 12,029,748 bytes。
- 新版 105 種：83 現生、16 非鳥恐龍、3 翼龍、3 海洋爬行動物；20 個獨立骨架 GLB（9 Animundo CC BY 4.0 + 11 原創 Blender）；28,926 三角形、181 骨、240 源動畫，5,551,012 bytes；每種 9 基礎/8 水域 runtime clip，原生與衍生動畫區分。來源、原始素材 SHA256、面數、局部網格尺寸、動畫見 tools/marine_model_stats.json 和 tools/marine_asset_review.json。
- 建造或棲地選單→水族館（造景分類也可進入）；空棲地預設，建立水槽格、調整深度與環境、設備、隧道與水下鏡頭。預設未限制後續擴建；有動物時拒絕破壞性變更，安全擴建仍能進行。使用格狀抬高式水槽，由地面進入水面以下玻璃通道；不是挖地地下隧道，也不是完整自由曲線的水族館建築編輯器。
- 有界 3D 水域航點、空間/深度/連通/水鹽/轉彎檢查、水陸活動、換氣、群體跟隨、覓食與庫存、疾病、繁殖和存檔；獨立隧道路層及入口，遊客實際穿越，最多同時四名參與通道遊覽，觀景計分及收益。員工維護/補給/實際動線與費用，原教學、挑戰及容量保留。
- 測試：44 套 headless 回歸 6,972 PASS；追加安全擴建後 phase43 54 PASS（比上一輪多1），最終同口徑 6,973 PASS（相較 Phase24.4 +1,263），其中 phase39–44 合計1,103。原38套全部0失敗；新增六套0失敗。Godot import、startup smoke、Web release export；從單獨 Web PCK 啟動 smoke 並執行 phase39–44，1,103 PASS/0 FAIL。
- 本地 Web PCK 14,881,012 bytes（較 Phase24.4 正式版 +23.70%），SHA256 8d5eda0ca017595a7537ecd9ecb5f799a7ae942e4fc2e0a872eac030ec3743d9。實際遠端匯出雜湊需以部署 version.json 及下載檔案核查。
- [實際20種動物畫面](phase24-5/all-20-species.jpg)、[第二動作畫面](phase24-5/all-20-motion.jpg)、[海洋館、UI與隧道](phase24-5/aquarium-and-mobile.jpg)，44 張 Godot 4.7.2 Xvfb/Mesa llvmpipe 畫面，227–462 draw calls、170,472–384,124 primitives、1–5 軟體 FPS、27.42–30.39 MB renderer video memory、113.78–118.14 MB static memory。相同原始預設場景 900×506、同鏡頭同環境：290→290 draw calls，168,394→168,394 primitives，105,694,033→109,099,243 bytes 靜態記憶體、27,681,859→28,206,155 bytes 顯存；1→2 FPS 僅小樣本軟體渲染數值。細項 render_metrics.json、baseline_metrics.json。
- 限制：水族館建築為高起水槽與直角格網，直線/轉角/大廳共享透明組件，入口同地面高度、沒有獨立可編輯傾斜坡道或地下挖掘；水面波紋、玻璃和簡化珊瑚／海草/海床替代高成本水體效果，未實作完整體積光、獨立光斑/氣泡粒子或每種景物獨立專屬第三方模型。設備為可用功能但以既有或簡化正式模型表現。海底休息、群體與繁殖是遊戲化簡化；非現實飼養或古生物復原標準。模型中有低面數原創作品，無寫實重建保證。Xvfb/Mesa 不等同 iPhone，無真機 FPS/觸控或實際 Safari WebGL2 驗收。

## 正式發布結果
- 程式 main commit [6260127](https://github.com/Lucypigr/Dinasour-/commit/6260127a4837652bb48686d0792d5d225adbf2ab)；[Godot checks](https://github.com/Lucypigr/Dinasour-/actions/runs/49587615913) success，遠端實際日誌 6,973 PASS / 0 FAIL；[Publish Pond Journal](https://github.com/Lucypigr/Dinasour-/actions/runs/49587615961) build/deploy success。
- [正式版本資訊](https://lucypigr.github.io/Dinasour-/version.json)：Phase 24.5；資源 stem pond-fa8f7a2de71e，正式 PCK 14,887,284 bytes（較上一版 +23.75%），SHA256 fa8f7a2de71ee8a08bc5817e28aaf04b515064e3b49aafae7156fb85e34bb0d5。普通首頁及版本查詢首頁的 meta 與資源 hash 完全一致，JS/WASM/PCK 下載成功，PCK 實算雜湊一致。獨立正式下載 PCK smoke 及 phase39–44 共 1,103 PASS / 0 FAIL。
- 雲端 Chrome 實際開啟正式入口 HTTP 200；Godot HTML 明確顯示 WebGL2 不可用。此環境不能驗證 Web 遊玩渲染，不是資源404。iPhone 真機測試仍未執行。

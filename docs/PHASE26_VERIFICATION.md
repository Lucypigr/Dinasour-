# Phase 26｜大型園區擴建與手機效能最佳化（2026-12-16，台灣）

## 基準與實作
- 比較基準：main 38f7e336f4d63508a6aa138c17dda4de54c7f49d，Phase 24.5；105 種正式物種完全保留，三種 Phase 25 挑戰仍限制 24／12／24。
- Godot 4.7.2，Compatibility，Web 單執行緒；未增加物種或第三方素材。
- 52×52、80×80、104×104，每格 2 m。兩級相鄰土地以東、南方向擴張，經營售價 650／1300，沙盒可直接選較大規模；保留西側入口、既有世界座標及存檔 ID。道路／圍欄限額 1024／2560／4096，水域、造景、鳥園與觀景台限額按面積級別調整。
- 容量由 ParkCapacity.gd 管理；中型 48／24／80、大型 80／32／120 皆為明確 opt-in 實驗性配置（真機效能未驗證），預留胎兒、卵、史前海洋胚胎共用容量；超過舊上限時不能關閉實驗配置。遊客自然到達仍受道路承載公式限制。
- ParkExpansion、ParkMiniMap、ParkManagement：土地預覽、命名 26×26 格區域、工作區域、實際統計／人力缺額（遊戲估算）、地圖縮放與定位、壅塞／福利圖層。管理中心亦可直接進入區域工具。
- ParkHabitatMap：以圍欄包絡限制 flood-fill；同圍欄拓撲重用，更新出入口／衝突標記；路徑快取有界。ParkTerrain：擴建後以 16×16 格分塊，僅改變簽章的地形塊重建；ParkEcology：靜態棲地資料快取；Park/Staff/Aquarium：高個體數 tick 內同棲地群體、容量及廢物索引，生命、福利、繁殖、疾病全部照常更新。
- ParkLandscape：保持原模型與變換，將 MultiMesh 依園內和外圍地帶／區段裁切；管理中心熱力圖批次。效能／平衡／高畫質調整陰影演算法與距離；自動以幀時間連續量測與冷卻恢復。獨立效能測試在臨時園區模擬，原園暫停，提供 15 秒以上量測、FPS、P50、P95、1% low、幀／模擬時間、渲染統計及複製。
- 文件核對：Godot [MultiMesh](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html)、[DirectionalLight3D](https://docs.godotengine.org/en/stable/classes/class_directionallight3d.html)、[RenderingServer](https://docs.godotengine.org/en/stable/classes/class_renderingserver.html)；實際 API 由 4.7.2 import 與 Compatibility 原生渲染驗證。

## 原生效能前後比較
測試方式：同一台 Linux、Xvfb/Mesa llvmpipe、900×506、相同場景、鏡頭、seed、60 次 dt=.1 模擬更新、暖機後 20 幀；新版為平衡畫質。這是短樣本的軟體渲染快照，並非 iPhone／WebGL2 FPS，亦不能推估真機 FPS。Draw calls 及 primitives 為幀末值；primitives 包含三角形及其他渲染原語。兩版本用同一 tools/benchmark_phase26.gd；原始數字保留在 docs/phase26/benchmark.json。

| 場景 | FPS 前→後 | 幀時間 P50 前→後 ms | P95 前→後 ms | Draw calls 前→後 | primitives 前→後 | 模擬 P95 前→後 ms | 棲地同拓撲重查前→後 ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| 一般 | 10.90→12.29 | 90.99→73.93 | 102.64→103.95 | 425→487 | 190902→142704 | 3.07→0.94 | 18.56→0.12 |
| 濕地 | 11.15→12.04 | 88.45→78.24 | 98.51→112.08 | 422→484 | 206076→157878 | 1.65→1.27 | 10.32→0.17 |
| 鳥園 | 10.16→10.32 | 95.69→86.61 | 109.41→133.71 | 425→487 | 196084→147886 | 1.15→3.64 | 10.77→0.22 |
| 海洋館 | 7.28→12.16 | 128.41→76.58 | 173.61→114.20 | 416→478 | 190172→141974 | 4.25→1.37 | 18.51→0.11 |
| 混合 | 7.71→9.86 | 115.95→97.45 | 182.60→123.44 | 443→505 | 232376→184178 | 5.73→2.09 | 25.05→0.36 |

| 場景 | 初始載入 ms 前→後 | 新模型生成 ms 前→後 | 存檔 ms 前→後 | 渲染記憶體 bytes 前→後 | 靜態記憶體 bytes 前→後 |
|---|---:|---:|---:|---:|---:|
| 一般 | 3356.8→2285.7 | 19.5→11.7 | 2.90→1.10 | 28528939→28528939 | 110940788→112607049 |
| 濕地 | 792.1→890.8 | 2.4→3.0 | 1.20→1.08 | 28463051→28463051 | 110534928→112201333 |
| 鳥園 | 800.3→2121.6 | 3.9→7.6 | 1.40→2.38 | 28490963→28490963 | 110855627→112521744 |
| 海洋館 | 3201.4→920.7 | 11.4→4.2 | 6.47→1.45 | 28275751→28275751 | 110584072→112250189 |
| 混合 | 1424.5→940.5 | 12.5→9.7 | 2.16→2.74 | 28790799→28790799 | 111633429→113307018 |

動物／環境／遊客／員工／族群／其他分項 P95 與尋路搜尋次數均列入 JSON。分區批次可能增加 draw calls 及少量 CPU 靜態記憶體，減少送入渲染的原語；短樣本 FPS 有波動，不能宣稱全部場景或所有手機變快。

## 分級壓力及相容驗收
| 規模 | 動物／員工／遊客 | 模擬 P50 ms | P95 ms | 重載 |
|---|---|---:|---:|---|
| 52 | 24／12／24 | 6.29 | 12.49 | PASS |
| 80 | 48／24／80 | 16.68 | 32.25 | PASS |
| 104 | 80／32／120 | 27.97 | 55.63 | PASS |

壓力測試使用真實混合棲地、動物與工作者，指定 120 次 dt=.1 更新（12 模擬秒），另測容量拒絕、胎兒與胚胎預留、區域派工、地形塊重用、尺寸與存檔資料、暫停與 1x/2x/3x、原入口及挑戰上限。測試注入個體僅用於獨立壓測；正式市場／研究／繁殖的交易驗證由既有回歸覆蓋。

長時固定 30 Hz 壓測：61.00 模擬秒、1830 次更新，動物 80、員工 32、遊客 120（可正常離園），薪資支出 416、觀察到實際工作 True、疾病已恢復 True、安全棲地 True；步進 P50 51.31 ms、P95 149.10 ms（同主機另執行 PCK 匯出／獨立測試，不與空載數字作效能前後比較）。

- 完整回歸 45 套、7031 PASS（原 44 套 6973 PASS；新增 phase46 58 PASS）。
- Godot import、Web export 成功；隔離 Web PCK 執行 phase46 58 PASS。PCK 14,935,988 bytes（本地），SHA256 71a05714362051ab28a9d3af03c5d49929302a545a407319a00f2bedabb196bd。正式匯出及內容雜湊另見下節。
- 實際原生遊戲畫面： [大型混合園區](phase26/large-mixed-overview.jpg)、[棲地近景](phase26/large-close-habitats.jpg)、[手機小地圖](phase26/large-minimap-portrait.jpg)、[直／橫向管理及效能頁](phase26/mobile-layouts.jpg)、[實際效能結果](phase26/benchmark-result-portrait.jpg)。使用 Linux/Xvfb 軟體渲染。壓力畫面為可重現測試園區，而非裝飾美術示範。
- 真機 iPhone 30 FPS、Safari/WebGL2 渲染與觸控、長期實際玩家營運仍需真機驗收；不宣稱達成。高容量維持實驗性。尚未導入遠距骨架降頻或新的 LOD 模型；未更動重要模擬規則。

## 正式發布及下載驗收（2026-12-16）
- 程式提交 [372a210](https://github.com/Lucypigr/Dinasour-/commit/372a2104035e648b27ee8499392e14b104ed4777)。[Publish Pond Journal](https://github.com/Lucypigr/Dinasour-/actions/runs/49595641977) 成功。[Godot checks](https://github.com/Lucypigr/Dinasour-/actions/runs/49595641889) import/smoke 成功，GitHub Actions 遠端完整回歸 45 套、7031 PASS／0 FAIL（已核對原始日誌）。
- 正式 [遊戲入口](https://lucypigr.github.io/Dinasour-/) 的 version.json 顯示 Phase 26.0，HTML build meta 與資源檔名一致（pond-528e9d4cd731）。正式 PCK 14,936,020 bytes，SHA256 **528e9d4cd731b4a6653d01eca2bae2641ff2b5577bb4add0d8a5c777e3ab1f1a**，實際下載後 SHA256、檔案大小皆吻合；JS（279815 bytes）、WASM（39514754 bytes）、PCK 資源可存取。下載 PCK 在隔離目錄執行 phase46 得 58 PASS、0 FAIL。不同匯出環境的本地 PCK 雜湊不預期完全相同。
- 雲端 Chrome 實際開啟正式頁面顯示「WebGL2 - Check web browser configuration and hardware support」，未能啟動 Web 遊戲；使用前述 Godot 原生渲染驗收，不將雲端或 llvmpipe 數字當作 iPhone FPS。

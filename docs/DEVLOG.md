# 開發日誌

## 2026-12-26｜V2.0 Remastered 開發紀錄
- 首頁植栽及選單、HUD 操作列、地表與草葉、四線交通合批。修正頂點色、海月水母傘體與 29 種動作。全物種初查仍有風格、比例與動態問題。
- [畫面及實測](remaster/README.md)。新增獨立回歸 45 項通過，交通 phase57–59 重驗合計 65 項通過，phase55 重驗 224 項通過。Godot 4.7.2 Compatibility 原生軟體渲染，單執行緒 Web PCK 18,124,996 bytes。未發布，未驗 iPhone。

## 2026-12-18｜Phase 33 V1.6 園區交通（候選）
- 四種實際交通建造及營運、各自模型、車站、遊客搭乘與觀景、財務、員工維修、存檔，第20門園長學院。
- 58套8238 PASS；六劇情重驗通過、真實V1.5存檔重載、四線園區六日營運。Godot 4.7.2 單執行緒 Web 匯出及PCK個別測試通過；待完整Web觸控與正式發布查核。[驗收](PHASE33_VERIFICATION.md)。

## 2026-12-18｜Phase 32 V1.5 自由建築、立體園區、地形與藍圖（已正式發布）
- 建造→自由建造：曲/斜道路、立體通行/觀景、地形、32模組、六預設藍圖、玩家裝飾群組、原子支付與撤銷。115種及既有營運兼容，第19門進階建造選修。
- 最終55套8174 PASS／0 FAIL／0 SCRIPT ERROR（+48）、六劇情金牌、真實V1.4舊檔12 PASS，三實際園區營運及WebGL2畫面；正式PCK272 PASS與三園區營運重驗。程式 main 7fcc50e；Pages 50135178942 SUCCESS、CI 50135178917 SUCCESS／8174 PASS；正式PCK 18,307,736 bytes，SHA256 4435cd050bae9373995904af047d0b11b8420891f8e9e8cc3d951b8596fe39f5 與HTML/版本一致，正式下載資產直橫向實際道路付費及撤銷。iPhone實機未驗。 [驗收](PHASE32_VERIFICATION.md)。

## 2026-12-18｜Phase 31 V1.4 動物行為、骨架動畫與生態生命感（已正式發布）
- 15 種既有真實骨架新增 48 個原創曲線衍生手勢、115 種共用步速/平滑轉場、16 種模型蒙皮比例與貼地修正；既有生態狀態觸發、跟隨、實際行為紀錄、觀察室預覽。存檔、經營、物種及容量不變。
- 54 套 8124 PASS／0 FAIL／0 SCRIPT ERROR、六劇情金牌安全、Godot import/smoke/Web export/獨立PCK 222 PASS。 [驗收、對照圖影片及效能數據](PHASE31_VERIFICATION.md)。
- 使用者結束額外美術精修；僅修正手機3D觀察室「專屬動作」選單直接可點（原長工具列尾端不易觸達）。同種子28日淨利3435→3733、四季獲利、期末福利84.78/78.40、零病／欠款／閉園，三自然壽終；兩真實V1.3存檔各12 PASS及Web同源續玩。最終54套8126 PASS／0 FAIL／0 SCRIPT ERROR，PCK372 PASS、直橫向Chromium WebGL2實際觸控；程式 main 488e194，Pages 50124680394 SUCCESS／CI 50124680528 SUCCESS／8126 PASS，正式PCK SHA256 f9390cd66b5c432cb32726d4d0286d2970c22a1a6de2c41fa11f9ae84f8c7790（18,234,936 bytes）與HTML版本一致、獨立372 PASS及正式下載Web直橫向重驗。見驗收報告。剩餘全身專屬動畫/IK/個別模型/進階行為列後續美術清單，iPhone實機待驗，不提前Phase32。

## 2026-12-17｜Phase 30 V1.3 季節、氣候與動態環境系統
- 新園教學後啟用、舊園自主啟用、劇情保持；四季/晝夜/天氣、預報、115種適應及實際環控、付費設備與維修、園區環境、遊客、財務、熱圖、18門學院課。無新增物種或容量。
- 53套7902 PASS、Godot import/smoke/Web匯出、獨立 PCK 148 PASS；六劇情金牌，原生/Chromium實際直橫向。大型28日 +3435，四季+1306/+808/+722/+599，末日福利83.83/76.80、零患病/債務，三隻核對自然壽終。保留中途患病與三日虧損。
- [驗收及遊戲截圖](PHASE30_VERIFICATION.md)。已發布：程式 main a5dcfdf；Pages 50083988624 SUCCESS，CI 50083988647 SUCCESS／7902 PASS，正式 PCK 18,205,484 bytes、SHA256/HTML/版本檔一致、獨立148 PASS，正式下載資產 WebGL2 觸控重驗。iPhone實機未驗。

## 2026-12-16｜Phase 29 V1.2 園長生涯與經營劇情模式
- 首頁新增六個真實不同的場景與18階段獎牌、獨立存檔/續玩/重玩、最佳獎牌收藏、學院推薦；保留原挑戰、115種及既有教學。
- 六場均取得金牌；52套7739 PASS（+70），Godot import、smoke、Web匯出、PCK 70 PASS。實際3D場景與兩種手機尺寸原生模擬觸控。修復海洋實際不可達廢棄物、設備錯派及休息缺口。
- [驗收數據與實際畫面](PHASE29_VERIFICATION.md)。程式 main `92140e1`，Pages 49830960620 SUCCESS，正式下載PCK SHA256/HTML/版本檔一致；70 PASS。CI 49830960580 SUCCESS（7739 PASS／0 FAIL／0 SCRIPT ERROR）。與 V1.1.1 同種子及配置14日營運逐日相同（+2468，後七日+1161，福利84.19/74.55，末日零患病/死亡），另一配置+1880但曾虧損及患病。雲端Chrome缺WebGL2，Web實際操作與iPhone真機未驗。

## 2026-12-16｜Phase 28.1 V1.1.1 沉浸式新手教學與漸進式經營引導
- 五章17個真實完成條件、微操作/高亮/詳細進度、情境課與17門園長學院選修（管理/教學詳情入口）、每園區獨立保存；保留所有經營功能、115種、存檔及一次補助。主要 `ParkTutorial.gd`、`ParkGuide.gd`、`ParkAcademy.gd`、各既有UI操作事件。
- 51套7669 PASS／0 FAIL，Godot import、smoke、Web export、獨立PCK 133 PASS；同種子14日營運逐日相同（淨利+2468，後七日+1161）。Chromium WebGL2 932×430/390×844 觸控由新園至第二章、園長學院實際員工課；iPhone 實機未驗。正式程式 main 407e57e、CI run 49781565027 SUCCESS（原始遠端日誌 7669 PASS／0 FAIL/ERROR）、Pages run 49781565025 SUCCESS；正式 PCK SHA256 a33f33eb684144b33189d59cbba785e33621bf2a6c059d2883b3c049195a07be／16505476 bytes，獨立133 PASS，官方下載Web觸控重驗。
- [完整驗收與實際截圖](PHASE28_1_VERIFICATION.md)。

## 2026-12-16｜Phase 28 V1.1 熱帶雨林與兩棲爬蟲館
- RC2 main b824164 基準；新增10種（115總數）、四類展示箱、玻璃場館與環控、實際道路觀景、四職業照護與付費營運；保留既有存檔及容量。
- 50套7536項通過，Godot import/smoke/Web export、獨立PCK 188項；十四日原配置 +2468、後七日 +1161，與RC2相同。
- 本機Chromium WebGL2觸控匯入園區並進入／拖曳；待正式部署核對及iPhone實機。
- [完整驗收](PHASE28_VERIFICATION.md)。

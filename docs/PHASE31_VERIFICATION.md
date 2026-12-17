# Phase 31｜V1.4 動物行為、骨架動畫與生態生命感（候選驗收與正式發布）
台灣日期 2026-12-18；基準 main c955d40（Phase 30 程式 a5dcfdf，正式 V1.3）。本分支不提前啟動 Phase 32。

## 玩家入口
- 園區選取活體動物 → 觀察／跟隨，可看當前狀態及最近 8 筆實際播放的行為（記憶體內，讀檔重建，不改存檔結構）。
- 動物圖鑑 → 選取代表物種 → 3D 觀察室 → 動作預覽；新增的獨立骨架曲線各有來源標籤，不替既有動畫改名冒充。
- 核心 ParkAnimalExpression.gd / ParkAnimalActionData.gd / ParkAnimalMotion.gd；原 115 物種、教學、氣候、職業、經營及存檔均保留。

## 模型、動作與行為
- 115 物種實際實例化並檢查骨架及各標準動畫非空；尚非 115 種逐個全身逐格視覺檢查。原 GLB 未替換。
- Blender 4.3.2 讀取 15 個既有真實骨架，依骨骼編寫多關節手勢曲線、輸出 sidecar；Godot 疊至既有 idle/swim 並依骨骼 rest 軸重新計算旋轉。新增 48 個帶新原創骨架曲線的衍生手勢（不是 48 個完全從零製作的完整全身動作）。骨骼姿勢確實與基底不同且隨時間改變。
- 代表：capybara、lion、tiger、elephant、wolf、fox、giraffe、koala、rockhopper（跳岩企鵝）、nile_crocodile、blacktip_reef_shark、trex、raptor、triceratops、brachiosaurus。
- runtime 來源標籤統計（每物種註冊項，非獨立原始 GLB 動作數）：native 868，derived/variant 371，原有 authored/procedural 100，Phase 31 authored_gesture 48，其他 96；其他來源未歸類，不虛報原生。
- 相容共用切換、步速對應真實位移、走跑相位延續，遠景沿用原視覺預算，固定 48 項共享快取；不停止低畫質生態。既有群體與育幼、求偶、覓食、豐容、警戒、領域、氣候和水下巡遊依其狀態選擇適用手勢；生存需求、逃脫等阻斷非必要手勢。不增加混養傷害、死亡或管理操作。
- 16 種含 tiger/elephant/raptor/trex/triceratops 等原有 GLB 蒙皮 AABB 和靜態 mesh AABB 不符；使用原動畫蒙皮頂點計算貼地與比例修正（ParkModelFit.gd、Habitat.gd）。不是替換模型。
- 獅、虎、象小幅成年雌雄比例差異；原幼獸成長比例保留，並無新幼獸專用模型。

## 實際渲染證據
- [15 種前／後對照圖](phase31/gesture-comparison.jpg)：同場景、相機與光線，左為既有基底動作、右為新骨架曲線。
- [30 秒前／後動作對照影片](phase31/gesture-comparison.mp4)：240 張真實 Godot Compatibility 畫面，8fps 取樣、統一比較相位，並非每個動作的實時完整播放或 iPhone 影片。
- [修正前模型診斷](phase31/pre-fit-diagnostic.jpg)：未校正的縮小、浮空或偏大外觀。校正後對照圖可見改善。工具 tools/visual_phase31.gd、tools/audit_phase31_fit.gd；原生軟體 GPU 渲染，未用生成圖片。
- 圖鑑預覽在真實 Park 場景呼叫原有觀察室入口，候選測試確認播放所選新骨架動作；後續正式發布驗收見下方。

## 初次候選回歸、匯出與經營
- Godot 4.7.2 import、headless smoke、Web release export：通過；完整 54 套 8124 PASS／0 FAIL／0 SCRIPT ERROR（7902 + 222）。最終獨立匯出 PCK 執行 Phase55 222 PASS。
- 6 劇情 gold 驗證皆 medal=3 / safe=true（沿用既有真實可達經營測試）。
- [回歸](phase31/regression.txt)、[生涯金牌](phase31/career-gold.txt)、[效能](phase31/benchmark.txt)。
- Web PCK 18,273,288 bytes，SHA256 0048fbac41fb4a5600e2440aedc02747eae55947b849e0b3fdc6fbe20dbe40a9。不是正式 Pages PCK。
- 24／48／80 動物同種子混合配置、固定 30Hz 模擬、Godot headless 240 個步進樣本，記錄模擬步進 ms 以及 Godot static memory；非 FPS／實機記憶體，亦非渲染效能。測量原始數據保留於 benchmark.txt，既有容量未提高。

## 後續美術／實機最佳化清單（不阻擋 V1.4）
- 48 為原創手勢曲線疊加，未完成完整翻滾、抓癢、各物種全身睡眠/育幼等新專屬動畫與足部鎖定/IK；其餘 100 種僅共用架構，尚無逐個實際渲染品質證據。
- 深化現有真實交互的可見表現，但尚未交付完整獨立的追蹤捕獵、專屬親代姿態或每物種專用互動鏈；經營機制不變。行為紀錄非跨存檔。
- iPhone Safari 真機 FPS、記憶體、觸控、耗電仍待實機；下方 Chromium WebGL2 為模擬觸控，不是 iPhone 真機。
- 初次並行負載量測 80 隻 P95 24.418→30.606 ms；最終逐次隔離重測結果 24/48/80 隻 P95 5.103→5.129、12.187→12.101、20.776→17.809 ms；中位數分別 2.675→2.768、6.254→6.762、11.433→12.215 ms，記憶體增加約 0.94 MB。尾延遲波動未能證明高容量退化，但未宣稱全面效能提升，仍須實際渲染及正式容量量測。
- 2026-12-18 使用者明確結束 Phase 31 額外美術精修；上述進階動畫、IK、個別模型及更深行為移至後續美術最佳化清單，不擴張本階段、不提前 Phase32。保留48個原創曲線衍生手勢及16種原模型校正。

## 2026-12-18｜正式發布門檻補驗（使用者縮減額外美術範圍）
- 基準候選 `447bff5`，程式原完整 54 套 8124 PASS；不新增物種、骨架、美術、行為或經濟系統。本次唯一發布阻礙修正：手機尺寸下新動作原排列於長工具列尾端，改成工具列起始處可點擊的「專屬動作」選單（只顯示有新動作之物種）。初試額外一列壓縮小螢幕，Phase16/18/27 驗收抓到既有版面回歸；已撤回該方式、改為同高度選單，三套受影響測試重驗通過。Phase55 真實選單觸發、無動作物種隱藏各一項新斷言，保留原預覽驗證。
- 28 日同配置同種子，V1.3／V1.4 候選兩版各重新從零執行既有 tools/finance_phase30.gd，皆 exit 0、帳目相符、無欠款/閉園/期末患病。淨利 3435→3733（+298，+8.68%），現金 6574→10009／10307；四季獲利 1306/808/722/599→1306/1093/763/571，虧損日 3→0，期末福利平均/最低 83.83/76.80→84.78/78.40，每日平均福利最低 78.54→79.84。三隻自然壽終均核對生命歷程；中途疾病保留（單日最高 6→5），不保證所有配置必然獲利，未調整任何經濟平衡參數。前9日逐日一致，之後正常模擬行為分歧。最終僅改觀察室 UI，不影響已完成的營運比較。[V1.3 原始數據](phase31/release/finance-base.json)、[V1.4 原始數據](phase31/release/finance-candidate.json)。
- 兩個真實 V1.3 存檔（瀏覽器付費食槽/補料的2隻水豚、28日/25動物大型園區）各12 PASS（現金、帳本、存貨、族譜、員工、經濟、氣候 RNG、建造和續玩保存）；原始存檔未修改。前者 Chromium 同源 IndexedDB 實際 V1.3→V1.4 建園、存檔、重新載入、補料，原 slot ID 不變。現金696／飼料3／帳本[8,0,60,12]→續玩後696／4／[20,0,60,24]，遊戲鐘6.97→17.97秒。[小園存檔](phase31/release/save-web.txt)、[大型園](phase31/release/save-large.txt)、[檢查腳本](phase31/release/save-check.gd.txt)。
- 最終 54 套 8126 PASS／0 FAIL／0 SCRIPT ERROR（原8124＋2觸控入口回歸；Phase55 224 PASS），Godot 4.7.2 import、smoke、Web export 皆通過。獨立 Web PCK Phase54 148＋Phase55 224 共372 PASS。候選 PCK SHA256 e233c42e4502624da9f9b03301e0b0fb90e5e338ffe301afdc2019a0e610d56d，18,298,948 bytes；正式資產需部署後另核對。[完整回歸](phase31/release/regression.txt)。
- 實際 Chromium 159 WebGL2（Chrome for Testing，SwiftShader，手機尺寸觸控模擬，非 iPhone 真機）同源從V1.3建園/付費建食槽與補料→V1.4同一存檔續玩→最終候選動物→百科→專屬動作選單。在932×430 橫向點選嗅聞、390×844 直向點選理毛，兩者畫面標示原創骨架動作；返回園區正常，無瀏覽器腳本錯誤。保留原 UI/容量。證據：[舊版建造補料](phase31/release/web-base-stock.jpg)、[新版同存檔](phase31/release/web-candidate-slots.jpg)、[續玩](phase31/release/web-release-resumed.jpg)、[橫向嗅聞](phase31/release/web-release-sniff-landscape.jpg)、[直向理毛](phase31/release/web-release-groom-portrait.jpg)、[直向返回園區](phase31/release/web-release-portrait-park.jpg)。
- 本機發布門檻全數通過，依授權合併 main。

## 正式部署結果（V1.4 已發布）
- 程式 main [488e194](https://github.com/Lucypigr/Dinasour-/commit/488e194b949aa6a1e2f72b3aa13ab713c8da59f2)，[Pages run 50124680394](https://github.com/Lucypigr/Dinasour-/actions/runs/50124680394) SUCCESS；[CI run 50124680528](https://github.com/Lucypigr/Dinasour-/actions/runs/50124680528) SUCCESS，原始工作日誌核對8126 PASS／0 FAIL／0實際腳本錯誤（Godot import/startup smoke亦成功）。
- 正式網址 https://lucypigr.github.io/Dinasour-/ 版本檔 V1.4/Phase31，正式 PCK SHA256 f9390cd66b5c432cb32726d4d0286d2970c22a1a6de2c41fa11f9ae84f8c7790、18,234,936 bytes；HTML/config、version.json 與下載 PCK 一致。正式PCK隔離重驗 Phase54 148 PASS＋Phase55 224 PASS，共372 PASS。
- 正式網址原始下載資產（非候選本地編譯資產）由本地 HTTP 供給 Chromium 159 WebGL2/SwiftShader，實際同源續玩、932×430 觸控「嗅聞」及390×844 觸控「理毛」，零瀏覽器腳本錯誤。[正式首頁](phase31/release/web-official-title.jpg)、[正式橫向](phase31/release/web-official-sniff-landscape.jpg)、[正式直向](phase31/release/web-official-groom-portrait.jpg)。瀏覽器模擬不等同iPhone實機。
- Phase31 結束，不啟動 Phase32；剩餘美術與真機量測列後續清單。

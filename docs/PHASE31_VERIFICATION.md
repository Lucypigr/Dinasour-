# Phase 31｜V1.4 動物行為、骨架動畫與生態生命感（候選／未發布）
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
- 圖鑑預覽在真實 Park 場景呼叫原有觀察室入口，測試確認播放所選新骨架動作；未做實際手指事件驗收。

## 回歸、匯出與經營
- Godot 4.7.2 import、headless smoke、Web release export：通過；完整 54 套 8124 PASS／0 FAIL／0 SCRIPT ERROR（7902 + 222）。最終獨立匯出 PCK 執行 Phase55 222 PASS。
- 6 劇情 gold 驗證皆 medal=3 / safe=true（沿用既有真實可達經營測試）。
- [回歸](phase31/regression.txt)、[生涯金牌](phase31/career-gold.txt)、[效能](phase31/benchmark.txt)。
- Web PCK 18,273,288 bytes，SHA256 0048fbac41fb4a5600e2440aedc02747eae55947b849e0b3fdc6fbe20dbe40a9。不是正式 Pages PCK。
- 24／48／80 動物同種子混合配置、固定 30Hz 模擬、Godot headless 240 個步進樣本，記錄模擬步進 ms 以及 Godot static memory；非 FPS／實機記憶體，亦非渲染效能。測量原始數據保留於 benchmark.txt，既有容量未提高。

## 正式發布阻擋與下一步
- 48 為原創手勢曲線疊加，未完成完整翻滾、抓癢、各物種全身睡眠/育幼等新專屬動畫與足部鎖定/IK；其餘 100 種僅共用架構，尚無逐個實際渲染品質證據。
- 深化現有真實交互的可見表現，但尚未交付完整獨立的追蹤捕獵、專屬親代姿態或每物種專用互動鏈；經營機制不變。行為紀錄非跨存檔。
- 未完成正式 WebGL2 互動與手機觸控／iPhone Safari 量測；本機瀏覽器無可用執行檔，下載受限。實際原生渲染及 PCK 不能代替 Web 或實機。
- 初次並行負載量測 80 隻 P95 24.418→30.606 ms；最終逐次隔離重測結果 24/48/80 隻 P95 5.103→5.129、12.187→12.101、20.776→17.809 ms；中位數分別 2.675→2.768、6.254→6.762、11.433→12.215 ms，記憶體增加約 0.94 MB。尾延遲波動未能證明高容量退化，但未宣稱全面效能提升，仍須實際渲染及正式容量量測。
- 候選分支保存程式及驗收證據；不合併 main、不觸發正式 Pages，保留 V1.3。下一步僅 Phase 31 補齊上述品質／互動／效能門檻，再發布。

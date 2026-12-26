# 草原動物與物種交易所

2026-12-26，Godot 4.7.2 Compatibility，Mesa llvmpipe。開發分支，仍需實景複驗。

[原生動作並排影片](compare.mp4) · [預覽](preview.png) · [四種動作高度](bounds.csv) · [休息複驗](rest.csv)

左側是 da4dbda，右側使用重建後的模型。每個物種以同鏡位、光照、大小及地面透過 Habitat 建立。依序為獅子、長頸鹿、斑馬，起點 0、6.875、13.75 秒。每段依序待機、走路、進食、休息、跑步。每個動作取 12 個相位，按原始動作長度轉成 24 fps，合計 495 格，並非每格獨立取樣。影片為引擎內固定位置的骨架動作，不能證明移動時與地面的相對速度。

|物種|實作及樣本檢視|保留的問題|
|---|---|---|
|獅子|多層鬃毛、鼻吻和腳趾、屈肘與尾部擺動。修正進食尾尖穿地。|側面鬃毛分束過於規整，需再查近看與草地色差。|
|長頸鹿|頸肩比例、角與耳、網狀斑紋、長腿折疊。修正休息關節和尾尖。|取食時前蹄外張、真實食物高度及轉向仍待調校。|
|斑馬|條紋方向、直立鬃毛、口鼻與蹄部。|腹部紋理銜接與行走接觸仍待調校。走路取樣最大最低點離地 6.2 mm。|

三種都移除舊的固定休息位移及疊加動作，保留其他 46 種既有修正。49 種各 24 幀均在 ±2 mm 內。這是全身最低頂點的檢查，不能代替逐腳掌判定。檢視新舊縮圖、每個物種行走、跑步、進食及休息的四相位連續圖，仍需完整播放與園區驗收。

## 物種交易所

[直向長頸鹿](giraffe390.png) · [橫向獅子](lion844.png)

原生 390×844 與 844×390，測試程式直接選取物種。改用可分配剩餘高度的單欄或雙欄清單、橫向獨立預覽欄、淺金選取框、依目前選取位置捲動。搜尋條件改變後回到第一筆符合的結果。320×640、390×844、720×360、844×390 分別檢查清單水平邊界與選取卡可見性。

## 重現

於兩份工作樹中使用相同版本的拍攝工具，分別匯入。以有顯示器的 Godot 執行拍攝，輸出目錄需分開。

```sh
godot --headless --editor --import
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_species.gd -- /tmp/animals --grounded lion giraffe zebra
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_bounds.gd -- /tmp/savanna.csv lion giraffe zebra
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_bounds.gd -- /tmp/rest.csv --check-rest
godot --headless -s tests/remaster.gd
```

## 步幅與近看

- [步幅輸出](gait.txt) 來自 `godot --headless -s tests/savanna.gd`。對照右後腳在週期 10% 至 32% 的世界座標位移、速度、縮放及實際動畫時長。校正前的 12 例全超過 1 cm，最高 28.96 cm（長頸鹿跑步）。首輪修正仍有兩例超過 1 cm，原因是獅子的性別比例會再縮放骨架。加入第二種性別後，兩種體型、走跑各一，16 例最大殘差 0.73 mm。另檢查兩種性別的鬃毛顯示。只調整播放速率，仍須驗證加減速、轉向、坡道、跨動作混合與其他三肢。
- [雌獅](lioness390.png) 與 [雄獅](lion844.png) 共用骨架及動作，候選個體和入住後都依成年與性別顯示鬃毛。上方影片取樣於鬃毛拆成獨立節點前。
- 使用隔離的 XDG_DATA_HOME 與 `godot --audio-driver Dummy -s tools/remaster_field.gd -- /tmp/field`。每次以 2,000 測試資金建立獨立存檔，透過市場方法快建、購買、扣款、選取、近看、存檔再重載，比對 UID、物種、餘額及可用棲地。此測試直接呼叫遊戲方法，觸控另驗。
- 兩欄都使用新模型與相同的 844×390 視窗。左欄是原有自動取景，右欄依體型、視窗比例及圍欄內可見距離重新取景。玩家仍可旋轉、縮放。角度有意改動，同鏡位模型比較見頁首影片。

|物種|原取景|調整後|
|---|---|---|
|獅子|![原取景](before/lion.png)|![新取景](after/lion.png)|
|長頸鹿|![原取景](before/giraffe.png)|![新取景](after/giraffe.png)|
|斑馬|![原取景](before/zebra.png)|![新取景](after/zebra.png)|

初始鏡位已能看到頭和四肢，出生位置與圍欄仍接近。其他體型、非矩形棲地、移動中遮擋與手機安全區待測。可用 `sh tools/remaster_savanna_film.sh /tmp/old /tmp/new` 合成兩份 --grounded 取樣。

## 測試範圍

- Godot 4.7.2 headless。改市場期間 phase10、29、31、32 各 132、619、345、627 項通過，較早的市場版本跑過 phase57–59 共 65 項。拆分鬃毛和調整步幅後 savanna、remaster、phase55、11、18 分別通過 18、117、224、128、432 項。調整初始鏡位後 phase18、01、16、26 分別通過 432、17、73、71 項。各列測試退出碼 0，未偵測失敗。上述是開發階段局部回歸，版本有差異，不加總為整版成績。
- 本機單執行緒 Web 匯出，以 Chromium SwiftShader、Playwright 觸控及文字輸入驗證 [市場](market.png) → [輸入 giraffe](find_giraffe.png) → [選取](preview_giraffe.png) → [橫向保留選取](market_landscape.png) → [返回園區](market_return.png)。腳本為 `python tools/remaster_web.py 8165 /tmp/shots --market`，由 localhost 提供匯出目錄。第一次試跑返回點位偏右，修正為 (506,344) 後重跑並核對畫面。這是改初始近看鏡位前的市場建置，尚無 iPhone 實機證據。
- 乾淨匯入後加入取景修正及場景測試，重新匯出 Web。該次 index.pck 20,154,548 bytes，SHA-256 `96b9def9db2964c1dff3d69ba3403afd8499034bcd8a36aa6892b76bfdcc8895`。使用 `godot --headless --main-pack /tmp/web16/index.pck --script res://tools/remaster_field.gd -- /tmp/check` 驗證 [三種市場購買與重載](reload.txt)，僅代表該本機匯出。原生渲染亦通過相同流程。尚未發布。

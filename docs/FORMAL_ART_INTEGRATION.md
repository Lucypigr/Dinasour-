# Phase 24.2.2｜正式素材整合清單

來源逐件、授權、作者、下載、SHA256、三角面與材質數等見 [manifest](../tools/formal_art_manifest.json)。本檔記錄實際接線而非下載數。

| 類別 | 使用來源／專案路徑 | 實際場景／功能 | 新舊同鏡頭截圖 |
|---|---|---|---|
| 大門與售票 | Survival Kit open timber roof + Building Kit column/border、Suburban ticket、Furniture kitchenBar | ParkLandscape.gd / ParkArchitecture.gd 入口 | 01,02 |
| 飲食商店、廁所與休憩 | Suburban building-type-a/b/d/g/p、Furniture tableRound/coffeeMachine/toilet/pottedPlant/bench、Survival roof | ParkGuests.gd 施工服務建築 | 25 |
| 飼養、員工、維修、清潔、研究、孵化、獸醫 | Suburban j/s/n/q/h/m/u、Furniture computerScreen、Survival box-open/workbench、Roads dumpster | ParkStaff/ParkResearch/ParkCrisis；原占地和入口 | 08,09,25 |
| 園外入口道路、停車 | City Kit Roads road-straight/road-side/tile-low | ParkLandscape 入口固定格 | 01,02,03 |
| 園內道路 | Poly Haven cobblestone、wood planks、gravel、concrete | ParkConstructionView 依原格/道路ID合批 | 03,25 |
| 圍欄 | Platformer fence-low-straight、Nature fence/gate、Roads construction-fence、Survival fortified/metal-wall、Building column | ParkConstructionView 碰撞與門開關不變；透明玻璃保留原玻璃面 | 06,07,26 |
| 施工地表 | Poly Haven 7種草、泥、雨林、沙、岩、雪及落葉 | Habitat / ParkTerrain / ParkHabitatArt 高度、刷子、存檔、百科 | 05–07,26–30 |
| 園內植被、岩石、公共裝飾、豐容 | Nature/既有 Nature Kit world/、Platformer crate/ladder/flag、Furniture bench/lamp、Survival canvas/box、Survival structure-roof | ParkFormalArt.PROPS、ParkSceneryModels、ParkHabitatArt、ParkGuests | 26,27 |
| UI | Adventure/UI Pack panel/buttons/checkbox/progress/slider/scrollbar/nav arrows，正式建築縮圖及共享實時造景縮圖 | ParkTheme、ParkUI、福利條；主 HUD、施工、棲地、市場、百科、個體、員工、遊客、財務、研究、教學、挑戰、設定 | 10–13,15–24,27,28 |

實際 Godot 圖形驗收：已完成，並人工比對 [第二輪CI的新版／舊版各30張截圖、渲染log與metrics.json](https://github.com/Lucypigr/Dinasour-/actions/runs/49210855071#artifacts)。前表數字對應截圖檔名。

- Godot 4.7.2 import、smoke 與全34套回歸共 3899 PASS（原3690＋新增 phase34 209），Web 真實匯出及隔離 PCK 209 PASS；[實際 Xvfb/Mesa 視覺與 Web 匯出 CI](https://github.com/Lucypigr/Dinasour-/actions/runs/49210855071) 通過，新舊同鏡頭各30張畫面已人工比對（含390×844、844×390 手機配置）。第一輪發現的封閉門型、道路方向、地表與建築色調及 UI 深綠配色均於第二輪修正。全園 draw calls 449→293、primitives 176588→174060、nodes 891→810、靜態記憶體 88251219→87873181 bytes，顯存 21387543→30887187 bytes；橫向建造 draw calls 709→374，服務街 1104→449。CI Web PCK 8028536 bytes（原6322200，+26.99%）；真機 FPS、觸控尚未驗證。60個新增來源模型（22414三角形、88來源材質槽）、11地表／道路貼圖、20 UI 原圖；既有 Nature Kit 園內接線一併驗收。共享 UI 正式圖像全面套用，非逐頁獨立插畫重製；部分特殊功能模型仍保留自製幾何。正式發布：main commit baef87985031f7d6c80d83cdbcb91adabb6912d0；[Godot checks](https://github.com/Lucypigr/Dinasour-/actions/runs/49211296658) 34套回歸成功、[Publish Pond Journal](https://github.com/Lucypigr/Dinasour-/actions/runs/49211296626) build/deploy 成功。正式 HTML/JS/WASM/PCK HTTP 200；實際下載正式 PCK 8,028,792 bytes（+26.99%），SHA256 5dd67adb229307a1ec1e9bd6cd8bdf4cdb03f4b92128271612776e5853a30949；隔離 PCK phase34 209 PASS。

實機 FPS 與觸控安全區驗收不可由軟體圖形環境代替。

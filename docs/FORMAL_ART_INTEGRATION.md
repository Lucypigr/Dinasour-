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
| 園內植被、岩石、公共裝飾、豐容 | Nature/既有 Nature Kit world/、Platformer crate/ladder/flag、Furniture bench/lamp、Survival canvas/box、Building doorway | ParkFormalArt.PROPS、ParkSceneryModels、ParkHabitatArt、ParkGuests | 26,27 |
| UI | Adventure/UI Pack panel/buttons/checkbox/progress/slider/scrollbar/nav arrows，正式建築縮圖及共享實時造景縮圖 | ParkTheme、ParkUI、福利條；主 HUD、施工、棲地、市場、百科、個體、員工、遊客、財務、研究、教學、挑戰、設定 | 10–13,15–24,27,28 |

候選版尚待 Godot 實際畫面檢查與正式發布。實機 FPS 與觸控安全區驗收不可由軟體圖形環境代替。

# 手機直向工具列驗收

基準為 remaster-v2 的 24e837c。Godot 4.7.2，Compatibility。此輪處理園區 HUD 分類與「動物」「經營」子選單。上層速度、定位及設定列仍可左右捲動。未驗 iPhone 實機安全區與瀏覽器工具列收放。

## 重現與修正

1. [先前的直向園區](../capybara/web/inside2.png) 只顯示部分分類，後面的項目需要左右捲動。改為三至四欄圖文按鈕，時間與狀態另起一列。直向「遊客服務」縮寫為「服務」。
2. [初版管理類](early-clipping.png) 右側超出視窗。改為在分類下方展開清單，保留舊有按鈕及其訊號。
3. Web 匯入 Phase 33 示範園區，暫停，點動物。比對 [展開中](transition.png) 和 [展開後](shift.png)。補料消失後分類會重新分配寬度，經營按鈕的中心從約 x=166 移到 x=241，觸控 x=157 或 192 都會 [誤開員工](unexpected-staff.png)。以等寬返回鍵填入原空間，切換後維持各欄中心。補測同一位置與返回補料列。

## 複驗方式

- 隔離 XDG_DATA_HOME，執行 `godot --audio-driver Dummy -s tools/remaster_capture.gd -- /tmp/hud hud`。需要圖形環境，會在匯入的示範園區送出實際觸控事件。
- [自動化結果](tests.txt) 使用 `godot --headless -s tests/名稱.gd`。remaster 覆蓋 320 × 640、390 × 844、430 × 932 各三種字級下的分類邊界，另在 390 × 844 標準字級檢查子選單、分類位置穩定與返回。
- 匯出單執行緒 Web，Chromium SwiftShader、Playwright，執行 `python tools/remaster_web.py 8158 /tmp/v8`。以截圖核對每次操作，腳本完成本身不能視為通過。此次 Web PCK 18,249,108 bytes，SHA-256 `bb3f9dd8ca86fe46fd841ead28614130ae50a7005268c944811972cf5092c62e`。

## 原生引擎畫面

|尺寸|標準|特大型|
|---|---|---|
|320 × 640|[標準](grid-320-0.png)|[特大型](grid-320-2.png)|
|390 × 844|[標準](grid-390-0.png)|[特大型](grid-390-2.png)|
|844 × 390|[標準](grid-844-0.png)|[特大型](grid-844-2.png)|

[動物](animal.png) → [經營](manage.png)。直向小螢幕特大字時可視園區較小。此輪只處理下排分類與子選單，速度列仍可捲動，窄螢幕有少量下一鍵的邊緣可見。

## Web 複驗

[進園](web/inside2.png) → [動物](web/animal.png) → [等待展開](web/animal_settled.png) → [經營](web/manage.png) → [開啟建造](web/construction2.png) → [轉橫向](web/construction3.png) → [開啟交通](web/transport2.png) → [票價從 1 改 2](web/fare2.png) → [返回園區](web/return2.png)。只開啟建造工具，尚未在此次測試放置新建物。這輪未測 iPhone Safari。

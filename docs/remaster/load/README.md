# 最高容量園區的模擬時間

2026-12-26，Godot 4.7.2 stable ed1daf0bf，Linux headless。以 f75fd0d 為基準，分三輪各跑三次，每次使用獨立資料目錄。測試依序執行，雲端 CPU 負載可能變動。[各次時間與狀態摘要](samples.csv)

|階段|P50 毫秒|P95 毫秒|各次峰值的中位數，毫秒|
|---|---:|---:|---:|
|f75fd0d|30.282|70.790|146.015|
|魚群搜尋與樹棲判斷|29.325|77.874|123.624|
|再略過已滿足需求的設施搜尋|26.374|69.791|115.334|

表格取三次各自分位數的中位數。最終三次 P50 均低於基準三次。P95 區間仍重疊，第一輪修改更曾出現 208.077 毫秒尖峰，尚無穩定改善長幀的證據。這是 CPU 單步資料，不能換算為 Safari 幀率。之前 Phase 46 的取樣長度和亂數條件不同，未納入表格。

## 重跑

在專案根目錄使用以下命令。比對基準時將同一份工具複製到獨立的 f75fd0d 工作樹。中間階段只套用 ParkAquarium.gd 和 ParkArboreal.gd 的變更。

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tools/remaster_load.gd
```

種子 8483。ParkStressScenario 第 2 級，80 隻動物、120 位遊客、32 名員工。每次呼叫 simulate(0.1)，前 20 步暖機，後 160 步排序取第 80、152、160 筆。計時排除摘要與輸出。每 20 步記錄現金、飢餓、動物行為及三類角色位置，九次在九個檢查點的摘要皆相符。摘要無法比對所有欄位、步間差異或長期演化。

沿用配偶優先、群游依原順序尋找同槽同種較小 ID 的規則。查詢樹棲與群居屬性時共用園區既有物種資料。找新照護目標時沿用 ParkAnimalBrain 門檻，持續中的照護另依 valid_goal 檢查。未變更容量、更新頻率或存檔。

## 回歸

初跑 Phase 14 失敗一項，舊版按池塘子節點數檢查岸邊。e30503b 已將石塊和植被併入 PondEdge，現改驗岸邊三角形、高度、兩套材質、水面及遮蔽棚屋頂，重跑通過。下列採各套最後一次結果，合計 2083 項。各套以獨立 XDG_DATA_HOME 執行 godot --headless -s tests/套件名.gd。

```text
phase05 rc=0 pass=33 errors=0
phase14 rc=0 pass=34 errors=0
phase18 rc=0 pass=432 errors=0
phase22 rc=0 pass=268 errors=0
phase31 rc=0 pass=345 errors=0
phase32 rc=0 pass=627 errors=0
phase43 rc=0 pass=54 errors=0
phase44 rc=0 pass=43 errors=0
phase46 rc=0 pass=58 errors=0
phase58 rc=0 pass=44 errors=0
remaster rc=0 pass=145 errors=0
```

匯入、啟動 120 幀和單執行緒 Web 匯出成功。尚未驗證本版瀏覽器、iPhone 或全遊戲回歸，維持開發分支。

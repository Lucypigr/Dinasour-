# 水豚池、濕地與海底隧道

2026-12-26 台灣時間。從首頁看池塘，或在園區「建造 → 更多 → 水族館」興建水槽與隧道。上圖為 dea633b，下圖為這次開發版。兩者都含先前的植被、圍欄與人物改動。下表記錄整幀 draw calls，不能推論手機幀率。

| 同鏡頭實機渲染（Linux 軟體繪圖） | 前 | 後 |
|---|---:|---:|
| [水豚池](pond.jpg) |95|59|
| [岸邊近景](bank.jpg) |95|59|
| [降雨](rain.jpg) · [上下同步短片](rain.mp4) |96|60|
| [傍晚](evening.jpg) |96|60|
| [濕地](marsh.jpg) |85|75|
| [水族館俯瞰](reef.jpg) |61|74|
| [入口](entry.jpg) |54|67|
| [隧道內](tunnel.jpg) |126|144|

池岸以同一圈輪廓接合土坡、水面和岸石。岸草、睡蓮與石群批次繪製。水面用世界座標連續計算波紋、視角高光與雨滴，避免每格重置和額外反射相機。濕地按鄰格建立外岸，保留原本水深判定。海底觀察加入玻璃拱肋、扶手、木棧道、砂底焦散和水下霧色。行走層與存檔沿用舊制，視覺高度分開計算。雨雪改用透明薄片，隧道內隱藏降水。

## 重現

Godot 4.7.2 Compatibility，Mesa llvmpipe，960 × 480。兩版均使用本次 tools/remaster_water.gd，種子 470。測試給予沙盒資金，經建造與購買函式建立水槽、隧道及藍倒吊，隱藏 UI 並固定時段。短片取 36 幀，每幀推進 1/24 秒，抽查四個時間點。影片編碼速率不代表即時 FPS。

```sh
godot --headless --editor --import
XDG_DATA_HOME=/tmp/shore-save godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_water.gd -- /tmp/shore
XDG_DATA_HOME=/tmp/rain-save godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_water.gd -- /tmp/rain film
XDG_DATA_HOME=/tmp/shore-test godot --headless -s tests/shore.gd
```

## Web 操作與限制

Chromium SwiftShader 觸控模擬，tools/remaster_web.py 加 --people。依序檢查[首頁](webfinaltitle.png)、[直向到站](arrival.png)、[橫向入口](wide_gate.png)、[直向選金屬網](mesh.png)、[轉橫後保留選擇](construction3.png)、[小火車票價 1](transport2.png)、[調至 2](fare2.png)、[返回](return2.png)。390 × 844 與 844 × 390。此回放使用最後一次降水粒子修改前的 Web 包。修改後重新匯入、單執行緒 Web release 匯出與 headless 啟動 120 幀成功。雨天與隧道畫面在原生版核對。

初版濕地有浮空轉角，已補接岸坡。初次鳥園測試因 ParkShore 變數重名無法編譯，修正後重跑。濕地外緣仍偏方，隧道拱架增加繪製成本。待查混合水深、多層玻璃、魚群、設備差異、長時間天候切換與 iPhone Safari 實機。未做全版發布驗收。

## 重跑 12 套共 1253 項通過

使用獨立 XDG_DATA_HOME，godot --headless -s tests/套名.gd。pass 為 PASS 行數，errors 統計 FAIL、ERROR 與 SCRIPT ERROR。

```text
shore rc=0 pass=45 errors=0
phase54 rc=0 pass=148 errors=0
phase43 rc=0 pass=54 errors=0
phase35 rc=0 pass=514 errors=0
phase38 rc=0 pass=60 errors=0
phase44 rc=0 pass=40 errors=0
phase53 rc=0 pass=70 errors=0
people rc=0 pass=70 errors=0
phase58 rc=0 pass=44 errors=0
phase56 rc=0 pass=48 errors=0
enclosure rc=0 pass=43 errors=0
remaster rc=0 pass=117 errors=0
```

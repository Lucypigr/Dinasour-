# 《池畔手記》1.6.4 · 觸控鏡頭與繁體中文字型

[遊玩](https://lucypigr.github.io/Dinasour-/) · [程式 5f6378b](https://github.com/Lucypigr/Dinasour-/commit/5f6378bd93663e1711141ae45286b4d3b59b1d44) · 2026-12-27 台灣時間。由 main 25f9555 接續，保留遊戲數值、存檔、畫質設定與林伯五章。

| 場景 | 單指 | 雙指 | 實際畫面 |
| --- | --- | --- | --- |
| 園區 | 在地面拖曳平移 | 以目前觀賞中心為支點，轉動同時捏合 | [直向園區](park.mp4) |
| 跟拍動物 | 左右環繞，上下改變俯仰角 | 捏合及旋轉，手動角度優先 | [橫向跟拍](animal.mp4) |
| 百科 | 在動物預覽上環繞及俯仰 | 捏合及旋轉 | [橫向百科](book.mp4) |

手勢從場景開始時可以滑過工具列。放開一指後，留下的一指可接著拖曳。轉動手機時，原有手勢會停止，放開手指再開始即可。按鈕仍可單獨旋轉。

## 驗證

Godot 4.7.2、Linux、Compatibility、Mesa llvmpipe。phase63 在真實場景注入觸控事件。園區 390×844，跟拍與百科 844×390。各轉三圈，同時把兩指距離從 92 拉到 108 像素。三組皆量得約 1080°，縮放比 0.851852，最大單步角度誤差小於 0.001°。另測快速 90°、抬指續拖、重新接觸、第三指、取消、跨工具列、施工不誤觸、轉向及手動跟拍。18 項通過。影片取各模式第一圈 24 幀，以每秒 8 幀播放，僅供檢視動作。

新存檔直橫向分別從首頁完成林伯五章，各 73 次點按。最終候選重跑兩方向，包含拖曳、雙指縮放、按鈕轉向、錯誤圍欄復原、照護、結算及一次補助。等待階段加速模擬。這些測試沒有量測 iPhone 實機效能。

## 字型維護

原 10 個內嵌子集合計缺 93 個來源字元。「伯」及另外 90 個字形來自 Noto Sans CJK TC Regular，↻ 與 ▸ 來自 DejaVu Sans。UI 和招牌共用快取。以 phase62 掃描專案根目錄的遊戲 .gd、.tscn 和 .tres，對照 12 個字型實際支援的字元。1,332 個非 ASCII 字元全數覆蓋，含動態訊息的固定片段。另暫加含「龘」的測試檔，確認檢查失敗並指出字元及檔名，移除後通過。玩家自訂名稱可能含未收錄的罕用字。

新增文字後可在 Debian 安裝 fontTools、fonts-noto-cjk 和 fonts-dejavu-core，執行 python3 tools/refresh_ui_font.py 重建補充檔，再重跑檢查。本次採用 fonts-noto-cjk 1:20240730+repack1-1、fonts-dejavu-core 2.37-8。授權見 [素材紀錄](../../ASSET_CREDITS.md)。若新增文字來源目錄，同步擴充檢查及生成器。

```bash
godot --headless -s tests/phase62.gd
XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tests/phase63.gd
XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 20 -s tests/phase63.gd -- /tmp/touch-frames
for size in tall wide; do
  XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tools/mentor_walk.gd -- "/tmp/mentor-$size" "$size"
done
```

## 發布紀錄

- [候選回歸](https://github.com/Lucypigr/Dinasour-/actions/runs/51995987109) 和 [main 回歸](https://github.com/Lucypigr/Dinasour-/actions/runs/51996559210) 各 62 組通過。Godot 匯入、120 幀啟動及單執行緒 Web 匯出完成。
- [Pages 部署](https://github.com/Lucypigr/Dinasour-/actions/runs/51996559161) 使用 5f6378b。核對 [正式版本](https://lucypigr.github.io/Dinasour-/version.json)、首頁標記、部署紀錄與下載封包。45,576,396 bytes，較 1.6.3 增加 67,092 bytes。SHA-256 `b47d6860a4148887962957879ad074ccaf2fa49316531b966c5ccb62d375ecf7`。
- 正式站 Chromium 觸控模擬，SwiftShader。844×390 從首頁新建，確認「林伯」及開場，按「一起去」，單指平移，雙指拉開，再同時放大與旋轉。未按旋轉按鈕就前進至「全園」，轉成 [390×844 直向](portrait.png) 仍保有旋轉後的構圖及教學進度。完整五章在 Godot 驗證。

![正式站林伯開場、平移、捏合及轉動](live.jpg)

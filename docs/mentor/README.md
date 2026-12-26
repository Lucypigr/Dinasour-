# 林伯陪你開園 · 1.6.3

[進入池畔手記](https://lucypigr.github.io/Dinasour-/) → 新建動物園 → 開始遊戲 → 一起去。先在草地上拖曳，再用兩指縮放。林伯會解釋下一步，右邊的按鈕能找到工具。選地點、確認預算和照顧動物仍由你決定。

![林伯在遊戲裡的表情與點頭動作](lin.gif)

- 看不懂時點「詳情」。可以回看上一步、暫停、跳過或進入園長學院。工具列可左右滑動。
- 圍欄沒接好就點「重選」。沒付錢前可取消。缺水先看飲水點能不能到，疾病和逃脫從「危機」處理。「知道了」只收起提醒，問題仍留在園區。
- 重播只重設教學進度。已有園區不會重建或重領開園補助。想從空地開始可另建新園區。

## 驗證紀錄 · 2026-12-27 台灣時間

[程式 86887a7](https://github.com/Lucypigr/Dinasour-/commit/86887a7810baca5885e915bbf9dedeb4fe508aa0) 以 42b6f73 為基準。保留 17 項既有進度條件、五章、園長學院 20 課、遊戲數值與教學存檔 v2。沒有新增外部服務。林伯是 ParkLin.gd 的原創 SVG，依表情快取點陣圖，由 Godot 控制眨眼、點頭和回饋。

![直向開場、查看水豚、施工復原與結業](portrait.jpg)

![橫向道路、水槽、市場和帳本](landscape.jpg)

在 Godot 4.7.2、Linux、Compatibility、Mesa llvmpipe 下，以全新資料目錄各跑直向 390×844、橫向 844×390。從標題進場，觸控拖曳、雙指縮放、點工具和地圖、故意把同一圍欄端點選兩次、確認重選沒扣款，再完成棲地、造景、百科、選購、員工指派及收支查閱。每輪比對 43 次林伯按鈕與高亮框位置，73 次點按，另有拖曳及縮放。等待時用每步 0.1 秒推進園區模擬，驗證真實進食、喝水、休息、員工照護、遊客看見赤狐、福利連續穩定 30 秒及一次補助。未以真機或即時速度量測效能。

```bash
for size in tall wide; do
  XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 20 --script tools/mentor_walk.gd -- "/tmp/lin-$size" "$size"
done
```

無畫面環境可加 --headless 驗流程，略過截圖。另在空白 XDG_DATA_HOME 執行 godot --headless --script tests/phase61.gd。17 項涵蓋預覽、餘額不足、提醒、回顧、跳過與重播。phase26 包括合成舊七步存檔，phase52 驗學院。另以專案舊檔 [四線觀光示範園區](../phase33/demo.pond) 經匯入、儲存、關閉及重載，保留現金 3068、飼料 6、動物 4、已跳過教學及補助 0。

## 發布

- [候選完整回歸](https://github.com/Lucypigr/Dinasour-/actions/runs/51974648738) 與 [main](https://github.com/Lucypigr/Dinasour-/actions/runs/51975319034) 各通過 60 組。Godot 匯入、120 幀啟動及 Web 匯出通過。首輪截圖發現市場對話換行會讓高亮短暫偏移，修正後重新跑兩方向與完整回歸。
- [Pages](https://github.com/Lucypigr/Dinasour-/actions/runs/51975319157) 以 86887a7 發布。已核對 [版本資料](https://lucypigr.github.io/Dinasour-/version.json)、首頁標記、Actions 匯出及下載封包。45,509,304 bytes，SHA-256 `285623cd9b7410cae64f8d5e47fa75992d932076e7d693e32b32cad03f6e0e5b`。
- 正式站使用 Chromium、SwiftShader 與觸控模擬。844×390 新建園區，390×844 按「一起去」，轉回橫向拖曳，提示從「在草地上滑一下」更新到雙指縮放。瀏覽器確認入口與第一段操作，完整五章在 Godot 驗證。未在 iPhone 實機量測流暢度。

![正式站首頁、開場、第一次操作及拖曳後提示](web.jpg)
![正式站直向開始與進園](web-portrait.jpg)

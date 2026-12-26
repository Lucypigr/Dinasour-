# 池畔手記 V1.6.5｜林伯的開園日

[正式遊戲](https://lucypigr.github.io/Dinasour-/) · [程式 f1e699d](https://github.com/Lucypigr/Dinasour-/commit/f1e699d789d4989afbb626e8b436b73f51041d14) · 2026-12-27（台灣）

按「新建動物園」選經營模式，開始遊戲後按「一起去」。拖曳草地，跟著林伯右側的按鈕操作。上方照護或警告可點，詳情可看進階 17 課。舊園區沿用原進度，沙盒不套用開園保護。

## 從第一餐到救援

![直向遊戲實拍，依序為開局、池塘、感染、診療、清掃完成、回園](portrait.jpg)

獸醫中心 80 元，治療 18 元，聘清潔員 22 元。巡診會觸發一例感染並留下排泄物。第 10 秒仍未康復，原診療計時 18 秒。康復後仍要清潔，兩筆清掃完成後清潔度由 36 回到 84，才出現「確認康復」。金額均為遊戲內貨幣。

## 從圍欄到營運

![橫向遊戲實拍，依序為接路、重選、收支、新家設施、市場、正常經營](landscape.jpg)

試走時特意重複點圍欄起點，重選後未扣款。四面圍欄與大門完成後，找付過門票的遊客，聘飼養員、設備料室、打開報表。新棲地有食槽、水槽、休息區和肉，才引導付 50 元買赤狐。回園後確認時間推進、完整選單與 3 隻動物。

## 驗證方式與範圍

- 基準 faf520d 的新園區按「一起去」後不操作，模擬第 60 秒首隻飽足 0，120 秒兩隻生病，180 秒首隻健康 0。新版在開局與患病未處理時各輸入 1,200 秒模擬步長，前者保留 760 元及健康 100，後者維持單例。確認康復後每個新步驟最多先營運 6 秒，跳過或完成後恢復正常。
- Godot 4.7.2 Compatibility、Linux Xvfb、Mesa llvmpipe。使用空白 XDG_DATA_HOME 執行 `godot --audio-driver Dummy --disable-vsync --fixed-fps 20 -s tools/mentor_walk.gd -- /tmp/opening tall`，另用獨立空目錄及 wide 重跑橫向。390×844 與 844×390 各 58 次點按，另有拖曳和雙指手勢。觀察期用遊戲 simulate 推進，操作間控制時間，非真人計時。圖片為引擎畫面拼版。
- phase64 驗證進階課程不給主線進度、病患重載、現金歸零後主動借款、治療、管理警告指定第二隻動物與缺人聘用。phase61 驗證缺水、資金與病患提醒。匯入舊版 docs/phase33/demo.pond 再存讀，保留 3,068 元、6 份飼料、4 隻動物及已跳過教學，未重領補助。
- 未以實體 iPhone 或 Safari 實測，沒有真人 15～20 分鐘完成時間或手機幀率結論。

## 發布核對

[候選測試](https://github.com/Lucypigr/Dinasour-/actions/runs/52004712162) · [main 測試](https://github.com/Lucypigr/Dinasour-/actions/runs/52005484379) · [Pages 部署](https://github.com/Lucypigr/Dinasour-/actions/runs/52005484324) · [正式版本資訊](https://lucypigr.github.io/Dinasour-/version.json)

Pages 使用 f1e699d 的 Godot 4.7.2 Web 匯出。首頁引用 pond-c2c7987d2734，正式站下載 45,612,736 bytes，SHA-256 與部署日誌、首頁及版本檔一致。

```
c2c7987d273469005b8bf1acef9758f22c34b2cc63567cf7185052ffe3c04e7c
```

正式網址以獨立 Chromium、SwiftShader 及觸控模擬開啟，從 V1.6.5 標題新建園區，按「一起去」拖曳草地，提示轉為近側食槽。由橫向切換直向後仍是同一步，現金 760 元，守護暫停。正式站驗至此，完整五項任務的操作證據來自上方 Godot 試走。

![正式站標題、林伯、拖曳前後與直向](pages.jpg)

候選與 main 各執行 63 組，皆成功。兩份工作日誌各有 8,394 行 PASS，未見 FAIL、SKIP 或引擎錯誤。另驗證沙盒與跳過開園的園區各正常推進 12 秒，「更多」可展開員工入口。

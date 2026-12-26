# 池畔手記 1.6.1｜手機介面與園區景觀

比較基準為 remaster-v2 的 b20c7f6。這一批只處理全園與操作體驗，未續作物種模型。

- 首頁依有無存檔顯示主要動作。頂列可暫停、繼續、切換速度、查看全園及旋轉。齒輪分為園區、建造、速度、設定，保留原本入口。下方依建造或管理狀態顯示可用操作。
- [Chromium 直向](mobile.jpg) 390 × 844。觸控從首頁進入「繼續經營」，選檔匯入 docs/phase33/demo.pond，開園後暫停、點建造。[橫向](rotate.jpg) 844 × 390。轉向後點圍欄、返回。Playwright 觸控與 SwiftShader 軟體渲染。正式站 4a8f949 重播完成，無頁面或主控台錯誤。iPhone 真機未測。
- 保留 Godot 4.7.2、Compatibility 及單執行緒 Web。依共同開發架構的遠景替身、批次與混合光照建議，將林帶分區並重用遠景圖集。地表遮蔽隨道路和樹叢重建，改過高度的地面也會更新。自由建造、時間、天候均可變，因此不固定烘焙全園光照。新舊入口共用曲面雨棚，交通站以色帶保留路線識別。

## 新舊對照與操作證據

[園區全景](compare.jpg) · [首頁](home.jpg)（上為 b20c7f6，下為本次改版）。同一座園區的橫向常駐按鈕由 20 個減至 13 個。點頂端速度循環切換，從右上角齒輪找教學、目標和設定。

[直向面板](touch-tall.jpg) · [橫向面板與入口](touch-wide.jpg)。Godot 4.7.2 的 tools/park_walk.gd 以觸控事件驗證兩個方向的工具、設定、建造、員工、動物、財務、管理與研究，共 16 項通過。腳本預載範例存檔並協助捲至按鈕，不涵蓋所有手勢。另以本機 Web 匯出封包測 phase34，257 項通過。

## 同場效能

以 tools/remaster_capture.gd、種子 3333、demo.pond、844 × 390、4 隻動物與 1 位遊客測量。固定每幀模擬 1/30 秒，暖機 10 幀後量 60 幀。Linux Mesa llvmpipe CPU 軟體渲染，各一次。

| 指標 | b20c7f6 | 1.6.1 |
|---|---:|---:|
| 平均 FPS | 3.93 | 3.73 |
| 幀時間 P95（ms） | 461.4 | 440.0 |
| 模擬 P95（ms） | 22.27 | 14.97 |
| 繪圖呼叫 | 490 | 515 |
| Godot 靜態記憶體（MB） | 156.6 | 157.9 |
| 園區首幀（秒） | 6.57 | 10.38 |

新景觀增加繪圖與首幀負擔，平均 FPS 稍降。單次小型園區樣本無法推論大型園區或 iPhone 流暢度。首幀從建立園區場景起算，不包含下載。

## 2026-12-26 正式版

[程式 4a8f949](https://github.com/Lucypigr/Dinasour-/commit/4a8f9493c92b31bb933fe800d52de63f2cc154d9) · [候選檢查](https://github.com/Lucypigr/Dinasour-/actions/runs/51956228570) · [main 檢查](https://github.com/Lucypigr/Dinasour-/actions/runs/51956976536) · [Pages 發布](https://github.com/Lucypigr/Dinasour-/actions/runs/51956976467) · [試玩](https://lucypigr.github.io/Dinasour-/)

- 初次候選在 phase13 停下。診所牆體已合批，原本用獨立節點數推算是否有建築。改驗實際網格可見性、尺寸、招牌、陳設與扣款，保留病患與存檔驗證。修正版候選與 main 兩次 Actions 匯入、啟動及 58 組 phase 全通過，含 115 種名錄、交通、經營與存讀。未繼續動物重製。
- 正式站由 1.5 更新為 1.6.1。下載 45,455,228 位元組 PCK，SHA-256 為 `5d645707149d8e6d41a8576ddd6056f4e428c59829e747c447967d2fbb00ce9a`，與首頁 pond-build 及 [version.json](https://lucypigr.github.io/Dinasour-/version.json) 相同。部署使用 Actions 匯出，與本機測試封包分開核對。

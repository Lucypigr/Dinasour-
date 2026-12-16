# 開發日誌

## 2026-12-16｜Phase 28.1 V1.1.1 沉浸式新手教學與漸進式經營引導
- 五章17個真實完成條件、微操作/高亮/詳細進度、情境課與17門園長學院選修（管理/教學詳情入口）、每園區獨立保存；保留所有經營功能、115種、存檔及一次補助。主要 `ParkTutorial.gd`、`ParkGuide.gd`、`ParkAcademy.gd`、各既有UI操作事件。
- 51套7669 PASS／0 FAIL，Godot import、smoke、Web export、獨立PCK 133 PASS；同種子14日營運逐日相同（淨利+2468，後七日+1161）。Chromium WebGL2 932×430/390×844 觸控由新園至第二章、園長學院實際員工課；iPhone 實機未驗。正式程式 main 407e57e、CI run 49781565027 SUCCESS（原始遠端日誌 7669 PASS／0 FAIL/ERROR）、Pages run 49781565025 SUCCESS；正式 PCK SHA256 a33f33eb684144b33189d59cbba785e33621bf2a6c059d2883b3c049195a07be／16505476 bytes，獨立133 PASS，官方下載Web觸控重驗。
- [完整驗收與實際截圖](PHASE28_1_VERIFICATION.md)。

## 2026-12-16｜Phase 28 V1.1 熱帶雨林與兩棲爬蟲館
- RC2 main b824164 基準；新增10種（115總數）、四類展示箱、玻璃場館與環控、實際道路觀景、四職業照護與付費營運；保留既有存檔及容量。
- 50套7536項通過，Godot import/smoke/Web export、獨立PCK 188項；十四日原配置 +2468、後七日 +1161，與RC2相同。
- 本機Chromium WebGL2觸控匯入園區並進入／拖曳；待正式部署核對及iPhone實機。
- [完整驗收](PHASE28_VERIFICATION.md)。

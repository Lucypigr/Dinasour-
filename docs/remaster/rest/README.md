# 休息動作與地面接觸

[對照影片](compare.mp4) · [八種動物同角度截圖](preview.png) · [24 相位重測](checked.csv) · [回歸](tests.txt)

![八種動物的舊版與修正後高度](preview.png)

左欄使用 0951edc 的動物資產與播放程式，右欄加入本輪調整。8afde70 與 0951edc 的 Habitat.gd、ParkRestMotion.gd、ParkAnimalMotion.gd 和 art/species 沒有差異。兩邊使用同一個工具攝影機、地面和光源。每段休息取 12 個相位，每秒播放 8 張。這是原生引擎的動作檢查場景。白色動物在測試光下偏亮，細節仍須在園區複驗。

依據 [原始取樣](../pose-bounds.csv)，排除海洋與鳥園。休息全段最低值絕對值至少 1 cm、各相位最低點範圍在 2 mm 以內的 49 種，依個別高度換算到骨架根節點座標，調整休息動畫副本的位置軌。保留原始動畫，未調整動物根節點、遊戲速度、行為、成長或地形規則。只校正休息片段，未涵蓋動作混合、相鄰動作或角色的其他位移。

每段重採 24 個相位，合計 1,176 個最低點。以 2 mm 為測試容限，最大偏差 0.3 mm。獅子仍有單點支撐觀感，長頸鹿腿部姿勢與獵豹外觀仍需重製。最低頂點接近地面不能證明身體受力自然。兩種鱷魚、鴨嘴獸、駝鹿與球蟒的最低點會隨相位變動，尚未套用固定偏移。其他動物與動作也未完成美術驗收。

## 複驗

- 以 8afde70 的取樣資料執行 `python tools/remaster_rest_fit.py` 重建偏移表。不要用修正後的數值當原始基準。
- 匯入後在圖形環境執行 `godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_bounds.gd -- /tmp/rest.csv --check-rest`。49 種全數通過，另有 6 組 headless 測試共 826 項通過。
- 使用 `godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_species.gd -- /tmp/poses --floor lion zebra giraffe ostrich polar_bear giant_panda hippo cheetah` 取得畫面。

Godot 4.7.2 匯入及單執行緒 Web 匯出通過。PCK 18,633,136 bytes，SHA-256 `dfbc2a6504278449d2250d71b092e37a36285f9c2264cec1fb3182d874ba5bfc`。先前的瀏覽器觸控證據對應林木版本，未涵蓋這次動畫變更。

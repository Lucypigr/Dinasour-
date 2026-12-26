# 四種鸚鵡與托哥巨嘴鳥｜2026-12-26

由 6e3a894 接續。鳥園屋頂、雙門及鳥類需求維持原值。從動物市場選擇藍黃金剛鸚鵡、緋紅金剛鸚鵡、葵花鳳頭鸚鵡、非洲灰鸚鵡或托哥巨嘴鳥，入住適用的鳥園。這批改動包括眼周裸皮、喙、齒狀羽緣、翅膀兩段關節、鳳頭冠羽、尾羽和步態。五種各有 16 段原創動作。

- [地面動作對照](ground.mp4) 順序為待機、走路、進食及休息。左側引用先前逐種盤點的舊模型，右側重跑同一取景規則，按模型高度自動構圖。
- [空中與巢穴動作對照](wings.mp4) 左側是 6e3a894 模型，右側是這次修訂。依序停棲、起飛、拍翅、滑翔、降落、求偶、築巢。兩片均以 Godot Compatibility 實際蒙皮取樣，每個週期取 12 幀並統一為一秒便於對照。已檢查代表影格，時間經標準化，不能用來判斷正常遊玩節奏。
- [遊戲鳥園](aviary.jpg) 依上述物種順序逐列展示地面、起飛、巡航、降落、停棲。以沙盒資金透過遊戲函式建園、購買和推進模擬。30 張擷取、零腳本失敗。渲染為 Linux Xvfb、Mesa llvmpipe。灰鸚鵡遠景在鋼柱前辨識度低，強光下白羽細節仍不明顯。
- [停棲修訂](perch.jpg) 上排為第一版新模型剛到達，下排為修正平台高度並等候收翼後。舊定位把模型底面當中心，現在將設施包圍盒頂面對齊降落高度，原本的飛行座標不變。此圖包含動作相位差。凹凸表面及所有棲木角度仍待驗證。

## 重現

從專案根目錄執行。需要 NumPy、Pillow、SciPy、FFmpeg 與 Godot 4.7.2。擷取需顯示器與獨立資料目錄。先從更新前工作樹用新版擷取工具輸出 old、old-air，再於本版執行。

```sh
export XDG_DATA_HOME="$(mktemp -d)"
keys="blue_yellow_macaw scarlet_macaw sulphur_cockatoo african_grey toco_toucan"
python tools/remaster_canopy.py
python tests/canopy_skin.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --canopy
godot --headless --editor --import
godot -s tools/remaster_species.gd -- /tmp/new $keys
godot -s tools/remaster_species.gd -- /tmp/new-air --flight $keys
python tools/remaster_canopy_film.py /tmp/old /tmp/old-air /tmp/new /tmp/new-air
POND_VISUAL_DIR=/tmp/aviary POND_SPECIES_FILTER="$(echo "$keys" | tr ' ' ',')" godot -s tools/visual_aviary.gd
```

GLB 檢查讀取逆綁定矩陣和權重，每段 33 個關鍵影格。5 種各驗 6 段，包括滑翔收腳、站立、行走與停棲接地、進食喙尖及休息。只涵蓋模型局部座標，尚未驗證實際地形、混合過場和所有遊戲速度。圖集像素差異僅限三張圖的第 70 至 74 格（從零計）。Godot 原生匯入、120 幀無畫面啟動及單執行緒 Web 匯出成功。鳥園瀏覽器與手機效能待驗。

分批原生回歸 phase36（556）、phase37（481）、phase38（60）、remaster（133）、phase49（37）均退出 0，共 1267 個 PASS。平台修正後另重跑 phase36、phase38，重複執行未重計。Python GLB 測試另 30 項通過。

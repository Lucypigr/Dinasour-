# 史前鳥園的三種翼龍｜2026-12-26

從 9fa7bd0 接續。可在動物百科輸入「無齒翼龍」或 pteranodon 後點「動作 → 滑翔」。實際飼養仍依原研究條件、圍網、門、屋頂高度、飛行空間和棲台規則。翼展沿用遊戲數值 4、5.2、1.65 公尺。色彩、軟組織、步態和行為是美術推測。

## 實際畫面

- [地面 12 秒](ground.mp4) 與 [翼膜 21 秒](wings.mp4) 左為 9fa7bd0，右為重建版。順序為無齒翼龍、風神翼龍、喙嘴翼龍。每段動作在兩版使用相同視角，各 12 個相位重排成一秒，無法用來量測幀率。靜態展示的鏡頭依物種長度與模型高度計算。素材擷取後修正肘部與第四指的節點名稱，動作曲線保持一致。
- [原生鳥園](aviary.jpg) 從左至右為地面、起飛、巡航、降落、棲台。測試以沙盒購買及真實移動程式推進，不含手動操作研究解鎖。[追蹤取景](track.jpg) 上排為早期固定測試距離，喙嘴翼龍在巡航與降落時翼尖出界，下排使用新版遊戲預設距離與展翼補償。
- 第一輪手腕最低約 −0.00848 模型單位，喙嘴翼龍休息時約 −0.02826。調整腕高、尾角和下蹲，手腕與後腳改為對角支撐，步頻依實際速度和體型調整。沒有修改尋路、速度、體力、容量或存檔。

## 複驗

Godot 4.7.2 Compatibility，Linux Mesa llvmpipe。Phase 37 首次有六項失敗，肘與翼端未使用既有骨名，原測試查找骨頭時也報六個索引錯誤。恢復真實關節名稱後重跑 phase37、phase18、phase38、remaster、catalog_layout、phase55、phase49 共七套 1445 項通過。另有 GLB 138 項、百科取景 115 種通過，三張圖集僅改 82–84 格。wing_camera 驗證 36 項，將四種空中動作各八個相位、五個方位的蒙皮頂點投影至 844×390 和 390×844，檢查畫框及縮放、收翼復位。此項不含 HUD 遮擋或連續追蹤的緩動。原生鳥園場景回報零失敗。已匯出單執行緒 Web 並通過原生無畫面啟動 120 幀。

## 重現

需要 Python、NumPy、Pillow、SciPy、FFmpeg 和有顯示環境的 Godot。舊版使用 9fa7bd0，分別將以下 new 和 air 輸出到 old 和 old-air。

```sh
python tools/remaster_pterosaurs.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --pterosaurs
godot -s tools/remaster_catalog_bounds.gd -- /tmp/bounds.gd
# 對照 ParkCatalogBounds.gd 並同步三種地面與展翼取景資料
python tests/canopy_skin.py
godot -s tests/catalog_projection.gd
godot -s tests/wing_camera.gd
set -- pteranodon quetzalcoatlus rhamphorhynchus
godot -s tools/remaster_species.gd -- /tmp/new "$@"
godot -s tools/remaster_species.gd -- /tmp/air --flight "$@"
python tools/remaster_canopy_film.py /tmp/old /tmp/old-air /tmp/new /tmp/air --pterosaurs
XDG_DATA_HOME=$(mktemp -d) POND_VISUAL_DIR=/tmp/aviary POND_SPECIES_FILTER=pteranodon,quetzalcoatlus,rhamphorhynchus godot -s tools/visual_aviary.gd
```

仍需追蹤密集群體、斜坡、翼膜轉場、棲台邊緣、HUD 和 iPhone 實機。此版未發布。

[直向選取與滑翔](portrait.jpg)及[橫向左轉、縮小、返回園區](landscape.jpg) 為單執行緒 Web 在 Chromium SwiftShader 的觸控模擬與鍵盤輸入。匯入 Phase 33 demo.pond 後執行，390×844 切換 844×390。使用 tools/remaster_web.py 的 --pteranodon 選項。首次回放的 zoom 點位為右轉，已修正並重新從首頁測試。第二次點選縮小後，正面翼展在畫面中的寬度確實縮小。孔雀歷史紀錄一併更正，該次僅驗左右旋轉。實機未驗。

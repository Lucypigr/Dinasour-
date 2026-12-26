# 圍欄、步道與建造工具

2026-12-26，開發分支 remaster-v2。進園後按「建造」→「圍欄」，選金屬網後點兩端，再確認價格。每段 12 元，四段共 48 元。施工前可取消。「更多」保留場館、建造工具箱、自由建造、交通運輸、切換材質、主題和新建／升級。大門與拆除直接選取目標。

## 固定鏡頭

每張上半是 dff5860，下半是本次修改。Godot 4.7.2 Compatibility，Linux Mesa llvmpipe，960×480，固定種子 447，停表，隱藏 HUD，匯出 PNG 後上下合併成 JPEG 品質 93。表中是各次截圖所在影格全畫面的 draw calls。數值會受取景、陰影與批次影響，無法推算手機速度。新網格稜角、鋼索及透明面另有頂點與填色成本。

| 位置 | 修改前 | 修改後 |
| --- | ---: | ---: |
| [原圍欄、木製、金屬網](light.jpg) | 93 | 80 |
| [強化鋼、玻璃、混凝土牆](solid.jpg) | 98 | 87 |
| [木欄與螺栓](timber.jpg) | 90 | 77 |
| [關門](closed.jpg) | 97 | 79 |
| [開門](open.jpg) | 97 | 79 |
| [可施工](preview.jpg) | 105 | 88 |
| [餘額不足](blocked.jpg) | 105 | 88 |
| [水豚區入口](starter.jpg) | 74 | 58 |
| [步道材質交界](path.jpg) | 115 | 99 |
| [員工道路轉角](staff.jpg) | 102 | 84 |
| [高架步道](span.jpg) | 72 | 64 |
| [坡道接縫](ramp.jpg) | 68 | 60 |

![圍欄前後](light.jpg)
![高架步道前後](span.jpg)

## 重現

使用隔離的 XDG_DATA_HOME。舊版使用同一個 tools/remaster_edges.gd，保留原遊戲碼。畫面工具需要圖形環境，邏輯測試可用 headless。

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --editor --import
godot --headless -s tests/enclosure.gd
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_edges.gd -- /tmp/fences
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_edges.gd -- /tmp/trails trails
godot --audio-driver Dummy --fixed-fps 6 -s tools/remaster_edges.gd -- /tmp/walk trails crossing
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_build.gd -- /tmp/build-ui
```

建造工具畫面由原生按鈕訊號和施工座標驅動。[預覽](placing.png)與[扣款結果](built.png)顯示現金 160 → 112。受控場景自行給足橋梁預算，未改一般存檔或售價。後續需驗收陡坡轉角、極端地形、夜間與逆光玻璃、遠景網紋、全園記憶體及手機手勢。

## 過橋動態

[上下對照影片](crossing.mp4)由兩次實際引擎畫面垂直合併，沿用上述版本次序。先以建造指令接通步道及高架橋，再用正常路線搜尋和 walk_route 推進單名遊客。每次前進 1/6 秒，兩版均在第 75 張抵達 (-17, 7)，最高 4.5 公尺。每版 720×360，75 張，播放 6 fps。這是固定步長取樣，無法量測即時 FPS。全景取樣可看到上坡、跨越、下坡和落點，扶手會遮住腿部，步態須另以近距離驗收。

## 單執行緒 Web

Godot 4.7.2 匯入及 release Web 匯出成功。以本機 HTTP 提供匯出目錄，執行 `python tools/remaster_web.py 8171 /tmp/web-shots`。Playwright Chromium SwiftShader 觸控模擬，匯入 Phase 33 demo.pond 後檢視截圖。390×844 [建造](construction2.png) → [金屬網，重按圍欄後保留選取](reselect.png) → 844×390 [轉向](construction3.png) → [更多](more.png) → [交通運輸](transport2.png) → [小火車票 1 調至 2](fare2.png) → [返回園區](return2.png)。腳本結束碼 0，未收到 console error 或 pageerror。尚無 iPhone Safari 實測。

本機 headless 各套隔離執行 tests/ 下的 enclosure、phase02、27、24、26、52、56、58、remaster、phase03、34。各有 43、33、294、133、71、133、48、44、117、41、209 項 PASS，各套結束碼 0，未發現 FAIL 或引擎錯誤。包含教學、場館、橋梁通行、交通及舊檔相關案例。仍需最終版完整回歸。

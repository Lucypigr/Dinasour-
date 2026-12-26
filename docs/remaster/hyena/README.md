# 斑鬣狗｜同角度與跑步接地

在動物百科搜尋 hyena，或解鎖後從交易所購入，進入園區追蹤。新模型提高肩部、降低臀部，加寬下顎與口鼻，圓耳、深色背鬃、短尾和斑點依斑鬣狗外形製作。待機、進食、跑步、休息皆有原生動畫。移除舊站姿轉趴臥的二次處理及 0.06950 公尺補償。

[三種姿勢](compare.jpg) 上舊下新，左起待機、進食及趴臥。[動作對照](compare.mp4) 左舊右新，待機、行走、跑步、進食、趴臥各 12 相位，每段正規化為一秒。兩版均為 Godot 4.7.2 Compatibility，同角度、同物種長度，焦點隨模型高度調整。舊模型及影片左側為 [Animundo Hyena](https://animundo.app/animals/hyena/)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)，遊戲內調整比例、動作播放及休息姿態後錄製並排比較。右側模型為《池畔手記》原創。

初版跑步最低點 −13.54 毫米，抬高尾巴後仍是 −13.54 毫米。掃描蒙皮後的頂點並對照綁定姿勢，定位到第 53、54 個相位（從零算起），受影響的是左前腳掌。將前腳跑步相位差由 0.48 調至 0.50，保留步幅與遊戲速度。重測 64 相位，最低點 −1.32 毫米，全週期最高的最低點接近零。仍須檢查其他體型及坡地、混養與夜間表現。

[實際購買及追蹤](tracking.jpg) 使用測試園區開啟市場、快速建造及付費購入，追蹤時隱藏 HUD。保留靠圍欄位置作為無內側乾地時的備援。Linux Xvfb、Mesa llvmpipe 渲染不代表手機效能。

```sh
export XDG_DATA_HOME=$(mktemp -d)
python3 tools/remaster_hyena.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --hyena
godot -s tools/remaster_catalog_bounds.gd -- /tmp/box.gd
godot -s tests/marsh_motion.gd -- --hyena
godot --headless -s tests/savanna.gd
POND_VISUAL_DIR=/tmp/tracking godot -s tools/visual_felids.gd -- --hyena
godot -s tools/remaster_species.gd -- /tmp/hyena --grounded hyena
```

## 回歸與匯出

匯入、啟動 120 幀、單執行緒 Web 匯出完成，PCK 44,868,256 → 45,601,172 位元組。以 phase29（619）、remaster（161）、savanna（58）分批檢查 838 項通過，另有斑鬣狗動作 9 項、購買及追蹤 3 項、百科取景 115 種通過。五份縮圖圖集只改動第 10 格（從零起算）。獨立生成 13 種共用骨架動物，GLB 均與工作區位元一致。完整回歸、手機與最終視覺驗收仍待執行。

Playwright 與 Chromium SwiftShader 匯入 Phase 33 demo.pond，以 python3 tools/remaster_web.py 8250 /tmp/web-review --hyena 執行，結束碼 0。[直向 390 × 844](portrait.jpg) 搜尋 hyena，點選動作後畫面顯示飲水。[橫向 844 × 390](landscape.jpg) 左轉、縮小、返回園區正常。這次原想點奔跑，實際點到飲水，跑步只計入原生渲染驗證。

後續生涯選單批次補測。最終單執行緒 Web 透過 `tools/remaster_web.py --title-tour` 從生涯回首頁，觸控百科並輸入 hyena。[直向展開動作及點選奔跑](run.jpg)後，[橫向仍顯示奔跑與原生動作](run-wide.jpg)。這兩張用於確認操作，連續運動另見原生錄影。

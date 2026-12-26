# 灰狼、赤狐及澳洲野犬

從 remaster-v2 的 9644351 接續。動物 → 百科 → 搜尋 wolf、fox 或 dingo，可切換動作、旋轉及縮放。在動物市場依原有解鎖條件與棲地規則購入。灰狼有深色背毛、淺色面頰與深尾尖，赤狐有白尾尖、深色小腿和黑耳，澳洲野犬有黃褐毛、白腳與較窄的尾巴。

- [舊新同角度](compare.jpg) 依序為舊待機、新待機、舊休息、新休息。左至右為灰狼、赤狐、澳洲野犬。以相同正交方向和物種長度取景，高度以各模型焦點自動計算。
- [斜前方](face.jpg) 三列依序為灰狼、赤狐、澳洲野犬，三欄為待機、進食和趴臥。
- [15 秒原生渲染對照](compare.mp4) 左舊右新，每種各 5 秒，依序為待機、走路、跑步、進食、趴臥。每段取 12 個相位並正規化至一秒。初版的耳朵側看近乎一條線，低頭時鼻尖沒入地面。第二版修改耳緣厚度、下顎位置、頸部高度和低頭角度。
- [實際購買及追蹤](tracking.jpg) 兩排均使用新模型，隱藏 HUD，844 × 390。上排為舊選位流程，三種剛購入就靠著圍欄轉角，每隻只有兩個相通鄰格。下排讓這三種共用既有內側乾地篩選，實際買入後都有四個相通鄰格，無合適位置時保留原備援。未改物種價格或棲地面積。
- 原本三種的休息都從其他動作衍生，舊澳洲野犬進食亦為衍生、跑步用步行變體。三種現有各自的動作，保留原遊戲使用的語意。舊 Quaternius 資源內部的反應與跳躍片段名稱未移植到新 GLB，原始模型保留在基準提交。未加入戰鬥玩法。

## 驗證

Godot 4.7.2 Compatibility，Linux Xvfb Mesa llvmpipe。原生動作 27 項通過，走、跑各 64 相位，其餘各 16。最低頂點距離地面在 −1.34 至 +0.98 毫米間。購入及追蹤 9 項通過。全 115 種百科取景重測。圖集僅更新第 5、7、32 格（從零起算）。移除澳洲野犬舊模型的尺寸校正。獨立目錄重新生成犬科及共用生成器的另九種動物，12 份 GLB 均與提交版本位元一致。

savanna 首次測試 51 項通過、3 項失敗。兩種大小的赤狐及小型澳洲野犬在 0.10 至 0.32 步態週期走了 7.10 至 9.77 公分，未達測試要求的 10 公分取樣距離。保留原區間滑步檢查並對這兩種的步行另測至 0.45 相位，取兩區間較大的偏移，仍須小於 1 公分且長區間距離須超過 10 公分。重測 54 項通過。這只驗證後足部分支撐期，未涵蓋斜坡、轉向、跳躍或混養接觸。

```sh
export XDG_DATA_HOME=$(mktemp -d)
python3 tools/remaster_canids.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --canids
godot -s tools/remaster_catalog_bounds.gd -- /tmp/box.gd
godot -s tests/marsh_motion.gd -- --canids
godot --headless -s tests/savanna.gd
POND_VISUAL_DIR=/tmp/field godot -s tools/visual_felids.gd -- --canids
godot -s tools/remaster_species.gd -- /tmp/canids --grounded wolf fox dingo
godot -s tools/remaster_species.gd -- /tmp/front --side wolf fox dingo
godot -s tests/catalog_projection.gd
```

## Web 與觸控
匯入、啟動 120 幀與單執行緒 Web 匯出通過，PCK 43,372,208 → 44,868,256 位元組。以 Chromium SwiftShader 和 Playwright 執行 python3 tools/remaster_web.py 8242 /tmp/web-review --fox，結束碼 0。匯入 Phase 33 demo.pond，[直向 390 × 844](portrait.jpg) 觸控進入百科、鍵盤搜尋 fox，選赤狐並切換休息。[橫向 844 × 390](landscape.jpg) 保持趴臥，左轉、縮小並返回園區。未測 iPhone Safari，未做全遊戲回歸或正式部署。

分批驗證採用修正後的 savanna 54 項，另有 phase26 71、phase30 51、phase22 268、phase32 627、remaster 161、phase29 619、phase51 188、phase52 133，共 2,172 項通過。此總數不含首次未通過的 savanna 測試、前述圖形檢查與瀏覽器模擬。

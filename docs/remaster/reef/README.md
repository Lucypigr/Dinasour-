# 珊瑚礁魚與小型動物觀察

2026-12-26 台灣時間。在「動物 → 交易所」搜尋 clownfish 或眼斑雙鋸魚，選取卡片即可預覽。引進需完成研究並準備適合的海水水槽。選取個體後以近距離模式觀察，福利區仍可滑動查看長警告。

## 從模型到動作

[逐種動作對照影片](cycles.mp4)共 33.83 秒，左欄舊側面依新動作相位對齊，中欄與右欄分別是新版側面和斜前方。tools/remaster_swimmers.py 按各動作秒數重播每段 12 張取樣畫面。核對 812 格輸出與新片段總長相符。影片以重複影格保持節奏，不能驗證每個中間姿勢。

[同角度側拍](comparison.png) · [六秒逐動作影片](strokes.mp4) · [個別原始時長](clips.csv)

由左到右為藍倒吊、眼斑雙鋸魚、絲蝴蝶魚、獅子魚。第一列使用 e30503b 的舊模型，第二列為新模型，第三列為新模型斜前方。依序是待機、游泳、覓食、漂浮。每段各取一個循環的 12 個相位，以每秒 8 格排列方便比較。抽查各段影格。此影片展示 Godot 內實際蒙皮和動畫，取樣間隔依原始動作長度而異，不能用來比較播放速度或遊戲幀率。

| 物種 | 新網格三角形 | 檢視重點 |
|---|---:|---|
| 藍倒吊 | 3,736 | 黑色側紋、黃色凹尾與胸鰭末端 |
| 眼斑雙鋸魚 | 3,504 | 三道黑邊白帶、圓尾和腹部輪廓 |
| 絲蝴蝶魚 | 3,580 | 斜紋、眼帶、背鰭黑斑和末端延長絲 |
| 獅子魚 | 5,828 | 十三根背棘、條紋及左右各十二條胸鰭放射線 |

每條魚共用單一表面和色素圖，含六個關節、17 個動作。相位差控制軀幹、尾柄與尾鰭，胸鰭獨立轉動。修正舊版補救程式重寫三種魚的覓食，保留兩種鯊魚原邏輯。兩張圖集經像素比對只有格 96–99 變更。圖示來自 Godot 的 idle 姿勢。原始檔、來源及重建順序見 [素材紀錄](../../../ASSET_CREDITS.md)。

## 取景問題與實際購買

以下每組都使用新魚，上方是修正取景前，下方是修正後。直向改用左右對照。固定種子與操作，隨機個體資訊仍可能有差異。使用沙盒資金與既有工程函式興建圍場、配置水槽、購買，進行 18 次 0.1 秒動物更新，再由遊戲切入追蹤鏡頭。首次拍攝額外要求研究已解鎖的魚，研究呼叫失敗，購買成功。重跑前已改為先檢查解鎖狀態。正式研究與存讀檔另由 phase41 驗證。

- [交易所](market.jpg)與[百科](guide.jpg)改用魚身高度與側面角度，移除會讓小魚縮至角落的陸生動物最低取景高度。
- [844 × 390 觀察](close.jpg)從水槽內選擇起始角度，避免立柱遮住主體。保留手動環繞和縮放。
- [390 × 844 觀察](portrait.jpg)縮短福利面板的空白，保留七項數值和長文字捲動。

## 重現與範圍

Godot 4.7.2 Compatibility，Linux Mesa llvmpipe。先按素材紀錄生成匯入。下列命令使用有顯示的環境。

```sh
keys="blue_tang ocellaris_clownfish threadfin_butterflyfish lionfish"
XDG_DATA_HOME=/tmp/reef-side godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_species.gd -- /tmp/reef-profile --side $keys
XDG_DATA_HOME=/tmp/reef-front godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_species.gd -- /tmp/reef-front-frames $keys
XDG_DATA_HOME=/tmp/reef-live godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_reef.gd -- /tmp/reef-game
```

單執行緒 Web release 已匯出，headless 主場景啟動 120 幀。相對 e30503b 原包 index.pck 20,960,632 → 22,304,532 bytes。增加 1,343,900 bytes，尚無 iPhone 記憶體與幀率結論。需繼續核對多魚遮擋、快速游近水面、轉向後動態追蹤、不同水槽燈光、前景設備及各物種在真機的觸控體驗。保留 V1.6 標記，未發布。

## 最後一次相依測試

Godot 4.7.2，每套使用獨立 XDG_DATA_HOME，godot --headless -s tests/套名.gd。10 套 1039 項通過，計數取自 PASS 行。phase41 覆蓋玳瑁和這四種魚的研究、引進、遊動、餵食、補給、疾病和存讀檔。reef 另查原生覓食、下顎、尾部和胸鰭運動及貼圖。

```text
phase04 rc=0 pass=33 errors=0
phase05 rc=0 pass=31 errors=0
phase09 rc=0 pass=41 errors=0
phase18 rc=0 pass=432 errors=0
savanna rc=0 pass=18 errors=0
reef rc=0 pass=20 errors=0
phase41 rc=0 pass=247 errors=0
phase43 rc=0 pass=54 errors=0
shore rc=0 pass=45 errors=0
remaster rc=0 pass=118 errors=0
```

## 瀏覽器觸控

本機 HTTP 提供上述單執行緒匯出。python tools/remaster_web.py 8177 /tmp/reef-web --reef 在 Chromium SwiftShader 匯入 Phase 33 示範存檔，直向 390 × 844 觸控開啟交易所，[鍵盤搜尋](find_clownfish.png)、[觸控選取](preview_clownfish.png)，轉橫向 844 × 390 後[保留模型與搜尋](market_landscape.png)，再[觸控返回園區](market_return.png)。已核對截圖，腳本結束碼 0。此流程驗證搜尋與選取，購買在 Godot 原生流程驗證。尚無 iPhone Safari 實機結果。

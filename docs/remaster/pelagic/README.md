# 鯊魚、礁蝠魟與海洋動物觀察

2026-12-26 台灣時間。開發基準 f60a7a6。從「動物 → 交易所」搜尋 whale，選取鯨鯊即可預覽。完成物種研究、準備合適水槽後，可購買並近距離觀察。百科可旋轉模型及播放動作。

## 物種檢視

[側面與俯視新舊對照](compare.png)依序為舊側面、新側面、舊俯視、新俯視。[側面及斜前方影片](swim.mp4)和[俯視影片](dorsal.mp4)使用同一套 Godot 取樣工具。兩片各 50.71 秒。左欄沿用 f60a7a6 的實際模型依新版時長對齊相位。中、右欄為本批兩種視角。

| 動物與遊戲內截圖 | 三角形 | 關節 | 檢視內容 |
|---|---:|---:|---|
| [鯨鯊](whale.jpg) | 4940 | 7 | 端位寬口、背部斑點與細帶、鰓裂、尾柄 |
| [黑鰭礁鯊](black.jpg) | 4860 | 7 | 鰭尖黑區、淺色帶與腹側交界 |
| [路氏雙髻鯊](hammer.jpg) | 5448 | 7 | 頭部前緣凹口、外側雙眼、高背鰭 |
| [礁蝠魟](manta.jpg) | 5772 | 12 | 每側三段胸鰭延遲拍動、頭鰭展開、尾部擺幅 |

每個模型含 17 個原生動作。[動作與時長](clips.csv)所列待機、游動、覓食與漂浮共 16 段，分三角度每段擷取 12 個相位。影片重複取樣畫面以保留新版時長，輸出各 1217 格。抽查每段中點與部分連續姿勢。初版張嘴時下顎像懸空，已以分區權重連接口腔內壁，另增加蝠魟翼尖厚度。舊版衍生覓食只在沒有原生動作時套用。首次匯入曾因 GDScript 無法推斷 aquatic 類型失敗，改為明確 bool 後重跑。

## 玩家畫面

- [百科底座修正](stage.jpg)上為初版，下為修正後。交易所與百科共用專屬海水背景和取景角度。切回陸地動物會恢復原場景。
- [鯨鯊直向取景](framing.jpg)左為修正前，右為修正後。以螢幕比例調整大型海洋動物的垂直視野，保留玩家環繞與縮放。[四種水槽直向畫面](portrait.jpg)由左到右與上表同序。這些原生圖取自前景立柱修正前，使用 844 × 390、390 × 844，沙盒資金、建造與購買函式，固定 18 步後切入觀察。隨機個體屬性可能不同。
- 單執行緒 Web release 在 Chromium SwiftShader 以 Phase 33 示範存檔完成 [搜尋](find_whale.png)、[直向觸控選取](preview_whale.png)、[轉橫保留預覽](market_landscape.png)及[觸控返回](market_return.png)。腳本結束碼 0。使用前景立柱修正前的 Web 包。此流程未在瀏覽器購買，購買另在原生引擎驗證。

## 重現

使用 Godot 4.7.2 Compatibility、Mesa llvmpipe、有顯示環境和獨立 XDG_DATA_HOME。資產產出見 [ASSET_CREDITS](../../../ASSET_CREDITS.md)。舊版與新版使用相同拍攝腳本，僅切換資產及對應執行版本。

```sh
keys="whale_shark blacktip_reef_shark scalloped_hammerhead reef_manta"
export XDG_DATA_HOME="$(mktemp -d)"
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_species.gd -- /tmp/side --side $keys
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_species.gd -- /tmp/top --dorsal $keys
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_species.gd -- /tmp/front $keys
python tools/remaster_swimmers.py /tmp/oldside /tmp/side /tmp/front swim.mp4
python tools/remaster_swimmers.py /tmp/oldtop /tmp/top /tmp/side dorsal.mp4 --dorsal
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_reef.gd -- /tmp/live reef_manta film
```

## 追蹤時的前景遮擋

[同位置截圖](sightline.jpg)與[上下同步錄影](sightline.mp4)為修正前後兩次實際運行，使用同一版礁蝠魟和原生水槽。1 倍速，24 Hz 固定步進，連續 96 幀，含遊戲操作列與個體狀態。以 12 幀間隔核對 8 次 elapsed、動作進度與座標相符，抽查 10 幀觀察翼面和立柱。第一段在第 19 幀附近遭擋，第二段改為只對鏡頭與動物間的中央柱段使用像素抖動淡出，俯瞰、陸生動物與隧道觀察保留原材質。不改建造格、碰撞或尋路。兩次個體其他屬性可能略有不同。

## 範圍與限制

前景修正後重跑 Godot 編輯器匯入、headless 主場景 120 幀及單執行緒 Web release。index.pck 從 f60a7a6 的 22,304,532 增至 22,902,224 bytes。尚需檢查多層玻璃、拱架與其他動物遮擋、大型魚群低幀率追蹤、轉向後 UI、Safari 實機的鋸齒及記憶體壓力。這批開發驗證未達正式發布門檻。

## 自動檢查

前景立柱調整前 11 套 1526 項通過，包含 phase41 與 phase42。調整後以下 9 套 1027 項通過，兩輪重複項目分開記錄。每套以獨立 XDG_DATA_HOME 執行 godot --headless -s tests/套名.gd，統計 PASS 行及 FAIL、ERROR、SCRIPT ERROR。water_catalog 在交易所與百科切換海洋 20 種再切回鹿，驗證背景及立柱恢復。pelagic 檢驗下顎、翼部與尾柄動作、循環接縫和動作來源。phase39 另覆蓋研究、引入、水槽內移動與進食、餵食補給、存讀檔和原容量。

```text
water_catalog rc=0 pass=54 errors=0
shore rc=0 pass=45 errors=0
pelagic rc=0 pass=22 errors=0
phase43 rc=0 pass=54 errors=0
phase39 rc=0 pass=247 errors=0
phase18 rc=0 pass=432 errors=0
phase04 rc=0 pass=33 errors=0
reef rc=0 pass=20 errors=0
remaster rc=0 pass=120 errors=0
```

## 同場景測量

[俯瞰](overview.jpg)及[近景](follow.jpg)上方為 f60a7a6，下方為本批。兩版使用相同 tools/remaster_tank_bench.gd、Godot 4.7.2、Mesa llvmpipe、844 × 390、種子 470 與沙盒建造程序。放入鯨鯊和礁蝠魟，連同原動物共 4 隻，1 位遊客。遵守原本捕食動物的混養限制。獨立資料目錄，暖機 10 幀，量 60 幀。首幀包含場景載入、配置水槽及購買至第一次繪製，未包含引擎程序啟動。記憶體為結束時 Godot 靜態配置量，不含 GPU 及瀏覽器。每次模擬推進 1/30 秒，FPS 依牆鐘測量，並非固定步長倒數。

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --fixed-fps 30 -s tools/remaster_tank_bench.gd -- /tmp/tank.png
XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --fixed-fps 30 -s tools/remaster_tank_bench.gd -- /tmp/track.png follow
```

| 次序 | 版本 | FPS | P95 ms | 模擬 P95 ms | 靜態 MiB | 首幀 ms | draw calls 中位數 |
|---|---|---:|---:|---:|---:|---:|---:|
| 俯瞰一 | old | 3.84 | 422.41 | 7.38 | 143.70 | 8644 | 189 |
| 俯瞰一 | new | 4.54 | 344.62 | 5.67 | 143.93 | 11854 | 171 |
| 俯瞰二 | new | 3.88 | 366.57 | 12.98 | 143.93 | 10746 | 171 |
| 俯瞰二 | old | 4.80 | 298.03 | 7.35 | 143.70 | 9759 | 189 |
| 近景 | old | 3.64 | 447.27 | 4.93 | 144.01 | 13055 | 340 |
| 近景 | new | 2.77 | 614.63 | 5.92 | 144.24 | 11277 | 317 |

俯瞰時操作列會蓋住部分動物，另用追蹤模式近拍。俯瞰繪製次數穩定減少，但兩輪 FPS 與 P95 方向相反。兩輪新版本首幀較慢，需拆開載入、網格與材質首次編譯時間再查。短樣本、共享運算環境與軟體繪圖都限制推論。

**未通過**　近景測試中鯨鯊游到前景，擋住部分被追蹤的礁蝠魟，兩版都有此問題。新版在這次量測的 P95 較高。立柱修正只作用於非生物結構，未隱藏其他動物。下一步在相同混養條件下檢查鏡頭與跨物種遮擋，並分離渲染與模擬的時間成本。

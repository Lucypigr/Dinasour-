# 池岸的水鳥與北島褐鷸鴕｜2026-12-26

從 173b624 接續。在「動物 → 百科」搜尋大白鵜鶘或白鸛，可選動作查看展翼與水中覓食。北島褐鷸鴕保留地面活動。鳥園實際入住後，水鳥可前往連通的濕地。使用備餐室、魚類餵食器及補貨讓鵜鶘取食。

## 畫面證據

- [地面](ground.mp4)、[飛行與停棲](wings.mp4)、[水域](pond.mp4) 左為 173b624，右為重建後。Godot Compatibility 相同攝影設定，12 個相位重排為每動作一秒，觀察輪廓與關節。兩種水鳥各 22 段，褐鷸鴕 11 段，影片僅選代表動作。
- [鳥園](aviary.jpg) 依序為兩種水鳥的地面、起飛、巡航、降落與棲台，最後兩格為褐鷸鴕及撈魚側拍。[池岸](bank.jpg) 上兩排為新模型尚未調岸高，下兩排為修正後。定位相同，後版鵜鶘另建餵食器。
- [池塘內的鵜鶘與白鸛](route.mp4) 每約 0.22 模擬秒取樣。[側拍撈魚](scoop.mp4) 每約 0.24 秒取樣，左為喙尖過高，右為調整頸部後。步長 0.08 秒。影格有重複，均無法用來推算裝置 FPS。
- 原本只在扣庫存當下播放一次，下一步就恢復游泳。現在依動畫長度維持撈魚，靠岸時朝開放水面轉身。測試先漏建備餐室，補齊後透過員工任務補三份魚，連續八個取樣點確認動作，最後餘兩份。兩鳥均自行返回岸邊。腳本透過遊戲函式建立園區及推進時間，未驗證手機完整點選及員工步行。

## 重現

需 Godot 4.7.2、Python、NumPy、SciPy、Pillow、FFmpeg。視覺工具需圖形環境。分開在前後版本擷取三組畫面，舊版目錄以 old 開頭，新版以 new 開頭。

```sh
python tools/remaster_waders.py
godot --headless --editor --import
godot -s tools/remaster_icons.gd -- --waders
godot -s tools/remaster_catalog_bounds.gd -- /tmp/box.gd
# 比對 ParkCatalogBounds.gd，更新改動的物種後再次匯入
python tests/canopy_skin.py
godot -s tests/catalog_projection.gd
set -- great_white_pelican white_stork
godot -s tools/remaster_species.gd -- /tmp/new-ground "$@" north_island_kiwi
godot -s tools/remaster_species.gd -- /tmp/new-air --flight "$@"
godot -s tools/remaster_species.gd -- /tmp/new-water --waterfowl "$@"
python tools/remaster_canopy_film.py /tmp/old-ground /tmp/old-air /tmp/new-ground /tmp/new-air --waders /tmp/old-water /tmp/new-water
XDG_DATA_HOME=$(mktemp -d) POND_VISUAL_DIR=/tmp/pond-film godot -s tools/remaster_bird_pond.gd
```

## 驗證範圍

Linux、Mesa llvmpipe。分批執行 tests 下 shore、phase38、37、18、remaster、phase35、47、56、52、36 共十套 2569 項通過。調整覓食朝向後重跑 shore 及 phase35 共 565 項，未重複計入。最後調整水中頸部與取景後分別以 GLB 108 項、池塘 76 項含擷取、百科投影 115 種核對。三個圖集僅 79 至 81 格改變。未在最後版本重跑整套。需再驗狹窄池岸、群體轉場、步幅、幼體、不同地形與手機效能。未發布。
最終取景資料已重新匯入、匯出單執行緒 Web，原生無畫面啟動 120 幀正常。這一批尚未重測瀏覽器。

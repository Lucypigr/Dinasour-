# 章魚、水母與史前海生動物

2026-12-26，從 5c036c1 接續。[對照圖](compare.png) 由左至右為舊版側面、新版側面、背面及斜前方。[游泳影片](swim.mp4) 將舊版側面依相位對齊新版側面與斜前方。每種抽樣待機、游動、水中覓食和漂浮，每段 12 個相位。三種史前動物的體色和花紋為美術推想。

滄龍修正尾柄突出，尾鰭下葉較長。蛇頸龍分段轉頸、四鰭前後錯開。魚龍突出大眼、長吻與月牙狀尾鰭。章魚八條腕各有三段骨骼和成對吸盤，水母傘緣收縮、四條口腕與 64 條細觸鬚分開。細觸鬚在縮圖仍會變成斷點，腕足在底床接觸和多個透明物件排序仍需驗證。

初次用 GLB 縮放動畫，生成器把三軸縮放標為四分量。Godot 回報 34 次 decode_as_vector3s 錯誤。修正存取器與形狀斷言後重新生成與匯入，20 種海洋動物的 17 段動畫清冊和檔案雜湊均符合。tests/sea_rigs.gd 核對每個水中專用動作有實際變化、首尾吻合，章魚及水母必須有縮放軌。

[百科原缺失](hidden.png) 可見口腕，半透明傘體消失。調整海洋背景深度寫入與繪製優先序後，重新檢視[百科](guide.png)、[市場](market.png)、[購買後追蹤](close.png)和[直向](portrait.png)。tests/jelly_preview.gd 讀取傘體中央偏上的預覽像素，兩處均通過。市場與百科固定畫面的繪製次數仍高，尤其百科，需進一步分析。

Godot 4.7.2 Compatibility，Linux llvmpipe。使用獨立 XDG_DATA_HOME。以 tools/remaster_species.gd 分別用 --side、--dorsal 及預設視角擷取下列物種，舊版用 --side。重建方式見 ASSET_CREDITS.md。Web 單執行緒已重建，原生啟動 120 幀。未重跑本版瀏覽器與 iPhone。

```sh
keys="giant_pacific_octopus moon_jelly mosasaurus plesiosaurus ichthyosaurus"
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_species.gd -- /tmp/side --side $keys
python tools/remaster_swimmers.py /tmp/old /tmp/side /tmp/front /tmp/swim.mp4
XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_reef.gd -- /tmp/tank moon_jelly
```

背景修正前完成的模擬回歸與修正後重跑的顯示測試分開列出。

```
phase42 rc=0 pass=264 errors=0
phase43 rc=0 pass=54 errors=0
phase44 rc=0 pass=40 errors=0
---
water_catalog rc=0 pass=54 errors=0
sea_rigs rc=0 pass=40 errors=0
remaster rc=0 pass=128 errors=0
jelly_preview OpenGL pass=2 errors=0
```

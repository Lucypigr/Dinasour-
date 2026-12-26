# 綠蠵龜與玳瑁

2026-12-26。3137e5b 之後重建兩種海龜。綠蠵龜有平滑橄欖色背甲、圓鈍嘴緣，玳瑁後甲較窄、邊緣鋸齒狀，喙尖下鉤。改用肩部與鰭尖分段划水，爬上木臺時交替擺動。抽查斜前、背、側面，原綠蠵龜尾端分離已修正。圖集僅第 94、95 格變動。

[同角度背甲對照](plates.jpg) 上排舊版，下排新版。[動作影片](swim.mp4) 左為原背面，中為新背面，右為新側面，每個動作各 12 個相位，舊版配合新週期。[實際上岸影片](shore.mp4) 上為綠蠵龜，下為玳瑁。兩者皆透過園區交易所函式引進，維持飽食後每 0.1 秒推進遊戲和動畫。已抽查接岸、爬行、停留、轉身、游回。仍需混養、幼體、不同水深及 iPhone 上的檢查，未驗證每次划動的接觸位置。兩份 GLB 合計約 1.59 MB，原本約 0.46 MB。

Godot 4.7.2 Compatibility，Linux llvmpipe。生成見 ASSET_CREDITS.md。單執行緒 Web 匯出與原生 120 幀啟動通過，未跑此次 Web 手勢。先以 tools/remaster_species.gd 分別用 --dorsal、--side 和預設視角拍攝 green_sea_turtle hawksbill。用下列命令合成和重現。

```sh
python tools/remaster_swimmers.py /tmp/turtle0top /tmp/turtle2top /tmp/turtle2 /tmp/swim.mp4 --dorsal
XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --fixed-fps 10 -s tools/remaster_landing.gd -- /tmp/landing --turtles
```

各套測試獨立 XDG_DATA_HOME，使用 godot --headless -s tests/套名.gd。

```
mammal_shore rc=0 pass=80 errors=0
phase40 rc=0 pass=251 errors=0
phase41 rc=0 pass=247 errors=0
phase44 rc=0 pass=40 errors=0
water_catalog rc=0 pass=54 errors=0
remaster rc=0 pass=123 errors=0
```

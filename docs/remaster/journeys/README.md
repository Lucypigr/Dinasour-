# 園長生涯與挑戰模式｜2026-12-26

接續 c5a3b2e。從首頁進入園長生涯，點選任一張園區照片。選取項目轉成暖黃色，展示開局畫面、難度、可用資金、最佳獎牌與劇情。已有存檔時保留各自的繼續按鈕，可捲動查看銅、銀、金各階段任務及數值。從命名頁返回時仍選中原來的園區。右上方返回首頁。未修改任何任務條件、起始資源、獎牌或存檔格式。

挑戰模式橫向並排三種限時挑戰，直向排列。各張列出時間、資金與達標數值。保留讀取挑戰與切換生涯。標題畫面使用既有品牌字體及字級設定。

六張縮圖皆以實際劇情存檔開局拍攝。使用正常動物追蹤、局部調整攝影機，史前世界尚無恐龍時拍攝研究設施。將雨林鏡頭移至網內避免橫桿遮住金剛鸚鵡。使用現有 V1.6 的 3D 角色與目前分支已更新模型，鹿仍是舊素材。先前滿版裁切會切掉鹿、長頸鹿的頭部，改為維持影像長寬比。研究及孵化中心上方標籤改用繁體中文，保留研究倒數。

## 重現

```sh
export XDG_DATA_HOME=$(mktemp -d)
export P29_VISUAL=/tmp/pond-stories
godot --audio-driver Dummy --disable-vsync -s tools/story_postcards.gd
godot --audio-driver Dummy --disable-vsync -s tools/check_journeys.gd
godot --headless -s tests/phase47.gd
godot --headless -s tests/phase53.gd
godot --headless -s tests/phase12.gd
```

攝影腳本輸出至 P29_VISUAL 指定目錄。先檢視動物遮擋與畫面，再將六張 story_*.jpg 放至 art/career/，重新執行 Godot 匯入。測試請使用獨立資料目錄。觸控腳本在需要時透過捲動容器移至指定按鈕，送出真實引擎觸控按下與放開事件。它停在命名頁再返回，實際建園、遷移與重載另測。

## 畫面與測試版本

- [首頁進入後的舊新對照](before-after.jpg)，左為 c5a3b2e 的 390 × 844，右為新版同尺寸。[直向逐頁](portrait.jpg) 上排為白手起家、失落的動物園、非洲草原保育計畫，下排為雨林深處、蔚藍海洋及史前世界。
- [Web 選取、命名、返回](choose.jpg)。Playwright Chromium SwiftShader，從橫向首頁觸控園長生涯，轉成直向後選海洋劇情，進入命名頁並返回，保留原本的選項。
- Linux Godot 4.7.2 Compatibility。phase47 154 項涵蓋舊存檔、匯入拒絕、備份與復原、實際首頁建立及回到存檔清單。phase53 70 項涵蓋六劇情開局、獎牌與重載。phase12 34 項涵蓋研究及孵化。這三批共 258 項，在預覽圖與獎牌文字重新排列前執行。未用它們推論最終排版。
- [蔚藍海洋實際開園](open.jpg)。前一版 Web 在命名頁返回後再開局，直向切至橫向時仍有 4 隻動物、現金 5899，任務顯示水下通道 0/2。此版與下方最終選單的差異為橫向獎牌文字間距。畫面是俯視開園，未驗收館內體驗。
- 最終選單的[六個橫向預覽](wide.jpg)、挑戰[直向](390-challenges.jpg)與[橫向](844-challenges.jpg)。使用 Xvfb、Mesa 軟體渲染，390 × 844 及 844 × 390 引擎觸控測試共 56 項通過。橫向獎牌及「非洲草原保育計畫」名稱可完整顯示。挑戰下方其他選項須捲動。
- 最終 Web 匯入、120 幀啟動檢查及單執行緒匯出成功，PCK 45,471,832 位元組。Chromium 使用 tools/remaster_web.py 的 --stories 與 --title-tour 兩次獨立重播。後者在最終版橫向點選非洲草原保育計畫，轉成直向仍選中同一劇情並能返回首頁。尚未驗證長存檔名及 iPhone Safari 實機。
- 最終排版再跑 phase47 共 154 項通過。另於新的獨立資料目錄寫入 park-ui.cfg，將 ui 分區的 scale 設為 2，[最大字級](large.jpg)重跑觸控 56 項通過。橫向草原劇情的「畫」、挑戰資金的「元」單字換行，第三列劇情與挑戰按鈕須捲動。工具會先捲至可見範圍，未驗證實機手勢，排版仍待改善。

## eec4668 之後的最大字級與長名稱複驗

- [最大字級調整前](large.jpg)與[調整後](large-fixed.jpg)。放大字級時把橫向照片與劇情資訊改為等寬，移除這兩頁空白的狀態列空間。縮短挑戰資金前的空格，減少卡片內距。844 × 390 可見六個選項，草原保育計畫及挑戰資金完整顯示，三個新建按鈕皆可見。讀取舊挑戰等次要入口仍須捲動。直橫向最大字級重跑 56 項通過。
- [直向 32 字存檔改版前後](long-names.jpg)。在獨立資料目錄開兩個白手起家園區，前 31 字相同，末字不同。舊版即使選到正確 ID，畫面仍無法辨識。改為按鈕依名稱換行並增加高度，不變更存檔資料。
- 重現時在 Linux 設定新的獨立目錄，觸控測試不覆寫現有存檔。先跑無存檔的生涯測試，再於空的園區清單執行長名稱測試。後者會建立新存檔並驗證兩個方向的園區資訊 ID。

```sh
export XDG_DATA_HOME=$(mktemp -d)
pref="$XDG_DATA_HOME/godot/app_userdata/池畔手記"
mkdir -p "$pref"
printf '[ui]\nscale=2\n' > "$pref/park-ui.cfg"
export P29_VISUAL=/tmp/pond-large
godot --audio-driver Dummy --disable-vsync -s tools/check_journeys.gd
godot --audio-driver Dummy --disable-vsync -s tools/check_journey_slots.gd
```

長名稱版 18 項通過，涵蓋劇情選單與[首頁繼續經營](390-normal-slots.jpg)，另見[橫向存檔、劇情、園區資訊](long-wide.jpg)。phase47 再跑 154 項通過。Godot 匯入及 120 幀啟動通過。首次匯出沿用隔離資料夾，缺少 web_nothreads_release.zip，回到已安裝範本的資料目錄重跑成功。單執行緒 PCK 45,475,708 位元組。此版尚未在 Web 或實機複驗長名稱。上方 Chromium 證據為前一版。

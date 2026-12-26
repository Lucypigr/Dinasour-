# 海洋哺乳類與休息岸

2026-12-26。從 b1bf07b 接續。從動物選單進入物種交易所，搜尋 sea otter 或海獺，選取預覽。海獺、環斑海豹、加州海獅使用連通的休息岸。另兩種為瓶鼻海豚和儒艮，使用水平尾鰭上下推進。

- [游動與覓食影片](swim.mp4) 每一段左側是 763be79，中央與右側是本版側面和斜前方。每種的待機、游泳、水中覓食和漂浮各取 12 個相位。舊版按相位對齊新週期，非實時幀率。第一輪厚度與前後半徑對調，後鰭與軀幹有縫，已改正並重拍。抽看五種動作相位，仍需不同尺寸、群游和日夜水下檢查。
- [平台對照影片](deck.mp4) 左右均為新模型，左為修正前的浸水平台，右為木板浮臺。海獅、環斑海豹、海獺各一次，合計 242 幀，每秒十步。固定鏡頭和飽食度，實際建造、交易所購買後由遊戲狀態機觸發，每步手動推進動畫。兩側皆沿原路徑。未改存檔座標、休息時間與可用水量。海獅長於檯面，尾端會伸出。轉身初段仍有短暫側移。尚未驗證各種水深交界與多隻同時上岸。
- [直向](portrait.png)及[橫向](landscape.png) 來自浮臺修正前的同一批模型和圖集。Chromium SwiftShader 觸控模擬，匯入 Phase 33 展示存檔後，從園區進交易所搜尋和點選海獺，旋轉再返回。沒有執行購買。修正後已重新匯入、啟動 120 幀和單執行緒 Web 匯出，尚未重跑此瀏覽器路徑。非 iPhone 實機。

## 重現

見 ASSET_CREDITS.md。先依該頁生成與匯入。使用 Godot 4.7.2 Compatibility、Linux Mesa llvmpipe。兩份圖集與舊版逐像素比對，只有 89 至 93 格改變。五個 GLB 的大小合計由約 0.92 MB 增至 3.96 MB，仍需測手機記憶體和載入。舊版 Blender 腳本重建時依清冊保留新版物種。

```sh
keys="bottlenose_dolphin dugong california_sea_lion ringed_seal sea_otter"
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_species.gd -- /tmp/side --side $keys
godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_species.gd -- /tmp/front $keys
python tools/remaster_swimmers.py /tmp/baseline-side /tmp/side /tmp/front /tmp/swim.mp4
XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --fixed-fps 10 -s tools/remaster_landing.gd -- /tmp/landing
python tools/remaster_web.py 8182 /tmp/web-captures --mammals
```

第一輪上岸測試混入抵達前游動的最後一步，兩項失敗。依移動前的狀態區分游動與步行後重跑，再增加平台高度與返回水面檢查。每套以獨立 XDG_DATA_HOME 跑 godot --headless -s tests/套名.gd，以下為最後一次結果。

```
mammal_shore rc=0 pass=48 errors=0
phase44 rc=0 pass=40 errors=0
phase40 rc=0 pass=251 errors=0
water_catalog rc=0 pass=54 errors=0
shore rc=0 pass=45 errors=0
phase39 rc=0 pass=247 errors=0
remaster rc=0 pass=122 errors=0
```

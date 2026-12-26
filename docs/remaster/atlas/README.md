# 動物圖集空間回收

2026-12-26，對照基準 40c6b48。保留原創模型的色彩、網格、骨架、動畫與圖塊邊緣。只在所有圖塊連同邊緣都位於上半部、UV 未指向下半部、下半部資料全空白時，將 1024×1024 圖集縮為 1024×512，垂直 UV 倍增。雌孔雀另依同一個骨架的圖集高度生成。跨越中線的圖集保留完整尺寸。

| 量測項目 | 原尺寸 | 縮短圖集 |
|---|---:|---:|
| 40 種動物和雌孔雀，匯入後影像資料含現有 mipmaps | 170,917,848 B | 85,458,984 B |
| 單執行緒 Web PCK | 43,171,472 B | 43,155,288 B |

Godot 4.7.2 Compatibility，Linux Mesa llvmpipe。逐張讀取 Texture2D.get_image().get_data_size() 並加總，40 張各有 10 層 mipmaps，雌孔雀貼圖維持原有 0 層。少 85,458,864 位元組，約 81.5 MiB。實際會載入哪些貼圖視場景而定。此數據無法推算瀏覽器整體常駐記憶體、GPU 配置、FPS 或 iPhone 表現。下載包僅差 16,184 B。

[畫面抽查](compare.png) 左為舊尺寸，右為新尺寸。逐種採用相同的固定鏡頭和原生動作，每種 4 段、每段 12 張。共 1,920 對 384×240 引擎畫面。[逐物種數據](frames.csv) 以 8 位元 RGB 比較。全圖平均每色頻絕對差約 0.00024，單點最大差 65。任一色頻差大於 3 的像素每張最多 10 個。投影取樣仍存在局部差異，不能推論所有距離和裝置完全一致。另逐一確認 40 個 GLB 的網格、骨架、動作緩衝區完全相同，UV 精確換算，使用中的像素及雌孔雀對應區域一致。

## 驗證方式

從專案根目錄執行，參照資料夾需保留 40c6b48 的 art/species 和 art/peahen.png。使用 Python 3、NumPy、Pillow 及 Godot 圖形模式。重建前請在獨立工作副本執行，生成器會覆寫對應資產與摘要。

```sh
for script in savanna canopy plumage waders pterosaurs marsh freshwater forest pelagic deep cats
do
  python3 "tools/remaster_${script}.py" || exit 1
done
godot --headless --editor --import
python3 tools/remaster_check_atlas.py /tmp/reference
keys=$(tail -n +2 docs/remaster/atlas/frames.csv | cut -d, -f1)
godot -s tools/remaster_texture_bytes.gd -- $keys
godot -s tools/remaster_species.gd -- /tmp/compact $keys
python3 tools/remaster_compare_frames.py /tmp/original /tmp/compact /tmp/frames.csv
```

使用 40c6b48 及相同 keys 另存 /tmp/original。實測在獨立專案重新生成後，比對全部 GLB、雌孔雀貼圖及摘要，與待提交檔案完全一致。

匯入、啟動 120 幀與單執行緒 Web 匯出通過。分批 headless 驗證 savanna 42、peafowl 17、sea_rigs 40、pelagic 22、water_catalog 54、remaster 158。圖形模式另驗百科取景 115 種，濕地 128、森林 27、貓科 54 項原生動作，wing_camera 36、jelly_preview 2 及 peafowl 19 項。孔雀含重複邏輯檢查，不合計兩種模式的結果。尚未做完整回歸及實機測試，未發布。

本機 HTTP 提供最新匯出，以 `python3 tools/remaster_web.py 8227 /tmp/v127 --catalog` 在 Chromium SwiftShader 匯入舊園區。[390×844](portrait.jpg) 觸控開啟百科、鍵盤輸入 peafowl、選取藍孔雀並切換求偶展羽。[844×390](wide.jpg) 操作轉向、縮小、返回園區。已查看截圖，腳本結束碼 0。未測 Safari。

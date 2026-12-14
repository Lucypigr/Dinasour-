# Phase 24.4｜鳥園、飛行與翼龍驗收
2026-12-15（台灣）

- 基準 main `623bb732242cecfe76090f4b9dd01210564c7477`；Phase 24.3 正式 PCK 9,287,360 bytes，4493 PASS。
- 15 個原創獨立 Blender/GLB 模型、24,364 triangles、7,229,820 bytes、247 clips（14 飛行物種各16動作，鷸鴕11動作）。逐檔資訊：[`bird_model_stats.json`](../tools/bird_model_stats.json)；外部合法候選篩選：[`bird_asset_review.json`](../tools/bird_asset_review.json)。
- Xvfb / Mesa llvmpipe，Godot 4.7.2 Compatibility 實際渲染：76 frames，包含全部15物種、14飛行個體起降與飛行、棲木、鳥園、蛋、高架觀景，以及390×844和844×390布局。所有畫面由實際遊戲方法建立，並非合成圖。軟體渲染不等同手機效能。
  - [鳥園與手機布局](phase24-4/aviary-and-mobile.jpg)
  - [全部15種動物](phase24-4/all-15-species.jpg)
  - [金剛鸚鵡和風神翼龍起飛、飛行、降落、停棲](phase24-4/takeoff-flight-landing-perch.jpg)
  - [所有76畫面渲染統計](phase24-4/render_metrics.json)
- 仍待實際 iPhone WebGL2、觸控、FPS、記憶體及長時間壓力驗收。古生物行為、圈養尺寸、飛行高度是遊戲化設定。

## 最終本地驗收
- 本地最終驗收：原35套 4613 PASS（原4493能力保留，物種迴圈新增120項）；新增 phase36 556、phase37 481、phase38 60，共38套 5710 PASS。乾淨副本 Godot import / smoke / Web export；隔離 Web PCK 1097 PASS，PCK 12,029,716 bytes（+29.53%），SHA256 8a3daa70ef1c972b291ddaf38be0d3d5d268dd31f6468e86d8fd9cf6894ba447。Xvfb/Mesa 76實際畫面、0視覺流程錯誤，draw calls 185–565, primitives 157312–407204, llvmpipe 軟體 FPS 1.0–7.0；非iPhone效能。
- phase36/37 逐種研究、購買、骨架、飛行或飛行不能、飛行餵食與扣料、員工付費補給、疾病落地與獸醫、保留巢蛋、孵化、翼龍DNA孵化、存檔與容量。phase38 四主題、17設施、低屋頂拒絕、濕地水鳥、水域互斥、高架遊客實際爬升及飛行觀賞、真實求偶計時及親代照護、快速鳥園。

## 正式部署驗證
- 正式發布：程式 main commit db2cc5586558f875c7343b56839b6eaf944019f9；[Godot checks](https://github.com/Lucypigr/Dinasour-/actions/runs/49346047087) success，遠端實際CI log 5710 PASS／0 FAIL；[Publish Pond Journal](https://github.com/Lucypigr/Dinasour-/actions/runs/49346047132) build/deploy success。普通及版本查詢首頁均引用新雜湊，HTML、JS、WASM、PCK HTTP 200；[version.json](https://lucypigr.github.io/Dinasour-/version.json) 回傳24.4，正式 PCK 12,029,748 bytes（+29.53%），SHA256 ae0fcaed5fa62bd6ad6b48a66265a4c99e0e2ee52a5278262335d36bf4774f8f，下載核對一致，遠端PCK隔離 smoke／phase36–38 再次1097 PASS／0 FAIL。雲端Chrome正式入口明確回報 WebGL2 不可用，非網站資源404或發布錯誤；iPhone實機渲染仍待驗收。

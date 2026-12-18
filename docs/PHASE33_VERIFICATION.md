# Phase 33 V1.6 候選驗收（2026-12-18）
基準 V1.5 7fcc50e（交接2c41e0a），Godot 4.7.2 Compatibility / single-threaded Web。未更動原物種或容量。
- [58套8238 PASS，零失敗](phase33/regression.txt)，新增phase57/58/59（64 PASS）：付費施工、真實移動、票價、四類各自上下車、滿載、拒絕非法路線、收費不重複、停駛、員工維修、天候、環線、異地車站、修改、拆除、行駛中存檔。
- 正式 V1.5 PCK（SHA256 4435cd050bae9373995904af047d0b11b8420891f8e9e8cc3d951b8596fe39f5）生成的[舊檔](phase33/oldsave.txt)重載：現金1178，飼料3，2動物均一致，零交通路線。
- 六劇情全部通過 verify_career.gd。
- [示範存檔](phase33/demo.pond) / [六日運營](phase33/demo.txt)：起始資金5000的測試沙盒，全部付費施工/設施及薪資。營運期3068→3797，78次完成乘坐、44次有效觀景、每條路線一次維修、無閉園/患病。自然AI此次未選船；船的完整搭乘由phase58驗證。
- [V1.5 PCK benchmark](phase33/benchmark-v1.5.txt) / [V1.6 PCK benchmark](phase33/benchmark-v1.6.txt)：未加交通的既有24/48/80動物配置，p95 10.183/17.622/31.610→7.455/17.468/29.263 ms；static memory 133253468/139892250/144962162→135133824/142100334/146842558 bytes。非真機FPS。
- 候選PCK 18,431,060 bytes（+0.67%），SHA256 bd3243aff4b47f9863d4ed978468e15656bdc8dd885751309f9c1f022c4a74d9；Godot import及Web匯出成功，隔離PCK phase57/58通過。仍待Web觸控驗收、長期營運及正式發布。
- 路線沿2m網格，保守不重疊棲地及已有交通/高架結構；非自由樣條或完整鐵路號誌。多車同線未實作碰撞物理，纜車站上下車為模擬轉乘。iPhone實機未驗證。

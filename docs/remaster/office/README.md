# 管理、財務與研究｜2026-12-26

由 c484d7a 接續。Godot 4.7.2 Compatibility，Linux Xvfb，Phase 33 的 demo.pond，種子 470。這批只修改介面、教學提示位置和驗證工具。開啟管理後可切換九頁，按「工具」切到功能捷徑，再按分頁鍵回來。員工可從名冊選取。財務的預算頁可逐項調整上限，研究中心可輸入中文或英文，另可篩選史前或現生物種。

| 入口 | 直向 390 × 844 | 橫向 844 × 390 |
| --- | --- | --- |
| 管理 9 頁 | [左舊右新](management-390.jpg) | [左舊右新](management-844.jpg) |
| 財務 6 頁 | [左舊右新](finance-390.jpg) | [左舊右新](finance-844.jpg) |
| 研究中心三角龍及海月水母 | [上舊下新](research-390.jpg) | [上舊下新](research-844.jpg) |

管理、財務對照圖取自在調整教學提示插入位置之前的開發版本。研究狀態原先在清單底部，現在跟清單分開捲動。[小螢幕大字](research-large.jpg) 的 568 × 320 仍需要捲動查看完整進度和操作，軟鍵盤、螢幕閱讀器及 iPhone 實機待驗。

在有顯示器的環境執行以下指令，請使用獨立的測試資料夾。前兩個工具逐頁切換並擷取預設捲動位置，第三個工具選取兩種研究目標。這些擷取使用遊戲內介面函式。

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot -s tools/remaster_management.gd -- /tmp/management
godot -s tools/remaster_management.gd -- /tmp/finance --finance
godot -s tools/remaster_research.gd -- /tmp/research
godot --headless -s tests/office_actions.gd
godot --headless -s tests/management_layout.gd
```

原生測試涵蓋四個尺寸、兩種字級、員工教學提示出現前後的分頁位置、財務切頁、研究搜尋、無結果及預算重載。透過按鈕訊號與函式驗證，尚須另測完整交易、研究完成和真實觸控。

## 單執行緒 Web 回放

本機匯出後以 HTTP 服務掛在本機根目錄，執行 `python tools/remaster_web.py 8191 /tmp/replay --office`。Chromium SwiftShader 觸控模擬，21 張截圖，退出碼 0，逐頁核對下列畫面。第一次點選員工後提示插入分頁上方，原位置會開錯頁。[誤點修正前後](tap.jpg) 上排為警告、員工，下排為相同座標修正後的族群、保育。

1. [直向](web-390.jpg) 從匯入 demo.pond 進園，打開管理，篩選恐龍、動物，點員工、族群、保育，開關工具。
2. [橫向](web-844.jpg) 由保育旋轉，切氣候、動物，點栗子後回到園區近景和狀態卡。此路徑未測財務與研究觸控。

Godot 4.7.2 headless 分批執行 tests 下的 office_actions、phase27、phase52、phase49、remaster、management_layout、phase28、phase47、phase21、phase23、phase25，各自使用獨立的 XDG_DATA_HOME。11 套回傳 0，共 1229 個 PASS，未發現 FAIL、ERROR 或 SCRIPT ERROR。屬於受影響模組回歸，尚未跑發布全套。

<p align="center"><img src="../images/icon.png" width="128" alt=""></p>
<h1 align="center">One Eye Open</h1>
<p align="center">闔上 MacBook，該工作時繼續工作，該睡覺時好好睡覺。<br>
免費、開放原始碼。</p>
<p align="center"><a href="../../README.md">English</a> ·
<a href="README.zh-CN.md">简体中文</a> ·
<b>繁體中文</b> ·
<a href="README.ja.md">日本語</a> ·
<a href="README.ko.md">한국어</a> ·
<a href="README.es.md">Español</a> ·
<a href="README.fr.md">Français</a> ·
<a href="README.de.md">Deutsch</a> ·
<a href="README.pt-BR.md">Português (Brasil)</a> ·
<a href="README.ru.md">Русский</a></p>

One Eye Open（睜一隻眼）是 MacBook 的選單列小工具。不用手動開啟，也不用設定時間，它會看你的 Mac 目前用什麼供電，自己決定：

| | 闔上螢幕後 |
|---|---|
| **接著電源** | 不睡。下載、編譯、AI 寫程式都會繼續，也還能從遠端連到這台 Mac。 |
| **使用電池** | 只有 [Claude Code](https://claude.com/claude-code) 或 [Codex](https://openai.com/codex/) 在工作時才不睡，同時關閉螢幕並開啟低耗電模式。AI 安靜滿 10 分鐘就會睡。 |

使用電池時，電量低於 20% 或機器太熱，也會去睡。睡著以後，在你打開螢幕或接上電源之前都會一直睡，不會在包包裡自己醒來。

<p align="center"><img src="../images/menu.png" width="606" alt="選單，以及可以更改電量下限和安靜時間的 On Battery 子選單"></p>

## 安裝

1. 從[最新版本](https://github.com/bluespotato/one-eye-open/releases/latest)下載 **One-Eye-Open-1.0.0.zip**，然後按兩下解壓縮。
2. 把 **One Eye Open** 拖進「**應用程式**」檔案夾。
3. 打開它。第一次會被 macOS 擋下，解決方法見下方。
4. 按一下 **Install**，輸入密碼。這一步會安裝控制睡眠的背景程式。

需要 macOS 14 或以上版本的 MacBook。已在 macOS 15、26、27 上測試，14 沒有測試過。App 的介面是英文。

### 第一次打開

這個 app 沒有經過 Apple 公證（公證需要付費的開發者帳號），所以 macOS 會說無法驗證它。這樣打開：

1. 按「**完成**」關閉訊息。
2. 前往「**系統設定 → 隱私權與安全性**」，往下捲動。
3. 在提到 One Eye Open 的訊息旁，按「**強制打開**」，再用密碼或 Touch ID 確認。

每次下載只需要做一次。如果不放心，可以自己編譯。

### 自己編譯

需要 Xcode，或只安裝命令列工具（`xcode-select --install`）。

```sh
git clone https://github.com/bluespotato/one-eye-open.git
cd one-eye-open
./build.sh
open build
```

然後把 app 拖進「應用程式」。自己編譯的 app 不會被擋。

## 使用

**按一下**圖像：暫停或恢復。**按右鍵**：查看狀態和選項。

| 圖像 | 意思 |
|---|---|
| <img src="../images/state-active.png" width="64" alt="MacBook 加閃電"> | 接著電源，闔上不睡。 |
| <img src="../images/state-batteryAwake.png" width="64" alt="MacBook 加星光"> | 使用電池，AI 正在工作，闔上不睡。 |
| <img src="../images/state-armed.png" width="64" alt="MacBook"> | 使用電池，AI 沒在工作，正常睡眠。 |
| <img src="../images/state-paused.png" width="64" alt="MacBook 加月亮"> | 已暫停，正常睡眠。要再按一下才會恢復，重新開機也一樣。 |
| <img src="../images/state-stuckAwake.png" width="64" alt="MacBook 加警告標誌"> | Mac 的狀態和應有的不一樣，按右鍵看原因。 |
| <img src="../images/state-needsSetup.png" width="64" alt="MacBook 加齒輪"> | 背景程式還沒安裝，按一下開始安裝。 |

在選單的 **On Battery** 裡可以更改電量下限和安靜時間，也可以關閉「使用電池時不睡」。

**Quit** 只會移除圖像，背景程式仍在運作。想讓它停下，請暫停或解除安裝。

### 外接裝置

Mac 睡著以後，外接硬碟可能還在耗電。在開發這個工具的 MacBook Pro 上，一顆 SSD 在睡眠時約用 0.9 W，六小時耗掉 7% 到 8% 的電量。

所以只要有 USB-C 裝置在用電，選單就會顯示用了多少瓦。如果要在使用電池時闔上螢幕，請先退出硬碟再拔掉。顯示的是此刻的用電量，睡眠時可能更低。有些 Mac 不提供這個數字，那一行就不會出現。

### 解除安裝

在圖像上按右鍵，選擇 **Uninstall…**，然後把 app 丟到垃圾桶。

如果已經先刪除 app，背景程式會發現，並讓 Mac 恢復正常睡眠。要完全移除：

```sh
sudo launchctl bootout system/io.github.bluespotato.one-eye-open.helper
sudo rm -r "/Library/Application Support/One Eye Open" /Library/LaunchDaemons/io.github.bluespotato.one-eye-open.helper.plist /var/log/one-eye-open.log
```

## 使用前要知道

- **發熱。** 闔著螢幕工作的 MacBook 會變熱。盡量保持通風，AI 在工作時不要塞進很緊的保護套。過熱保護只是最後一道防線。
- **接著電源就完全不睡**，打開螢幕時也一樣，但螢幕仍會照常關閉。想讓接著電源的 Mac 睡眠，請先暫停 One Eye Open。
- **怎樣算「在工作」。** 它看的是 Claude Code 和 Codex 紀錄檔裡最後一則訊息的時間，以及 Claude Code 背景任務的輸出。
  - 一個指令如果安靜地執行超過安靜時間，會被當成已經結束。常跑長時間編譯的話，請把安靜時間調長。
  - Claude Code 留在背景的開發伺服器（dev server），只要一直有輸出就算在工作。使用電池闔上螢幕前先停掉它。
  - 只看預設的檔案夾（`~/.claude`、`~/.codex`），用 `CLAUDE_CONFIG_DIR` 或 `CODEX_HOME` 改過的位置看不到。
- **其他 AI 工具**目前還無法辨識。接著電源時沒有差別。
- **類似的 app** 一次只用一個。除了暫停時，One Eye Open 每 5 秒會把睡眠設定改回應有的樣子。
- **每台 Mac 一位使用者。** 背景程式只看安裝者的紀錄檔。

## 它在你的 Mac 上執行什麼

控制睡眠需要管理者權限，所以你應該知道裝了什麼：

- **背景程式**（[helper.sh](../../helper/helper.sh)）是一個附註解的 shell script，以 root 身分執行。它每 5 秒檢查一次供電、螢幕開闔、電量、溫度，使用電池時再看 AI 的紀錄檔。它只改兩個設定：`pmset disablesleep` 和低耗電模式，停止時都會改回去。
- **App** 只有圖像和選單。它把你的選擇寫進 `~/.one-eye-open`，由背景程式讀取。
- **不會有任何資料離開你的 Mac。** 兩個部分都不使用網路，從 AI 紀錄檔只取最後一則訊息的時間。
- **紀錄檔**在 `/var/log/one-eye-open.log`，寫著什麼時候、為什麼阻擋或允許睡眠。

[測試](../../tests)不需要 root，也不會更動系統。每次修改程式，還會在全新的 Mac 上實際安裝、使用、移除一遍，涵蓋 macOS 15 和 26、Apple 晶片和 Intel。那些機器沒有螢幕蓋和電池，所以真正闔上螢幕只在一台 MacBook Pro 上手動試過。

## 其他選擇

這類好用的 app 很多。想要定時或手動開關，可以試試 [Insomnia](https://github.com/krishhgg/Insomnia)；如果你用其他 AI 程式工具，[Double Shot](https://github.com/noahelhadedy/double-shot) 認得更多。

## 關於翻譯

這份翻譯由 AI 完成，內容以[英文版](../../README.md)為準。如果有不通順或錯誤的地方，歡迎開 issue 告訴我們。

## 授權

[MIT](../../LICENSE)

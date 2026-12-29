<p align="center"><img src="../images/icon.png" width="128" alt=""></p>
<h1 align="center">One Eye Open</h1>
<p align="center">合上 MacBook，该干活时继续干活，该睡觉时好好睡觉。<br>
免费、开源。</p>
<p align="center"><a href="../../README.md">English</a> ·
<b>简体中文</b> ·
<a href="README.zh-TW.md">繁體中文</a> ·
<a href="README.ja.md">日本語</a> ·
<a href="README.ko.md">한국어</a> ·
<a href="README.es.md">Español</a> ·
<a href="README.fr.md">Français</a> ·
<a href="README.de.md">Deutsch</a> ·
<a href="README.pt-BR.md">Português (Brasil)</a> ·
<a href="README.ru.md">Русский</a></p>

One Eye Open（睁一只眼）是一个 MacBook 菜单栏小工具。不用手动打开，也不用设定时，它会看你的 Mac 正在用什么供电，自己决定：

| | 合上盖子后 |
|---|---|
| **插着电** | 不睡。下载、编译、AI 写代码都继续，也还能远程连上这台 Mac。 |
| **用电池** | 只有 [Claude Code](https://claude.com/claude-code) 或 [Codex](https://openai.com/codex/) 在干活时才不睡，同时关掉屏幕、打开低电量模式。AI 安静满 10 分钟就睡。 |

用电池时，电量低于 20% 或者机器太热，也会去睡。睡下以后，不开盖、不插电就不会再醒，不用担心它在包里自己醒过来。

<p align="center"><img src="../images/menu.png" width="606" alt="右键菜单，以及可以改电量下限和安静时间的 On Battery 子菜单"></p>

## 安装

1. 在[最新版本](https://github.com/bluespotato/one-eye-open/releases/latest)页面下载 **One-Eye-Open-1.0.0.zip**，双击解压。
2. 把 **One Eye Open** 拖进「应用程序」（Applications）文件夹。
3. 打开它。第一次会被 macOS 拦住，解决办法见下面。
4. 点 **Install**，输入开机密码。这一步会装上控制睡眠的后台程序。

需要一台 MacBook，系统是 macOS 14 或更新。在 macOS 15、26、27 上测试过，14 没有测过。app 的界面是英文。

### 第一次打开

这个 app 没有经过苹果公证（公证需要付费的开发者账号），所以 macOS 会提示无法验证。这样打开：

1. 点 **完成**（Done）关掉提示。
2. 打开 **系统设置 → 隐私与安全**（System Settings → Privacy & Security），往下滚。
3. 在提到 One Eye Open 的那一行旁边，点 **仍要打开**（Open Anyway），再用密码或触控 ID 确认。

每次下载只需要做一次。不放心的话，可以自己编译。

### 自己编译

需要 Xcode，或者只装命令行工具（`xcode-select --install`）。

```sh
git clone https://github.com/bluespotato/one-eye-open.git
cd one-eye-open
./build.sh
open build
```

然后把 app 拖进「应用程序」。自己编译的 app 不会被拦。

## 使用

**左键点**图标：暂停或恢复。**右键点**图标：看状态、改设置。

| 图标 | 意思 |
|---|---|
| <img src="../images/state-active.png" width="64" alt="MacBook 加闪电"> | 插着电，合盖不睡。 |
| <img src="../images/state-batteryAwake.png" width="64" alt="MacBook 加星光"> | 用电池，AI 正在干活，合盖不睡。 |
| <img src="../images/state-armed.png" width="64" alt="MacBook"> | 用电池，AI 没在干活，合盖正常睡。 |
| <img src="../images/state-paused.png" width="64" alt="MacBook 加月亮"> | 已暂停，合盖正常睡。再点一次才恢复，重启也不会自己恢复。 |
| <img src="../images/state-stuckAwake.png" width="64" alt="MacBook 加感叹号"> | 实际情况和应有的不一样，右键看原因。 |
| <img src="../images/state-needsSetup.png" width="64" alt="MacBook 加齿轮"> | 后台程序还没装，点一下开始安装。 |

菜单里的 **On Battery** 可以改电量下限和安静时间，也可以关掉「用电池时不睡」。

**Quit** 只是去掉图标，后台程序还在工作。想让它停下，请暂停或卸载。

### Attached devices

**外接设备**：Mac 睡着以后，外接硬盘可能还在耗电。在开发这个工具的 MacBook Pro 上，一块 SSD 在睡眠时大约用 0.9 W，六个小时耗掉 7% 到 8% 的电量。

所以只要有 USB-C 设备在用电，菜单里就会显示用了多少瓦。如果要在用电池时合盖，请先推出硬盘再拔掉。显示的是此刻的耗电，睡眠时可能更低。有的 Mac 读不到这个数，那一行就不会出现。

### 卸载

右键图标，选 **Uninstall…**，然后把 app 移到废纸篓。

如果已经先删了 app，后台程序会发现，并让 Mac 恢复正常睡眠。要彻底删干净：

```sh
sudo launchctl bootout system/io.github.bluespotato.one-eye-open.helper
sudo rm -r "/Library/Application Support/One Eye Open" /Library/LaunchDaemons/io.github.bluespotato.one-eye-open.helper.plist /var/log/one-eye-open.log
```

## 使用前要知道

- **发热**：合着盖干活的 MacBook 会热。尽量让它通风，AI 在干活时别塞进很紧的内胆包。过热保护只是最后一道防线。
- **插着电就完全不睡**，开着盖也一样，屏幕还是会照常关。想让插着电的 Mac 睡觉，先暂停 One Eye Open。
- **怎样算「在干活」**：看 Claude Code 和 Codex 日志里最后一条消息的时间，以及 Claude Code 后台任务的输出。
  - 如果一条命令安静地跑了很久，超过安静时间就会被当成干完了。经常跑长时间编译的话，把安静时间调长一些。
  - Claude Code 留在后台的开发服务器（dev server），只要一直有输出就算在干活。用电池合盖前先关掉它。
  - 只看默认的文件夹（`~/.claude`、`~/.codex`），用 `CLAUDE_CONFIG_DIR` 或 `CODEX_HOME` 改过位置的看不到。
- **其他 AI 工具**目前还认不出来。插着电时没有影响。
- **同类工具只开一个**。除了暂停的时候，One Eye Open 每 5 秒都会把睡眠设置改回它认为对的样子。
- **每台 Mac 只看一个用户**：谁安装的，就看谁的日志。

## 它在你的 Mac 上装了什么

控制睡眠需要管理员权限，所以应该让你知道装的是什么：

- **后台程序**（[helper.sh](../../helper/helper.sh)）是一个带注释的脚本，以 root 身份运行。它每 5 秒看一次供电、盖子、电量、温度，用电池时再看 AI 的日志。它只改两个设置：`pmset disablesleep` 和低电量模式，停止时都会改回去。
- **app** 只负责图标和菜单，把你的选择写进 `~/.one-eye-open`，由后台程序读取。
- **不联网**。两个部分都不使用网络，从 AI 日志里只取最后一条消息的时间。
- **日志**在 `/var/log/one-eye-open.log`，写着什么时候、为什么挡住或放开了睡眠。

[测试](../../tests)不需要 root，也不会改动你的系统。每次改代码，还会在全新的 Mac 上真的安装、使用、卸载一遍，覆盖 macOS 15 和 26、Apple 芯片和 Intel。那些机器没有盖子和电池，所以真正的合盖只在一台 MacBook Pro 上手动试过。

## 其他选择

这类工具有很多好用的。想要定时或手动开关，可以试试 [Insomnia](https://github.com/krishhgg/Insomnia)；如果你用别的 AI 编程工具，[Double Shot](https://github.com/noahelhadedy/double-shot) 认识得更多。

## 许可证

[MIT](../../LICENSE)

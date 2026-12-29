<p align="center"><img src="docs/images/icon.png" width="128" alt=""></p>
<h1 align="center">One Eye Open</h1>
<p align="center">Close your MacBook. It keeps working when it should, and sleeps when it shouldn't.<br>
Free and open source.</p>
<p align="center"><b>English</b> ·
<a href="docs/readme/README.zh-CN.md">简体中文</a> ·
<a href="docs/readme/README.zh-TW.md">繁體中文</a> ·
<a href="docs/readme/README.ja.md">日本語</a> ·
<a href="docs/readme/README.ko.md">한국어</a> ·
<a href="docs/readme/README.es.md">Español</a> ·
<a href="docs/readme/README.fr.md">Français</a> ·
<a href="docs/readme/README.de.md">Deutsch</a> ·
<a href="docs/readme/README.pt-BR.md">Português (Brasil)</a> ·
<a href="docs/readme/README.ru.md">Русский</a></p>

One Eye Open is a small menu bar app for MacBooks. There is nothing to switch on and no timer to set. It looks at how your Mac is powered and decides by itself:

| | Lid closed |
|---|---|
| **Plugged in** | Stays awake. Downloads, builds and coding agents keep going, and you can still reach the Mac remotely. |
| **On battery** | Stays awake only while [Claude Code](https://claude.com/claude-code) or [Codex](https://openai.com/codex/) is working, with the screen off and Low Power Mode on. When the agent has been quiet for 10 minutes, it sleeps. |

On battery it also sleeps when the charge drops below 20% or the Mac gets hot. Once asleep, it stays asleep until you open the lid or plug it in, so it doesn't wake up in your bag.

<p align="center"><img src="docs/images/menu.png" width="606" alt="The menu, and the On Battery submenu with the battery limit and the quiet time"></p>

## Install

1. Download **One-Eye-Open-1.0.0.zip** from the [latest release](https://github.com/bluespotato/one-eye-open/releases/latest) and open it.
2. Drag **One Eye Open** into your **Applications** folder.
3. Open it. macOS blocks it the first time, see below.
4. Click **Install** and enter your password. This installs the background helper that controls sleep.

You need a MacBook with macOS 14 or later. It is tested on macOS 15, 26 and 27, not on 14.

### First launch

The app is not notarized: that requires a paid Apple developer account. So macOS says it could not verify the app. To open it anyway:

1. Close that message with **Done**.
2. Go to **System Settings → Privacy & Security** and scroll down.
3. Next to the message about One Eye Open, click **Open Anyway**, then confirm with your password or Touch ID.

You only do this once per download. If you would rather not, build it yourself.

### Build it yourself

This needs Xcode or its Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/bluespotato/one-eye-open.git
cd one-eye-open
./build.sh
open build
```

Then drag the app into Applications. An app you built yourself is not blocked.

## Use

**Click** the icon to pause or resume. **Right-click** it for status and options.

| Icon | Meaning |
|---|---|
| <img src="docs/images/state-active.png" width="64" alt="MacBook with a lightning bolt"> | Plugged in. Stays awake with the lid closed. |
| <img src="docs/images/state-batteryAwake.png" width="64" alt="MacBook with sparkles"> | On battery, and an agent is working. Stays awake with the lid closed. |
| <img src="docs/images/state-armed.png" width="64" alt="MacBook"> | On battery, no agent working. Sleeps normally. |
| <img src="docs/images/state-paused.png" width="64" alt="MacBook with a moon"> | Paused. Sleeps normally until you click again, even after a restart. |
| <img src="docs/images/state-stuckAwake.png" width="64" alt="MacBook with a warning sign"> | The Mac is not doing what it should. Right-click to see why. |
| <img src="docs/images/state-needsSetup.png" width="64" alt="MacBook with a gear"> | The helper is not installed yet. Click to set it up. |

Under **On Battery** in the menu you can change the battery limit and the quiet time, or turn off staying awake on battery.

**Quit** only removes the icon; the helper keeps working. To stop it, pause it or uninstall it.

### Attached devices

An external drive can keep drawing power while your Mac sleeps. On the MacBook Pro this was made on, one SSD used about 0.9 W during sleep, which cost 7 to 8% of the battery in six hours.

So when something attached over USB-C draws power, the menu shows how much. If you are going to close the lid on battery, eject the drive and unplug it first. The number is what the device uses right now; it can be lower during sleep. Not every Mac reports it, and then the line is missing.

### Uninstall

Right-click the icon, choose **Uninstall…**, then move the app to the Trash.

If you have already deleted the app, the helper notices and lets your Mac sleep normally. To remove it completely:

```sh
sudo launchctl bootout system/io.github.bluespotato.one-eye-open.helper
sudo rm -r "/Library/Application Support/One Eye Open" /Library/LaunchDaemons/io.github.bluespotato.one-eye-open.helper.plist /var/log/one-eye-open.log
```

## Good to know

- **Heat.** A closed MacBook that is working gets warm. Give it air when you can, and don't put it in a tight sleeve while an agent is running. The heat limit is a safety net, not a plan.
- **Plugged in means no sleep at all**, with the lid open too. The screen still turns off as usual. To put a plugged-in Mac to sleep, pause One Eye Open first.
- **What counts as working.** One Eye Open looks at the time of the last message in Claude Code's and Codex's logs, and at output from Claude Code's background tasks.
  - A single command that runs silently for longer than the quiet time counts as finished. If you run long builds, raise the quiet time.
  - A dev server that Claude Code left running in the background counts as working for as long as it keeps printing. Stop it before you close the lid on battery.
  - Only the default folders are watched (`~/.claude`, `~/.codex`), not ones moved with `CLAUDE_CONFIG_DIR` or `CODEX_HOME`.
- **Other agents** are not recognized yet. Plugged in, that makes no difference.
- **Similar apps.** Use only one at a time. One Eye Open sets sleep back to what it should be every 5 seconds, except while it is paused.
- **One user per Mac.** The helper watches the logs of the user who installed it.

## What runs on your Mac

Controlling sleep needs administrator rights, so you should know what you are installing:

- **The helper** ([helper.sh](helper/helper.sh)) is one commented shell script that runs as root. Every 5 seconds it checks the power source, lid, battery, temperature and, on battery, the agent logs. It changes two settings, `pmset disablesleep` and Low Power Mode, and puts both back when it stops.
- **The app** is only the icon and menu. It writes your choices to `~/.one-eye-open`, where the helper reads them.
- **Nothing leaves your Mac.** Neither part uses the network. From the agent logs it takes only the time of the last message.
- **The log** at `/var/log/one-eye-open.log` says when and why sleep was blocked or allowed.

[The tests](tests) run without root and change nothing. Every change is also installed, used and removed on clean Macs with macOS 15 and 26, on Apple silicon and Intel. Those machines have no lid and no battery, so closing the lid has only been tried by hand, on a MacBook Pro.

## Alternatives

There are many good apps for this. If you want timers or to switch it on by hand, try [Insomnia](https://github.com/krishhgg/Insomnia). If you use other coding agents, [Double Shot](https://github.com/noahelhadedy/double-shot) knows more of them.

## License

[MIT](LICENSE)

<p align="center"><img src="../images/icon.png" width="128" alt=""></p>
<h1 align="center">One Eye Open</h1>
<p align="center">MacBook을 닫아도 일해야 할 때는 계속 일하고, 아닐 때는 제대로 잠듭니다.<br>
무료 오픈 소스입니다.</p>
<p align="center"><a href="../../README.md">English</a> ·
<a href="README.zh-CN.md">简体中文</a> ·
<a href="README.zh-TW.md">繁體中文</a> ·
<a href="README.ja.md">日本語</a> ·
<b>한국어</b> ·
<a href="README.es.md">Español</a> ·
<a href="README.fr.md">Français</a> ·
<a href="README.de.md">Deutsch</a> ·
<a href="README.pt-BR.md">Português (Brasil)</a> ·
<a href="README.ru.md">Русский</a></p>

One Eye Open은 MacBook용 작은 메뉴 막대 앱입니다. 직접 켤 필요도, 타이머를 맞출 필요도 없습니다. Mac이 어떤 전원을 쓰는지 보고 스스로 결정합니다.

| | 덮개를 닫았을 때 |
|---|---|
| **전원 연결됨** | 잠들지 않습니다. 다운로드, 빌드, 코딩 에이전트가 계속 실행되고 원격으로도 접속할 수 있습니다. |
| **배터리 사용 중** | [Claude Code](https://claude.com/claude-code)나 [Codex](https://openai.com/codex/)가 작업하는 동안에만 잠들지 않습니다. 이때 화면은 끄고 저전력 모드를 켭니다. 에이전트가 10분 동안 조용하면 잠듭니다. |

배터리를 쓸 때는 잔량이 20% 아래로 떨어지거나 Mac이 뜨거워져도 잠듭니다. 한번 잠들면 덮개를 열거나 전원을 연결할 때까지 계속 잠들어 있으므로, 가방 안에서 저절로 깨어나지 않습니다.

<p align="center"><img src="../images/menu.png" width="606" alt="메뉴, 그리고 배터리 하한과 대기 시간을 바꿀 수 있는 On Battery 하위 메뉴"></p>

## 설치

1. [최신 릴리스](https://github.com/bluespotato/one-eye-open/releases/latest)에서 **One-Eye-Open-1.0.0.zip**을 다운로드해 엽니다.
2. **One Eye Open**을 **응용 프로그램** 폴더로 드래그합니다.
3. 앱을 엽니다. 처음에는 macOS가 차단합니다. 해결 방법은 아래에 있습니다.
4. **Install**을 클릭하고 암호를 입력합니다. 잠자기를 제어하는 백그라운드 도우미가 설치됩니다.

macOS 14 이상의 MacBook이 필요합니다. macOS 15, 26, 27에서 테스트했으며 14에서는 테스트하지 않았습니다. 앱 화면은 영어로 표시됩니다.

### 처음 열 때

이 앱은 Apple의 공증을 받지 않았습니다. 공증에는 유료 개발자 계정이 필요하기 때문입니다. 그래서 macOS가 앱을 확인할 수 없다고 표시합니다. 다음과 같이 열 수 있습니다.

1. **완료**를 눌러 메시지를 닫습니다.
2. **시스템 설정 → 개인정보 보호 및 보안**으로 가서 아래로 스크롤합니다.
3. One Eye Open에 관한 메시지 옆의 **그래도 열기**를 클릭한 다음, 암호나 Touch ID로 확인합니다.

다운로드할 때마다 한 번만 하면 됩니다. 꺼려진다면 직접 빌드해도 됩니다.

### 직접 빌드하기

Xcode 또는 명령어 라인 도구(`xcode-select --install`)가 필요합니다.

```sh
git clone https://github.com/bluespotato/one-eye-open.git
cd one-eye-open
./build.sh
open build
```

그런 다음 앱을 응용 프로그램으로 드래그합니다. 직접 빌드한 앱은 차단되지 않습니다.

## 사용법

아이콘을 **클릭**하면 일시정지하거나 다시 시작합니다. **오른쪽 클릭**하면 상태와 옵션이 나옵니다.

| 아이콘 | 의미 |
|---|---|
| <img src="../images/state-active.png" width="64" alt="번개가 있는 MacBook"> | 전원 연결됨. 덮개를 닫아도 잠들지 않습니다. |
| <img src="../images/state-batteryAwake.png" width="64" alt="반짝임이 있는 MacBook"> | 배터리 사용 중이며 에이전트가 작업 중. 덮개를 닫아도 잠들지 않습니다. |
| <img src="../images/state-armed.png" width="64" alt="MacBook"> | 배터리 사용 중이며 작업 중인 에이전트 없음. 평소처럼 잠듭니다. |
| <img src="../images/state-paused.png" width="64" alt="달이 있는 MacBook"> | 일시정지됨. 재시동한 뒤에도 다시 클릭할 때까지 평소처럼 잠듭니다. |
| <img src="../images/state-stuckAwake.png" width="64" alt="경고 표시가 있는 MacBook"> | Mac이 원래 상태와 다르게 동작하고 있습니다. 오른쪽 클릭해 이유를 확인하세요. |
| <img src="../images/state-needsSetup.png" width="64" alt="톱니바퀴가 있는 MacBook"> | 도우미가 아직 설치되지 않았습니다. 클릭해 설치하세요. |

메뉴의 **On Battery**에서 배터리 하한과 대기 시간을 바꾸거나, 배터리 사용 중 잠들지 않는 기능을 끌 수 있습니다.

**Quit**은 아이콘만 없앨 뿐 도우미는 계속 실행됩니다. 멈추려면 일시정지하거나 제거하세요.

### 연결된 기기

외장 드라이브는 Mac이 잠든 동안에도 전력을 계속 쓸 수 있습니다. 이 앱을 만든 MacBook Pro에서는 SSD 하나가 잠자기 중 약 0.9 W를 써서 6시간 동안 배터리의 7~8%를 소모했습니다.

그래서 USB-C로 연결된 기기가 전력을 쓰면 메뉴에 그 양이 표시됩니다. 배터리 사용 중에 덮개를 닫으려면 먼저 드라이브를 추출한 뒤 분리하세요. 표시되는 값은 현재 사용량이며, 잠자기 중에는 더 낮을 수 있습니다. 이 값을 제공하지 않는 Mac에서는 해당 줄이 나타나지 않습니다.

### 제거

아이콘을 오른쪽 클릭해 **Uninstall…** 을 선택한 다음, 앱을 휴지통으로 옮깁니다.

앱을 이미 삭제했다면 도우미가 이를 알아차리고 Mac이 평소처럼 잠들게 합니다. 완전히 제거하려면 다음을 실행하세요.

```sh
sudo launchctl bootout system/io.github.bluespotato.one-eye-open.helper
sudo rm -r "/Library/Application Support/One Eye Open" /Library/LaunchDaemons/io.github.bluespotato.one-eye-open.helper.plist /var/log/one-eye-open.log
```

## 알아 둘 점

- **발열.** 덮개를 닫은 채 작업하는 MacBook은 뜨거워집니다. 되도록 통풍이 되게 하고, 에이전트가 실행 중일 때는 꽉 끼는 파우치에 넣지 마세요. 온도 제한은 마지막 안전장치일 뿐입니다.
- **전원이 연결되어 있으면 전혀 잠들지 않습니다.** 덮개가 열려 있을 때도 마찬가지입니다. 화면은 평소처럼 꺼집니다. 전원에 연결된 Mac을 재우려면 먼저 One Eye Open을 일시정지하세요.
- **"작업 중"의 기준.** Claude Code와 Codex 로그의 마지막 메시지 시각과 Claude Code 백그라운드 작업의 출력을 봅니다.
  - 명령 하나가 대기 시간보다 오래 아무 출력 없이 실행되면 끝난 것으로 봅니다. 긴 빌드를 돌린다면 대기 시간을 늘리세요.
  - Claude Code가 백그라운드에 켜 둔 개발 서버는 출력이 계속되는 한 작업 중으로 봅니다. 배터리 사용 중에 덮개를 닫기 전에 종료하세요.
  - 기본 폴더(`~/.claude`, `~/.codex`)만 확인합니다. `CLAUDE_CONFIG_DIR`나 `CODEX_HOME`으로 옮긴 폴더는 확인하지 않습니다.
- **다른 에이전트**는 아직 인식하지 못합니다. 전원이 연결되어 있으면 차이가 없습니다.
- **비슷한 앱**은 한 번에 하나만 쓰세요. One Eye Open은 일시정지 상태가 아니면 5초마다 잠자기 설정을 원래 있어야 할 상태로 되돌립니다.
- **Mac 한 대에 사용자 한 명.** 도우미는 설치한 사용자의 로그만 봅니다.

## Mac에서 실행되는 것

잠자기를 제어하려면 관리자 권한이 필요하므로, 무엇을 설치하는지 알려 드립니다.

- **도우미**([helper.sh](../../helper/helper.sh))는 주석이 달린 셸 스크립트 하나이며 root로 실행됩니다. 5초마다 전원, 덮개, 배터리, 온도를 확인하고, 배터리 사용 중에는 에이전트 로그도 확인합니다. 바꾸는 설정은 `pmset disablesleep`과 저전력 모드 두 가지뿐이며, 멈출 때 둘 다 되돌립니다.
- **앱**은 아이콘과 메뉴뿐입니다. 선택한 내용을 `~/.one-eye-open`에 저장하면 도우미가 읽습니다.
- **어떤 정보도 Mac 밖으로 나가지 않습니다.** 둘 다 네트워크를 쓰지 않습니다. 에이전트 로그에서는 마지막 메시지의 시각만 읽습니다.
- **로그**는 `/var/log/one-eye-open.log`에 있으며, 언제 왜 잠자기를 막거나 허용했는지 기록됩니다.

[테스트](../../tests)는 root 없이 실행되며 시스템을 바꾸지 않습니다. 또한 변경할 때마다 macOS 15와 26, Apple Silicon과 Intel의 깨끗한 Mac에서 실제로 설치하고 사용하고 제거해 봅니다. 그 Mac들에는 덮개와 배터리가 없어서, 실제로 덮개를 닫는 테스트는 MacBook Pro 한 대에서 직접 해 본 것이 전부입니다.

## 다른 앱

이런 용도의 좋은 앱이 많습니다. 타이머나 수동 전환을 원한다면 [Insomnia](https://github.com/krishhgg/Insomnia)를, 다른 코딩 에이전트를 쓴다면 더 많은 에이전트를 지원하는 [Double Shot](https://github.com/noahelhadedy/double-shot)을 써 보세요.

## 번역 안내

이 번역은 AI로 작성했으며, [영어판](../../README.md)이 기준입니다. 어색하거나 틀린 부분이 있으면 issue로 알려 주세요.

## 라이선스

[MIT](../../LICENSE)

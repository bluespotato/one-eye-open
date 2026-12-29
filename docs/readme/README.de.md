<p align="center"><img src="../images/icon.png" width="128" alt=""></p>
<h1 align="center">One Eye Open</h1>
<p align="center">Klapp dein MacBook zu. Es arbeitet weiter, wenn es soll, und schläft, wenn nicht.<br>
Kostenlos und Open Source.</p>
<p align="center"><a href="../../README.md">English</a> ·
<a href="README.zh-CN.md">简体中文</a> ·
<a href="README.zh-TW.md">繁體中文</a> ·
<a href="README.ja.md">日本語</a> ·
<a href="README.ko.md">한국어</a> ·
<a href="README.es.md">Español</a> ·
<a href="README.fr.md">Français</a> ·
<b>Deutsch</b> ·
<a href="README.pt-BR.md">Português (Brasil)</a> ·
<a href="README.ru.md">Русский</a></p>

One Eye Open ist eine kleine Menüleisten-App für MacBooks. Du musst nichts einschalten und keinen Timer stellen. Sie sieht nach, woher dein Mac seinen Strom bekommt, und entscheidet selbst:

| | Deckel zu |
|---|---|
| **Am Netzteil** | Bleibt wach. Downloads, Builds und Coding-Agents laufen weiter, und du erreichst den Mac auch aus der Ferne. |
| **Mit Batterie** | Bleibt nur wach, solange [Claude Code](https://claude.com/claude-code) oder [Codex](https://openai.com/codex/) arbeitet, mit ausgeschaltetem Bildschirm und Stromsparmodus. War der Agent 10 Minuten still, geht der Mac in den Ruhezustand. |

Mit Batterie schläft der Mac auch ein, wenn die Ladung unter 20 % fällt oder er heiß wird. Danach schläft er, bis du den Deckel öffnest oder das Netzteil anschließt. In der Tasche wacht er also nicht auf.

<p align="center"><img src="../images/menu.png" width="606" alt="Das Menü und das Untermenü On Battery mit Batteriegrenze und Ruhezeit"></p>

## Installation

1. Lade **One-Eye-Open-1.0.0.zip** vom [neuesten Release](https://github.com/bluespotato/one-eye-open/releases/latest) und öffne die Datei.
2. Ziehe **One Eye Open** in den Ordner **Programme**.
3. Öffne die App. Beim ersten Mal blockiert macOS sie, siehe unten.
4. Klicke auf **Install** und gib dein Passwort ein. Damit wird das Hilfsprogramm installiert, das den Ruhezustand steuert.

Du brauchst ein MacBook mit macOS 14 oder neuer. Getestet ist die App mit macOS 15, 26 und 27, nicht mit 14. Die App selbst ist auf Englisch.

### Erster Start

Die App ist nicht von Apple beglaubigt, denn dafür braucht man ein kostenpflichtiges Entwicklerkonto. Deshalb meldet macOS, dass sie nicht überprüft werden konnte. So öffnest du sie trotzdem:

1. Schließe die Meldung mit **Fertig**.
2. Öffne **Systemeinstellungen → Datenschutz & Sicherheit** und scrolle nach unten.
3. Klicke neben der Meldung zu One Eye Open auf **Dennoch öffnen** und bestätige mit deinem Passwort oder Touch ID.

Das ist nur einmal pro Download nötig. Wenn du das nicht möchtest, baue die App selbst.

### Selbst bauen

Dafür brauchst du Xcode oder dessen Befehlszeilenwerkzeuge (`xcode-select --install`).

```sh
git clone https://github.com/bluespotato/one-eye-open.git
cd one-eye-open
./build.sh
open build
```

Ziehe die App danach in „Programme“. Eine selbst gebaute App wird nicht blockiert.

## Benutzung

**Klicke** auf das Symbol, um zu pausieren oder fortzufahren. Mit einem **Rechtsklick** siehst du Status und Optionen.

| Symbol | Bedeutung |
|---|---|
| <img src="../images/state-active.png" width="64" alt="MacBook mit Blitz"> | Am Netzteil. Bleibt mit geschlossenem Deckel wach. |
| <img src="../images/state-batteryAwake.png" width="64" alt="MacBook mit Funkeln"> | Mit Batterie, ein Agent arbeitet. Bleibt mit geschlossenem Deckel wach. |
| <img src="../images/state-armed.png" width="64" alt="MacBook"> | Mit Batterie, kein Agent arbeitet. Schläft ganz normal. |
| <img src="../images/state-paused.png" width="64" alt="MacBook mit Mond"> | Pausiert. Schläft ganz normal, bis du wieder klickst, auch nach einem Neustart. |
| <img src="../images/state-stuckAwake.png" width="64" alt="MacBook mit Warnzeichen"> | Der Mac tut nicht, was er soll. Ein Rechtsklick zeigt den Grund. |
| <img src="../images/state-needsSetup.png" width="64" alt="MacBook mit Zahnrad"> | Das Hilfsprogramm ist noch nicht installiert. Klicke, um es einzurichten. |

Unter **On Battery** im Menü kannst du die Batteriegrenze und die Ruhezeit ändern oder das Wachbleiben mit Batterie ausschalten.

**Quit** entfernt nur das Symbol, das Hilfsprogramm läuft weiter. Um es anzuhalten, pausiere oder deinstalliere es.

### Angeschlossene Geräte

Ein externes Laufwerk kann auch im Ruhezustand weiter Strom ziehen. Auf dem MacBook Pro, auf dem diese App entstand, brauchte eine SSD im Ruhezustand etwa 0,9 W. Das kostete in sechs Stunden 7 bis 8 % der Batterie.

Wenn ein Gerät an USB-C Strom zieht, zeigt das Menü deshalb, wie viel. Willst du den Deckel mit Batterie schließen, wirf das Laufwerk vorher aus und zieh es ab. Die Zahl ist der aktuelle Verbrauch, im Ruhezustand kann er niedriger sein. Nicht jeder Mac liefert diesen Wert, dann fehlt die Zeile.

### Deinstallieren

Klicke mit der rechten Maustaste auf das Symbol, wähle **Uninstall…** und lege die App dann in den Papierkorb.

Hast du die App schon gelöscht, merkt das Hilfsprogramm es und lässt den Mac normal schlafen. So entfernst du alles:

```sh
sudo launchctl bootout system/io.github.bluespotato.one-eye-open.helper
sudo rm -r "/Library/Application Support/One Eye Open" /Library/LaunchDaemons/io.github.bluespotato.one-eye-open.helper.plist /var/log/one-eye-open.log
```

## Gut zu wissen

- **Wärme.** Ein geschlossenes MacBook, das arbeitet, wird warm. Gib ihm möglichst Luft und stecke es nicht in eine enge Hülle, solange ein Agent läuft. Die Temperaturgrenze ist ein Sicherheitsnetz, kein Plan.
- **Am Netzteil gibt es gar keinen Ruhezustand**, auch nicht mit offenem Deckel. Der Bildschirm geht wie gewohnt aus. Soll ein Mac am Netzteil schlafen, pausiere One Eye Open vorher.
- **Was als Arbeit zählt.** One Eye Open achtet auf die Zeit der letzten Nachricht in den Protokollen von Claude Code und Codex und auf Ausgaben von Hintergrundaufgaben von Claude Code.
  - Ein einzelner Befehl, der länger als die Ruhezeit nichts ausgibt, gilt als beendet. Bei langen Builds solltest du die Ruhezeit erhöhen.
  - Ein Entwicklungsserver, den Claude Code im Hintergrund laufen lässt, gilt als Arbeit, solange er etwas ausgibt. Beende ihn, bevor du den Deckel mit Batterie schließt.
  - Beobachtet werden nur die Standardordner (`~/.claude`, `~/.codex`), nicht solche, die mit `CLAUDE_CONFIG_DIR` oder `CODEX_HOME` verlegt wurden.
- **Andere Agents** werden noch nicht erkannt. Am Netzteil spielt das keine Rolle.
- **Ähnliche Apps.** Benutze immer nur eine. One Eye Open stellt den Ruhezustand alle 5 Sekunden wieder richtig ein, außer wenn es pausiert ist.
- **Ein Benutzer pro Mac.** Das Hilfsprogramm beobachtet die Protokolle der Person, die es installiert hat.

## Was auf deinem Mac läuft

Den Ruhezustand zu steuern erfordert Administratorrechte. Darum solltest du wissen, was du installierst:

- **Das Hilfsprogramm** ([helper.sh](../../helper/helper.sh)) ist ein einziges, kommentiertes Shell-Skript, das als root läuft. Alle 5 Sekunden prüft es Stromquelle, Deckel, Batterie, Temperatur und mit Batterie auch die Protokolle der Agents. Es ändert zwei Einstellungen, `pmset disablesleep` und den Stromsparmodus, und setzt beide zurück, wenn es endet.
- **Die App** ist nur das Symbol und das Menü. Sie schreibt deine Auswahl nach `~/.one-eye-open`, wo das Hilfsprogramm sie liest.
- **Nichts verlässt deinen Mac.** Keiner der beiden Teile nutzt das Netzwerk. Aus den Protokollen der Agents wird nur die Zeit der letzten Nachricht gelesen.
- **Das Protokoll** unter `/var/log/one-eye-open.log` zeigt, wann und warum der Ruhezustand verhindert oder erlaubt wurde.

[Die Tests](../../tests) laufen ohne root und ändern nichts. Außerdem wird jede Änderung auf frischen Macs mit macOS 15 und 26, mit Apple-Chip und Intel, installiert, benutzt und entfernt. Diese Geräte haben weder Deckel noch Batterie. Das Schließen des Deckels wurde deshalb nur von Hand auf einem MacBook Pro ausprobiert.

## Alternativen

Dafür gibt es viele gute Apps. Wenn du Timer oder einen Schalter möchtest, probiere [Insomnia](https://github.com/krishhgg/Insomnia). Wenn du andere Coding-Agents benutzt: [Double Shot](https://github.com/noahelhadedy/double-shot) kennt mehr davon.

## Zu dieser Übersetzung

Diese Übersetzung wurde mit KI erstellt, maßgeblich ist die [englische Fassung](../../README.md). Wenn etwas falsch klingt, öffne gern ein Issue.

## Lizenz

[MIT](../../LICENSE)

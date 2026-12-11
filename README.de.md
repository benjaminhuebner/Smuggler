<div align="center">

[English](README.md) · **Deutsch**

<img src="Docs/icon.png" width="128" alt="App-Symbol von Smuggler">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Docs/title-dark.png">
  <img src="Docs/title-light.png" alt="Smuggler" height="44">
</picture>

**Heruntergeladene Dateien aus der macOS-Quarantäne freigeben, ohne Terminal und ohne `xattr`.**

[![Lizenz: MIT](https://img.shields.io/badge/Lizenz-MIT-yellow?style=flat-square)](LICENSE) [![Plattform: macOS 26+](https://img.shields.io/badge/Plattform-macOS%2026%2B-blue?style=flat-square)](#installation) [![Swift 6](https://img.shields.io/badge/Swift-6-orange?style=flat-square)](#technik) [![Neueste Version](https://img.shields.io/github/v/release/benjaminhuebner/Smuggler?style=flat-square&color=orange&label=Version)](https://github.com/benjaminhuebner/Smuggler/releases/latest)

[Website](https://smuggler.benjaminhuebner.com) · [Warum](#warum-macos-deine-downloads-nicht-öffnet) · [Drei Wege](#drei-wege-die-quarantäne-aufzuheben) · [Was Smuggler ändert](#was-smuggler-ändert) · [Installation](#installation) · [Häufige Fragen](#häufige-fragen) · [Support](#support) · [Technik](#technik)

</div>

<img src="Docs/de/demo.webp" width="100%" alt="Vier heruntergeladene Dateien landen per Drag & Drop im Smuggler-Fenster. Das Absperrband um die Ablagezone färbt sich gelb. Wo die Dateien dagegen drücken, wölbt es sich nach innen und reißt auf. In der Zone steht „Loslassen, um die Quarantäne aufzuheben“. Jede Datei durchläuft einen kurzen Fortschrittsbalken, danach steht in jeder Zeile „Freigegeben – einsatzbereit“. Die Leiste am unteren Rand meldet „4 Objekte freigegeben“.">

**Smuggler ist eine kostenlose, quelloffene App für macOS, die das Attribut `com.apple.quarantine` von Dateien und Ordnern entfernt.** Wegen dieses Attributs öffnet macOS deine Downloads nur mit Rückfrage oder gar nicht. Zieh sie ins Fenster, klicke sie im Finder mit der rechten Maustaste an oder starte Smuggler über das Menü „Dienste“. Dabei entfernt Smuggler nur dieses eine Attribut, alles andere an deinen Dateien bleibt, wie es ist.

## Warum macOS deine Downloads nicht öffnet

Dateien aus dem Internet versieht macOS mit dem unsichtbaren Attribut `com.apple.quarantine`. Solange eine Datei es trägt, erscheinen beim Öffnen Meldungen wie diese:

- *„… ist eine aus dem Internet geladene App. Möchtest du sie wirklich öffnen?“*
- *„… kann nicht geöffnet werden, da der Entwickler nicht verifiziert werden kann.“*
- *„… ist beschädigt und kann nicht geöffnet werden. Es empfiehlt sich, das Objekt in den Papierkorb zu bewegen.“* Meist ist dabei gar nichts beschädigt, die App ist nur nicht so signiert, wie Gatekeeper es erwartet.

Üblicherweise hilft dann ein Befehl aus einem Forenbeitrag:

```sh
xattr -d com.apple.quarantine ~/Downloads/Installer.dmg
xattr -dr com.apple.quarantine ~/Downloads/SomeFolder
```

Mit Smuggler geht dasselbe per Drag & Drop: Es entfernt dieses eine Attribut und schreibt sonst nichts. Fachbegriffe brauchst du dafür nicht. Von *erweiterten Attributen* oder vom Umgehen eines Schutzes ist nirgends die Rede, in der Zeile steht nur „Freigegeben – einsatzbereit“.

## Drei Wege, die Quarantäne aufzuheben

<table>
<tr>
<td width="50%" valign="top">
<a href="Docs/screenshots/drop-zone.png"><img src="Docs/screenshots/drop-zone.png" width="100%" alt="Das Smuggler-Fenster mit leerer Ablagezone, eingerahmt von grau gestreiftem Absperrband. In der Mitte steht „Drop files to remove quarantine“, darunter „Drag files or folders here, or choose them manually“ und eine gelbe Taste „Choose Files…“."></a>
</td>
<td width="50%" valign="top">
<a href="Docs/screenshots/finder.png"><img src="Docs/screenshots/finder.png" width="100%" alt="Ein Finder-Fenster mit dem Ordner „Downloads“, ausgewählt ist Installer.dmg. Im Kontextmenü ist das Untermenü „Smuggler“ mit zwei Einträgen geöffnet: „Remove Quarantine and Open“ und „Remove Quarantine“. Darunter führt dasselbe Menü den Dienst „Remove Quarantine with Smuggler“ auf."></a>
</td>
</tr>
<tr>
<td valign="top">

**Das Fenster.** Zieh Dateien und Ordner hinein oder wähle sie mit <kbd>⌘O</kbd> aus. Die Anzahl ist beliebig, bei Ordnern bearbeitet Smuggler alles, was darin liegt. Jedes Objekt läuft für sich: Brichst du eines ab, laufen die anderen weiter, du kannst aber auch alle auf einmal abbrechen.

</td>
<td valign="top">

**Der Finder.** Klickst du mit der rechten Maustaste auf eine Datei oder einen Ordner, hast du im Untermenü „Smuggler“ die Wahl: „Quarantäne aufheben“ oder „Quarantäne aufheben und öffnen“. Das Untermenü erscheint, wenn mindestens ein ausgewähltes Objekt in Quarantäne ist, bei mehr als 100 ausgewählten Objekten auch ohne diese Prüfung. In iCloud Drive bietet der Finder es nicht an, auch nicht in den Ordnern „Schreibtisch“ und „Dokumente“, wenn iCloud sie synchronisiert. Nutze dort das Fenster oder das Menü „Dienste“.

</td>
</tr>
</table>

**Das Menü „Dienste“.** Der Eintrag „Quarantäne mit Smuggler aufheben“ steht im Menü „Dienste“ jeder App, in der du Dateien ausgewählt hast, auch im Finder. Bevor der Dienst läuft, fragt macOS bei dir nach. Muss er Smuggler erst starten, zeigt nur ein kleines Fenster den Fortschritt. Danach meldet eine Mitteilung das Ergebnis und Smuggler beendet sich. Nur wenn etwas fehlschlägt, bleibt das Fenster offen und zeigt den Grund. Läuft Smuggler schon, landen die Dateien stattdessen in seinem Fenster.

## Was Smuggler ändert

Genau ein Attribut an den Dateien, die du auswählst. Jede Datei bleibt, wo sie ist, mit demselben Namen und demselben Inhalt. Smuggler legt keine Kopie an und öffnet auch nichts, außer du wählst „Quarantäne aufheben und öffnen“. Dann fragt es vorher nach. Wer das Attribut entfernt, gibt dieselbe Zustimmung, um die macOS beim ersten Öffnen einer Datei bittet. Mit Smuggler gibst du sie vorab.

Zwei Dinge lehnt Smuggler bewusst ab:

- Geschützte Systemordner bearbeitet Smuggler auf keinem der drei Wege: `/System`, `/usr`, `/bin`, `/sbin` sowie in `/Library` die Ordner `LaunchDaemons`, `LaunchAgents` und `Extensions`. Das gilt auch für jeden Ordner, der einen davon enthält.
- Symbolischen Links folgt Smuggler nie. So kommt kein gesperrter Pfad über einen Alias an dieser Prüfung vorbei.

> [!IMPORTANT]
> „Quarantäne aufheben und öffnen“ fragt nach, bevor es etwas startet. Das Schema `smuggler://` kann jeder Prozess auf deinem Mac aufrufen. Deshalb landet jede Anfrage, die nicht nachweislich von der Finder-Erweiterung kommt, in diesem Bestätigungsdialog, statt unbemerkt ein Programm zu starten.

## Installation

Smuggler erfordert **macOS 26** oder neuer.

Lade `Smuggler.dmg` von der [Release-Seite](https://github.com/benjaminhuebner/Smuggler/releases/latest), öffne die Datei und zieh Smuggler in den Ordner „Programme“. Oder installiere Smuggler mit [Homebrew](https://brew.sh):

```sh
brew install --cask benjaminhuebner/tap/smuggler
```

Über Homebrew bekommst du dieselbe `Smuggler.dmg`. Die App ist mit einer Developer ID signiert und von Apple beglaubigt (notarisiert). Updates lädt sie über Sparkle selbst, egal wie du sie installiert hast. In den Einstellungen (<kbd>⌘,</kbd>) legst du fest, ob Smuggler automatisch nach Updates sucht und ob es sie ohne Rückfrage installiert.

Beim ersten Start von Smuggler schaltet sich das Finder-Menü selbst ein. Aus- oder später wieder einschalten kannst du es unter Systemeinstellungen → Allgemein → Anmeldeobjekte & Erweiterungen, dort steht Smuggler in der Liste „Erweiterungen“. Ein dort ausgeschaltetes Menü bleibt aus. Der Eintrag im Menü „Dienste“ hat einen eigenen Schalter unter Tastatur → Tastaturkurzbefehle … → Dienste.

> [!NOTE]
> Smuggler selbst öffnet sich beim ersten Start ohne die Meldungen, die es anderen Dateien erspart. Die App ist beglaubigt, also lässt Gatekeeper sie durch. Im Mac App Store wird es Smuggler nie geben, weil nur eine App ohne Sandbox ein Attribut an beliebigen Pfaden entfernen kann.

## Häufige Fragen

### Ist es sicher, das Quarantäne-Attribut zu entfernen?

Damit gibst du dieselbe Zustimmung, um die macOS dich beim ersten Öffnen einer heruntergeladenen Datei bittet. Sie gilt nur für die Dateien, die du selbst ausgewählt hast, sonst ändert sich an ihnen nichts. Die Entscheidung bleibt bei dir. Gib nur frei, was du bewusst aus einer vertrauenswürdigen Quelle geladen hast.

### Schaltet Smuggler Gatekeeper oder SIP aus?

Nein. Gatekeeper, SIP und alle anderen Schutzfunktionen deines Macs laufen weiter wie bisher. Smuggler entfernt ein Attribut an den Pfaden, die du ihm gibst, geschützte Systemordner lehnt es auf jedem Weg ab. Ein Befehlszeilen-Tool oder eine Skript-Schnittstelle gibt es nicht.

### Warum nicht einfach `xattr` im Terminal ausführen?

Das geht und bewirkt dasselbe. Smuggler ist für alle gedacht, die dafür kein Terminal öffnen möchten: Du musst nichts kopieren und keinen Pfad eintippen oder maskieren. Auch ein Befehl aus einem Forum, der mehr tut, als er verspricht, bleibt dir erspart.

## Support

Für Fehler und Fragen gibt es das [Support-Formular](https://smuggler.benjaminhuebner.com/support) auf der Website. Du kannst auch an [hello@benjaminhuebner.com](mailto:hello@benjaminhuebner.com) schreiben oder hier auf GitHub [ein Issue erstellen](https://github.com/benjaminhuebner/Smuggler/issues). In der App führt das Menü „Hilfe“ zur Website und zum Support-Formular, unter „Über Smuggler“ stehen dieselben Adressen.

## Technik

Smuggler ist eine SwiftUI-App aus zwei Bundles mit gemeinsamer App-Gruppe: der App ohne Sandbox und einer FinderSync-Erweiterung in der Sandbox. Die Aufteilung ist nötig, weil `removexattr()` auf beliebigen Pfaden nur ohne Sandbox funktioniert, Finder-Erweiterungen aber immer in einer laufen. Abhängigkeiten von Drittanbietern:

| Abhängigkeit | Wofür |
| --- | --- |
| [Sparkle](https://github.com/sparkle-project/Sparkle) | Updates der App |

Alles andere sind Frameworks von Apple: Swift 6 mit Strict Concurrency, SwiftUI und AppKit dort, wo die Plattform es verlangt. Die Oberfläche gibt es auf Englisch und Deutsch.

## Lizenz

[MIT](LICENSE) © 2026 [Benjamin Hübner](https://benjaminhuebner.com)

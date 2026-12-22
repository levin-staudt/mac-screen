<div align="center">
  <img src="docs/images/icon.png" width="100" alt="">
  <h1>Mac Screen</h1>
  <p>Abends wärmeres Licht und Dunkelmodus. Ein wacher Mac, solange du ihn brauchst.<br>Direkt in der macOS-Menüleiste.</p>
  <a href="https://github.com/levin-staudt/mac-screen/releases/latest/download/Mac-Screen.zip"><img src="docs/images/download.svg" width="258" height="46" alt="Mac Screen für macOS herunterladen (ZIP)"></a>
  <p>macOS 14 oder neuer · Apple Silicon und Intel · Deutsch<br>
    <a href="https://github.com/levin-staudt/mac-screen/releases/latest">Release und Prüfsumme</a> ·
    <a href="#installation">Installation</a> ·
    <a href="https://github.com/levin-staudt/mac-screen/issues">Feedback</a>
  </p>
</div>

![Mac Screen in der hellen und dunklen Ansicht. Links ist die Farbtemperatur manuell auf 5100 K eingestellt. Rechts sind die Sonnenautomatik mit 3200 K und ein Timer bis 22 Uhr aktiv.](docs/images/mac-screen.png)

## Was kann Mac Screen?

| Wenn du … | So stellst du es ein |
| --- | --- |
| abends in wärmerem Licht lesen möchtest | Wähle **Automatisch** und stell die gewünschte Nachttemperatur ein. Bei Sonnenuntergang wird das Bild über 30 Minuten wärmer, bei Sonnenaufgang wieder neutral. |
| macOS nachts im Dunkelmodus nutzen möchtest | Aktiviere **Dunkelmodus bei Sonnenuntergang**. Bei Sonnenaufgang wechselt macOS zurück zu Hell. |
| die Farben selbst bestimmen möchtest | Wähle **Manuell** und verschiebe den Regler zwischen 2000 und 6500 Kelvin. **Aus** stellt die ursprünglichen Farbkurven wieder her. |
| einen langen Export laufen lässt | Wähle eine **Dauer** von 15 Minuten bis 8 Stunden oder **Unbegrenzt** und aktiviere **Mac wachhalten**. Das Display darf sich dabei ausschalten. |
| etwas präsentierst | Aktiviere zusätzlich **Auch Display wachhalten**. Du kannst diese Option ändern, ohne den Timer neu zu starten. |

## Installation

1. [Mac-Screen.zip herunterladen](https://github.com/levin-staudt/mac-screen/releases/latest/download/Mac-Screen.zip), entpacken und **Mac Screen** in den Ordner **Programme** ziehen.
2. Öffne die App und entscheide, ob sie bei der Anmeldung starten soll. Unter **… → Einstellungen → Allgemein** kannst du **Bei Anmeldung starten** jederzeit ändern.
3. Klicke in der Menüleiste auf den **Monitor**. Ob ein Timer läuft, siehst du im Menü unter **Mac wachhalten**. Die App hat kein Dock-Symbol.

> [!IMPORTANT]
> Die App ist lokal signiert und nicht von Apple notarisiert. macOS kann den ersten Start blockieren. Lies in diesem Fall [Apples Hinweise zum sicheren Öffnen von Apps](https://support.apple.com/de-de/102445). Alternativ kannst du Mac Screen [aus dem Quellcode bauen](#selbst-bauen).

## Einstellungen und Updates

Unter **… → Einstellungen** findest du Autostart, Standort, Dunkelmodus und Updates in einem eigenen Fenster. Mit **Nach Updates suchen …** prüfst du direkt, ob es eine neue Version gibt. Der Befehl ist auch über das **…**-Menü erreichbar.

<p align="center">
  <img src="docs/images/settings.png" width="480" alt="Mac Screen – Einstellungen mit Autostart, Standort, Dunkelmodus bei Sonnenuntergang und täglicher Update-Suche">
</p>

Mac Screen prüft standardmäßig alle 24 Stunden die neueste stabile Version auf GitHub. Eine fällige Suche holt die App beim nächsten Start oder Aufwachen nach. Du kannst **Täglich nach Updates suchen** ausschalten und weiterhin manuell suchen. Jede manuelle Suche startet den 24-Stunden-Abstand neu, auch wenn GitHub nicht erreichbar war.

Bei einer neuen Version erscheint oben im Menü ein **Update**-Hinweis. Klicke darauf, um die Änderungen anzusehen. Erst mit **Installieren und neu starten** wird das Update geladen und installiert. Dabei endet eine laufende Wachhalte-Sitzung. Deine Einstellungen bleiben erhalten.

Die App prüft die Ed25519-Signatur des ZIPs vor dem Entpacken. Eine fehlende oder ungültige Signatur verhindert die Installation. Mac Screen prüft auch die lokal installierte Version, die App-Kennung und den eingebetteten Prüfschlüssel. Bei einem fehlgeschlagenen Neustart versucht die App, die vorherige Version wiederherzustellen. Das Update benötigt Schreibzugriff auf den Installationsordner. Wenn du noch Version 1.0 hast, [lade die aktuelle App einmal manuell herunter](https://github.com/levin-staudt/mac-screen/releases/latest/download/Mac-Screen.zip).

## Dunkelmodus bei Sonnenuntergang

Aktiviere **Dunkelmodus bei Sonnenuntergang** direkt im Menü oder unter **Einstellungen → Sonnenzeiten**. Erlaube Mac Screen auf Nachfrage, „System Events“ zu steuern. Die Freigabe kannst du später unter **Systemeinstellungen → Datenschutz & Sicherheit → Automation → Mac Screen** ändern.

Die Option ist anfangs ausgeschaltet und arbeitet unabhängig vom Farbfilter. Beim Einschalten und beim Start gleicht Mac Screen das systemweite Erscheinungsbild mit den Sonnenzeiten am eingestellten Standort ab. Nach dem Aufwachen holt die App verpasste Wechsel nach. Wenn du zwischendurch selbst auf Hell oder Dunkel wechselst, bleibt deine Wahl bis zum nächsten Sonnenwechsel erhalten, solange Mac Screen läuft. Beim Ausschalten der Option bleibt das aktuelle Erscheinungsbild bestehen.

## Sonnenzeiten und Standort

Klicke auf die Zeile mit der nächsten Sonnenzeit, um den Standort zu ändern. Voreingestellt ist **Berlin**. Du kannst Koordinaten eingeben oder den Standort einmalig über macOS bestimmen lassen. Die App speichert die Koordinaten auf deinem Mac und berechnet die Sonnenzeiten lokal.

<details>
<summary><strong>Warum ändert sich die Displayfarbe nicht?</strong></summary>

Im automatischen Modus bleibt das Farbprofil tagsüber unverändert. Zum Ausprobieren wähle **Manuell** und ziehe den Regler nach links. Solange f.lux läuft, pausiert Mac Screen den Farbfilter.

Night Shift, True Tone und HDR können die Darstellung beeinflussen. Manche Displays übernehmen die Gamma-Tabellen nicht zuverlässig. Die Kelvin-Werte sind Näherungswerte.

</details>

<details>
<summary><strong>Bleibt ein zugeklapptes MacBook wach?</strong></summary>

Mac Screen verhindert den automatischen Ruhezustand bei Inaktivität. Ein geschlossener Deckel oder ein manuell ausgelöster Ruhezustand können den Mac weiterhin schlafen legen. Beim Beenden der App endet die Sitzung.

</details>

## Selbst bauen

Das [Xcode-Projekt](MacScreen.xcodeproj) ist enthalten. Mac Screen verwendet Swift 6, SwiftUI, Core Graphics und IOKit. Es gibt keine externen Laufzeitabhängigkeiten. Die folgenden Befehle wurden mit Xcode 27.2 auf Apple Silicon getestet.

```sh
git clone https://github.com/levin-staudt/mac-screen.git
cd mac-screen
./script/build_and_run.sh --verify
```

Der Befehl beendet eine laufende Kopie und startet den lokalen Build aus `dist/Mac Screen.app`.

<details>
<summary><strong>Tests und universelles ZIP</strong></summary>

```sh
xcodebuild test -scheme MacScreen -project MacScreen.xcodeproj \
  -derivedDataPath .build -destination "platform=macOS,arch=$(uname -m)"
./script/package.sh
```

Das Skript legt das ZIP und die SHA-256-Prüfsumme in `dist/` ab. Bei Änderungen an der Projektstruktur kannst du das Projekt mit `xcodegen generate` aus [project.yml](project.yml) neu erzeugen.

</details>

<details>
<summary><strong>Updates veröffentlichen</strong></summary>

1. In <code>project.yml</code> die Versionsnummer und die Buildnummer erhöhen, dann <code>xcodegen generate</code> ausführen.
2. Tests ausführen und auf dem Signier-Mac mit <code>./script/package.sh --signed</code> das ZIP, die Prüfsumme und die Update-Signatur erzeugen.
3. Das unveränderte ZIP, <code>Mac-Screen.zip.sig</code> und <code>Mac-Screen.zip.sha256</code> gemeinsam in einem stabilen GitHub-Release veröffentlichen. Der Tag muss zur App-Version passen, etwa <code>v1.1.0</code> für <code>1.1.0</code>.

Der private Schlüssel liegt im macOS-Schlüsselbund des Signier-Macs. Die App enthält nur den öffentlichen Schlüssel. Für einen unabhängigen Fork zuerst das GitHub-Repository in <code>UpdateRelease.swift</code> anpassen und mit <code>swift script/sign-update.swift --setup</code> auf dem eigenen Signier-Mac ein Schlüsselpaar einrichten. Die öffentliche Ausgabe gehört vor dem ersten Build in <code>MacScreen/UpdatePublicKey.txt</code>. Bereits verteilte Apps vertrauen nur ihrem eingebauten Schlüssel.

</details>

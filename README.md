<div align="center">
  <img src="MacScreen/Assets.xcassets/AppIcon.appiconset/icon_128@2x.png" width="100" alt="">
  <h1>Mac Screen</h1>
  <p>Abends wärmeres Licht. Ein wacher Mac, solange du ihn brauchst.<br>Beides direkt in der macOS-Menüleiste.</p>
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
| die Farben selbst bestimmen möchtest | Wähle **Manuell** und verschiebe den Regler zwischen 2000 und 6500 Kelvin. **Aus** stellt die ursprünglichen Farbkurven wieder her. |
| einen langen Export laufen lässt | Wähle eine **Dauer** von 15 Minuten bis 8 Stunden oder **Unbegrenzt** und aktiviere **Mac wachhalten**. Das Display darf sich dabei ausschalten. |
| etwas präsentierst | Aktiviere zusätzlich **Auch Display wachhalten**. Du kannst diese Option ändern, ohne den Timer neu zu starten. |

## Installation

1. [Mac-Screen.zip herunterladen](https://github.com/levin-staudt/mac-screen/releases/latest/download/Mac-Screen.zip), entpacken und **Mac Screen** in den Ordner **Programme** ziehen.
2. Öffne die App und entscheide, ob sie bei der Anmeldung starten soll. Du kannst das später unter **… → Einstellungen** ändern.
3. Klicke in der Menüleiste auf die **Sonne am Horizont**. Bei aktivem Timer siehst du dort eine **Tasse**. Die App hat kein Dock-Symbol.

> [!IMPORTANT]
> Die App ist lokal signiert und nicht von Apple notarisiert. macOS kann den ersten Start blockieren. Lies in diesem Fall [Apples Hinweise zum sicheren Öffnen von Apps](https://support.apple.com/de-de/102445). Alternativ kannst du Mac Screen [aus dem Quellcode bauen](#selbst-bauen).

## Updates

Ab Version 1.2 sucht Mac Screen standardmäßig alle 24 Stunden auf GitHub nach der neuesten stabilen Version. War die App beendet oder der Mac im Ruhezustand, holt sie eine fällige Suche beim nächsten Start oder Aufwachen nach. Unter **… → Einstellungen → Täglich nach Updates suchen** kannst du die Automatik ausschalten und den Zeitpunkt der letzten erfolgreichen Suche sehen.

Bei einer neuen Version erscheint oben im Menü ein **Update**-Hinweis. Klicke darauf, um die Änderungen anzusehen. Erst mit **Installieren und neu starten** wird das Update geladen und installiert. Dabei endet eine laufende Wachhalte-Sitzung. Deine Einstellungen bleiben erhalten.

Über **… → Nach Updates suchen …** kannst du weiterhin jederzeit manuell prüfen. Damit beginnt der 24-Stunden-Abstand von vorn, auch wenn GitHub nicht erreichbar war.

Die App prüft die Ed25519-Signatur des ZIPs vor dem Entpacken. Eine fehlende oder ungültige Signatur verhindert die Installation. Das Update benötigt Schreibzugriff auf den Installationsordner. Wenn du noch Version 1.0 hast, [lade die aktuelle App einmal manuell herunter](https://github.com/levin-staudt/mac-screen/releases/latest/download/Mac-Screen.zip).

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
2. Tests ausführen und mit <code>./script/package.sh</code> das ZIP erstellen. Anschließend auf dem Signier-Mac <code>swift script/sign-update.swift</code> ausführen.
3. Das unveränderte ZIP, <code>Mac-Screen.zip.sig</code> und <code>Mac-Screen.zip.sha256</code> gemeinsam in einem stabilen GitHub-Release veröffentlichen. Der Tag muss zur App-Version passen, etwa <code>v1.1.0</code> für <code>1.1.0</code>.

Der private Schlüssel liegt im macOS-Schlüsselbund des Signier-Macs. Die App enthält nur den öffentlichen Schlüssel. Für einen unabhängigen Fork zuerst das GitHub-Repository in <code>UpdateRelease.swift</code> anpassen und mit <code>swift script/sign-update.swift --setup</code> auf dem eigenen Signier-Mac ein Schlüsselpaar einrichten. Die öffentliche Ausgabe gehört vor dem ersten Build in <code>MacScreen/UpdatePublicKey.txt</code>. Bereits verteilte Apps vertrauen nur ihrem eingebauten Schlüssel.

</details>

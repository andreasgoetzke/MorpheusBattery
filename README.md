<p align="center">
<img src="./MorpheusBattery/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="160" height="160" alt="App-Symbol von MorpheusBattery" />
</p>

<h1 align="center">MorpheusBattery</h1>

<p align="center">Der Akkustand all deiner Geräte auf einen Blick: in der Menüleiste, im Dock und in Widgets.<br>
Ein Fork von <a href="https://github.com/lihaoyun6/AirBattery">AirBattery</a> von lihaoyun6.</p>

<p align="center"><a href="#deutsch">Deutsch</a> · <a href="#english">English</a></p>

<p align="center">
<img src="./img/menu.png" width="390" alt="Geräte-Menü in der Menüleiste mit „Akku-Verlauf…“ und „Nach Updates suchen…“" />
<img src="./img/devices-window.png" width="380" alt="Fenster „Geräte“" />
</p>

<a id="deutsch"></a>

## Neu in 1.8: Akku-Verlauf

MorpheusBattery zeichnet jetzt den Ladestand aller Geräte auf und zeigt ihn als Diagramm, wahlweise für 24 Stunden, 7 oder 30 Tage. Ladephasen sind grün hinterlegt, und mit der Maus liest du jeden Wert mit Uhrzeit ab. Aus der aktuellen Entladephase schätzt die App, wie lange der Akku noch reicht: beim iPhone in Stunden, bei Maus und Tastatur oft in Wochen.

<p align="center">
<img src="./img/history-week.png" width="440" alt="Akku-Verlauf des iPhone über 7 Tage: tägliche Ladephasen grün hinterlegt, eine Nacht im Ruhezustand als graues Band, lädt gerade" />
<img src="./img/history-month.png" width="440" alt="Akku-Verlauf der MX Keys S über 30 Tage: einmal geladen, zwei längere Pausen als graues Band, Restlaufzeit etwa 81 Tage" />
</p>

- **Öffnen:** Doppelklick auf ein Gerät im Fenster „Geräte“ oder Klick auf das Diagramm-Symbol, das beim Überfahren am Zeilenende erscheint. Außerdem über „Akku-Verlauf…“ im Menü der Menüleiste.
- **Gerät wechseln:** Über das Aufklappmenü links über dem Diagramm wählst du ein Gerät direkt; die Knöpfe ‹ › daneben oder die Tasten ← und → wechseln zum vorigen oder nächsten Gerät. Der gewählte Zeitraum bleibt.
- **Lücken:** Solange der Mac im Ruhezustand ist, misst MorpheusBattery nichts. Die Linie läuft trotzdem durch; solche Zeiträume liegen als graues Band dahinter – ab 2 Stunden Pause in „24 Stunden“, ab 8 Stunden in „7 Tage“, ab 24 Stunden in „30 Tage“, damit längere Zeiträume nicht von jeder Nacht zerstückelt werden. Beim Überfahren steht dort „Ruhezustand – keine Messung“ mit Zeitraum und Ladestand vorher und nachher.
- **Privat:** Die Werte bleiben 30 Tage lang auf diesem Mac. Unter Einstellungen › Geräte lässt sich die Aufzeichnung abschalten oder der Verlauf löschen.
- **Seit 1.8.0:** Die Aufzeichnung beginnt mit Version 1.8.0. Nach dem Update füllt sich das Diagramm also erst in den folgenden Stunden und Tagen.

### Zuletzt neu

| Version | Neu |
|---|---|
| 1.8.13 | `morpheusbattery --version` zeigt die Version der App; „WLAN-Verbindungen erlauben“ am iPhone wird nur noch bei Bedarf eingeschaltet statt bei jeder Abfrage |
| 1.8.12 | Sparsamere Gerätesuche: Bluetooth LE funkt alle 29 Sekunden nur noch 5 statt 15 Sekunden, Bluetooth-Mäuse und -Tastaturen lesen jede Minute nur die letzten Minuten des Systemprotokolls |
| 1.8.11 | „Beim Anmelden öffnen“: MorpheusBattery erscheint in den Systemeinstellungen unter „Anmeldeobjekte > Beim Anmelden öffnen“ |
| 1.8.10 | „Beim Anmelden öffnen“ über die aktuelle macOS-Schnittstelle; AirPods-Case behält auf Chinesisch den Verlauf nach einem Sprachwechsel; möglicher Absturz im Reiter „Widgets“ unter macOS 15 behoben; Nearcast-Meldung korrigiert |
| 1.8.9 | Chinesisch vollständig; Sprachwahl erkennt Sprachen mit Region (z. B. pt-BR); Akku-Verlauf zeigt einen Hinweis, wenn im Zeitraum kein Wert liegt |
| 1.8.8 | Zehn weitere Sprachen: Dänisch, Französisch, Italienisch, Niederländisch, Norwegisch, Polnisch, Portugiesisch, Schwedisch, Spanisch, Türkisch |
| 1.8.7 | Akku-Verlauf ragt nicht mehr über den Diagrammrand, wenn der letzte Wert lange zurückliegt; mehrere Apple Watches an einem iPhone; Gerätenamen mit „: “; `morpheusbattery --csv` ohne Leerzeichen |
| 1.8.6 | Akku-Verlauf: breiteres Fenster, Gerätenamen im Aufklappmenü nicht mehr abgeschnitten; Info-Fenster nennt Logitech-Geräte per Bluetooth |
| 1.8.5 | Fehlerkorrekturen aus einer vollständigen Code-Prüfung („Übertragen an…“ entfernt, Log-Leser für weitere Bluetooth-Geräte repariert, keine verwaisten Pencil-Mithörer, Akku-Hinweise einmal je Schwelle u. v. m.); libimobiledevice 1.4.0 und OpenSSL 3.5 LTS; Apple Watch in 1–2 s statt bis zu 45 s |
| 1.8.4 | Akku-Verlauf: Linie läuft durch, Ruhezustand als graues Band statt gestrichelter Brücke; markiert erst ab 2 h (24 Stunden), 8 h (7 Tage) bzw. 24 h (30 Tage) |
| 1.8.3 | „Akku-Verlauf…“ und „Nach Updates suchen…“ direkt im Menü der Menüleiste statt in jedem Geräte-Untermenü; im Akku-Verlauf Gerät per Aufklappmenü wählen, größere ‹ ›-Knöpfe; Ruhezustand-Lücken gestrichelt überbrückt |
| 1.8.2 | Im Akku-Verlauf mit ← und → durch die Geräte blättern |
| 1.8.1 | Angeheftete Geräte per Rechtsklick aus der Menüleiste entfernen; Diagramm-Symbol im Fenster „Geräte“ |
| 1.8.0 | Akku-Verlauf mit Diagramm und geschätzter Restlaufzeit |
| 1.7.12 | Das zuletzt aus der Menüleiste abgelöste Gerät verschwindet sofort |
| 1.7.10 / 1.7.11 | Logitech-Geräte direkt per Bluetooth, etwa MX Keys Mini und MX Master 3 |
| 1.7.9 | AirPods und Bluetooth-Tastaturen unter macOS 27.2 wieder mit Akkustand |

## Was MorpheusBattery kann

- **Alle Geräte an einer Stelle:** iPhone, iPad, Apple Watch, AirPods, Magic Keyboard, Magic Mouse und Magic Trackpad, dazu Bluetooth-Zubehör anderer Hersteller.
- **Apple Pencil:** Den Ladestand des Stifts liest MorpheusBattery über das iPad mit, an dem er gekoppelt ist, mit Namen (etwa „Apple Pencil Pro“) und Ladeanzeige.
- **Auch Logitech:** Tastaturen und Mäuse wie MX Keys S und MX Master 4 am Logi-Bolt- oder Unifying-Empfänger, seit Version 1.7.10 auch direkt per Bluetooth verbundene Geräte wie die MX Keys Mini. Den Akkustand liest MorpheusBattery direkt über das Logitech-Protokoll HID++, ohne Logi Options+.
- **Menü wie bei macOS:** Geräte nach Gruppen, Prozentzahl und Akku-Symbol, Aktionen im Untermenü: „Akku-Hinweis…“, „In der Menüleiste anzeigen“, „Gerätenamen kopieren“, „Ausblenden“. „Akku-Verlauf…“ steht im Hauptmenü. Ein Rechtsklick auf ein angeheftetes Gerät in der Menüleiste entfernt es wieder.
- **Fenster „Geräte“:** Ein Klick aufs Dock-Symbol öffnet die Liste aller Geräte. Die Aktionen stehen per Rechtsklick bereit, das Diagramm-Symbol am Zeilenende öffnet den Akku-Verlauf.
- **Widgets** für den Schreibtisch und die Mitteilungszentrale.
- **Akku-Hinweise:** Benachrichtigung, wenn ein Akku unter einen Wert fällt oder über einen Wert steigt – einmal pro Unter- bzw. Überschreiten; „In 30 Minuten erinnern“ erinnert danach erneut.
- **Akku-Verlauf** (neu in 1.8): Diagramm über 24 Stunden, 7 oder 30 Tage, mit Ladephasen und geschätzter Restlaufzeit („Reicht noch etwa 5 Tage“). Doppelklick auf ein Gerät im Fenster „Geräte“ oder „Akku-Verlauf…“ im Menü der Menüleiste. Die Werte bleiben auf diesem Mac.
- **Andere Macs:** Mit Nearcast siehst du auch die Geräte anderer Macs im lokalen Netzwerk.
- **Terminal:** Der Befehl `morpheusbattery` listet alle Geräte, auf Wunsch als JSON oder CSV.
- **14 Sprachen:** Deutsch, Dänisch, Englisch, Französisch, Italienisch, Niederländisch, Norwegisch (Bokmål), Polnisch, Portugiesisch, Schwedisch, Spanisch, Türkisch sowie Chinesisch (vereinfacht und traditionell). Die Sprache lässt sich in den Einstellungen unabhängig von macOS wählen.

<p align="center">
<img src="./img/settings-general.png" width="400" alt="Einstellungen, Bereich Allgemein" />
<img src="./img/settings-devices.png" width="400" alt="Einstellungen, Bereich Geräte, mit dem neuen Abschnitt Akku-Verlauf" />
</p>

## Voraussetzungen

- macOS 15 oder neuer
- Für iPhone, iPad und Apple Watch: Die Geräte müssen diesem Mac vertrauen (siehe unten).

## Installieren

Die aktuelle Version lädst du unter [Releases](https://github.com/andreasgoetzke/MorpheusBattery/releases/latest) herunter. ZIP entpacken, MorpheusBattery nach „Programme“ ziehen und starten. Die App ist von Apple notarisiert und aktualisiert sich danach selbst.

### Selbst bauen

```sh
git clone https://github.com/andreasgoetzke/MorpheusBattery.git
cd MorpheusBattery
open MorpheusBattery.xcodeproj
```

1. In Xcode bei den Zielen „MorpheusBattery“, „MorpheusBatteryHelper“ und „MorpheusBatteryWidgetExtension“ unter Signing & Capabilities dein eigenes Team eintragen.
2. Bauen und die App nach `/Applications` kopieren. Der Login-Helfer und die Widgets funktionieren nur von dort zuverlässig.
3. MorpheusBattery starten und in den Einstellungen „Beim Anmelden öffnen“ einschalten.

## iPhone, iPad und Apple Watch einrichten

MorpheusBattery liest den Akkustand von iPhone und iPad über das lokale Netzwerk. Dafür muss jedes Gerät einmal diesem Mac vertrauen:

1. Das iPhone per Kabel an den Mac anschließen, entsperren und „Diesem Computer vertrauen“ bestätigen.
2. Im Finder in der Seitenleiste auf das iPhone klicken und unter „Allgemein“ „Dieses iPhone anzeigen, wenn WLAN verbunden ist“ einschalten.
3. Für das iPad dasselbe wiederholen.

Danach erscheinen die Geräte auch ohne Kabel, solange sie im selben Netzwerk sind. Die Apple Watch liest MorpheusBattery über das gekoppelte iPhone mit.

### Apple Pencil

Unter Einstellungen › Geräte „Apple Pencil über das iPad“ einschalten. MorpheusBattery hört dann dauerhaft beim iPad mit. iPadOS meldet den Ladestand des Stifts aber nur in bestimmten Momenten: beim Ansetzen oder Abnehmen, beim Öffnen des Batterien-Widgets oder der Einstellungen auf dem iPad. Der Stift erscheint deshalb nach dem Einschalten erst, wenn eines davon passiert ist. Danach hält MorpheusBattery den letzten Stand, solange das iPad erreichbar ist.

## Freigaben

macOS fragt beim ersten Start oder bei der ersten Nutzung nach diesen Freigaben. Alle lassen sich später unter Systemeinstellungen › Datenschutz & Sicherheit ändern.

| Freigabe | Wofür | Ohne sie |
|---|---|---|
| Bluetooth | AirPods, Magic Keyboard, Mäuse, Tastaturen und anderes Zubehör | Es fehlen alle Bluetooth-Geräte. |
| Lokales Netzwerk | iPhone, iPad und Apple Watch über WLAN, Nearcast | iPhone, iPad und die Geräte anderer Macs fehlen. |
| Mitteilungen | Akku-Hinweise | Die Hinweise erscheinen nicht. |
| Eingabeüberwachung | Nur Logitech-Tastaturen, die direkt per Bluetooth verbunden sind | Diese Tastaturen fehlen, alles andere läuft. |

Die Eingabeüberwachung verlangt macOS für jedes Programm, das eine Tastatur öffnet. MorpheusBattery fragt darüber nur den Akkustand ab und wertet keine Tastenanschläge aus. Logitech-Geräte am Empfänger und Mäuse per Bluetooth brauchen die Freigabe nicht.

## Fragen und Antworten

**Mein iPhone oder iPad fehlt.**
Prüfe, ob das Gerät diesem Mac vertraut und im selben Netzwerk ist (siehe oben). iPhone und iPad mit Mobilfunk lassen sich zusätzlich per Bluetooth finden: Dafür unter Einstellungen › Geräte „iPhone und iPad per Bluetooth suchen“ einschalten.

**Ein Gerät zeigt „Vor 12 Min. aktualisiert“.**
Der letzte Wert ist mindestens zehn Minuten alt. Das Gerät ist dann meist ausgeschaltet, schläft oder ist außer Reichweite.

**Mein Apple Pencil fehlt oder zeigt einen alten Stand.**
Prüfe, ob „Apple Pencil über das iPad“ eingeschaltet ist und das iPad selbst angezeigt wird. Setze den Stift einmal ans iPad an oder öffne dort das Batterien-Widget, damit iPadOS seinen Stand meldet. Die Erkennung ist in Erprobung und kann den Akku des iPad etwas schneller leeren.

**Meine Logitech-Maus oder -Tastatur fehlt.**
Unter Einstellungen › Geräte muss „Logitech-Geräte suchen“ eingeschaltet sein. Unterstützt werden Geräte mit HID++ 2.0 am Logi-Bolt- oder Unifying-Empfänger und, seit Version 1.7.10, direkt per Bluetooth verbundene Geräte. Nach dem Aufwachen des Mac dauert es etwa zehn Sekunden, bis die Werte wieder da sind.

**Meine Logitech-Tastatur per Bluetooth fehlt.**
Für sie braucht MorpheusBattery die Freigabe „Eingabeüberwachung“ (siehe „Freigaben“). Die App fragt einmal danach, sobald sie eine solche Tastatur findet. Hast du abgelehnt, steht unter Einstellungen › Geräte ein Hinweis mit „Einstellungen öffnen“. Dort MorpheusBattery einschalten; bietet macOS an, die App zu beenden und neu zu öffnen, das bestätigen. Fehlt die Tastatur danach noch, hilft ein Fehlerbericht mit der Ausgabe von `ioreg -r -c IOHIDDevice -l | grep -A40 "MX Keys"` (den Gerätenamen anpassen).

**Wie entferne ich ein Gerät wieder aus der Menüleiste?**
Rechtsklick auf das Gerät in der Menüleiste und „Nicht mehr in der Menüleiste anzeigen“ wählen. Alternativ im Untermenü des Geräts im MorpheusBattery-Menü den Haken bei „In der Menüleiste anzeigen“ entfernen.

**Meine AirPods oder meine Bluetooth-Tastatur zeigen keinen Akkustand.**
Unter macOS 27.2 und neuer fehlten Ladecase und Ohrhörer von AirPods und Beats sowie Tastaturen und Mäuse anderer Hersteller, die direkt per Bluetooth verbunden sind. Seit Version 1.7.9 ist das behoben. Hole dir das Update über „Nach Updates suchen…“ im Menü der Menüleiste oder in den Einstellungen.

**Warum braucht MorpheusBattery Bluetooth?**
Viele Geräte senden ihren Akkustand nur per Bluetooth. MorpheusBattery liest nur diese Werte und verbindet sich nicht mit fremden Geräten.

**Der Akku-Verlauf zeigt keine Restlaufzeit.**
Die Schätzung braucht mindestens eine Stunde Entladung und 3 % Verbrauch seit dem letzten Laden. Bei Mäusen und Tastaturen, die nur etwa 1 % am Tag verbrauchen, dauert das ein paar Tage. Während ein Gerät lädt, gibt es keine Schätzung.

**Im Akku-Verlauf liegt ein graues Band hinter der Linie.**
Fehlen für ein Gerät länger Werte, war es meist ausgeschaltet, außer Reichweite oder der Mac war im Ruhezustand. Das graue Band zeigt, dass die Linie dort nur den Wert davor mit dem danach verbindet, ohne Messungen dazwischen.

**Wie nutze ich den Befehl im Terminal?**
Unter Einstellungen › Allgemein › Befehlszeilenwerkzeug auf „Installieren“ klicken. Danach zeigt `morpheusbattery` alle Geräte an. `morpheusbattery --json` oder `--csv` liefert sie maschinenlesbar. Das Feld `update` in der JSON-Ausgabe gibt das Alter des Messwerts in Minuten an, als negative Zahl: `-12` heißt „vor 12 Minuten“. `morpheusbattery --nearcast` nimmt die Geräte anderer Macs dazu, `--version` zeigt die Version.

## Für Entwickler

### Updates veröffentlichen (Sparkle)

- Feed: `https://raw.githubusercontent.com/andreasgoetzke/MorpheusBattery/main/appcast.xml`, eingetragen in `MorpheusBattery/Info.plist` zusammen mit dem öffentlichen EdDSA-Schlüssel.
- Der private Schlüssel liegt im Anmelde-Schlüsselbund, Konto „MorpheusBattery“. Signieren mit `sign_update --account MorpheusBattery <Datei>` oder `generate_appcast --account MorpheusBattery <Ordner>`. Sichern mit `generate_keys --account MorpheusBattery -x <Datei>`. Ohne diesen Schlüssel lassen sich keine Updates mehr ausliefern.
- Vor jedem Release die Build-Nummer (`CURRENT_PROJECT_VERSION`) erhöhen; Sparkle vergleicht sie.
- `Tools/release.sh` baut, signiert (auch libimobiledevice und Sparkle), notarisiert, heftet und packt das ZIP. Danach in dieser Reihenfolge:
  1. Den Eintrag in `appcast.xml` ergänzen (Signatur und Länge stehen in `build/dist/MorpheusBattery-<Version>.sparkle.txt`), als „Appcast: X.Y.Z“ committen und darauf den Tag `vX.Y.Z` setzen.
  2. Nur den Tag pushen und den GitHub-Release mit dem ZIP anlegen: `gh release create vX.Y.Z build/dist/MorpheusBattery-X.Y.Z.zip --verify-tag`.
  3. Erst dann `main` pushen. Sparkle liest den Appcast direkt aus `main`; so kündigt es kein Update an, dessen ZIP noch fehlt.
- Einmalig: `xcrun notarytool store-credentials "MorpheusBattery" --apple-id <Apple-ID> --team-id 93NTP8X5WB`.

### Logitech (HID++)

`LogitechBattery.swift` sucht Logitech-Geräte über `kIOHIDDeviceUsagePageKey` (0xFF00 am Empfänger, 0xFF43 per Bluetooth), nicht über die Hauptnutzung. Per Bluetooth meldet macOS ein Gerät als ein einziges HID-Gerät mit Tastatur oder Maus als Hauptnutzung; die HID++-Collection steht dann nur in `DeviceUsagePairs`. Geräte werden einzeln geöffnet, Bluetooth-Tastaturen nur mit Eingabeüberwachung (`IOHIDCheckAccess`). Abgefragt werden nur Name, Gerätetyp und Akkustand (Features 0x0005, 0x1004, 0x1000), an den Geräten wird nichts verändert.

### App-Symbol

`swift Tools/AppIcon.swift` zeichnet das App-Symbol neu: die Ebenen für `MorpheusBattery/AppIcon.icon` (macOS 26 und neuer) und die flachen Fassungen in `AppIcon.appiconset` für ältere Versionen.

## Mitwirken

Fehlerberichte und Pull Requests sind willkommen – bitte hier in [andreasgoetzke/MorpheusBattery](https://github.com/andreasgoetzke/MorpheusBattery) und nicht bei AirBattery. Hilfreich sind die macOS-Version, das betroffene Gerät und, bei Bluetooth-Geräten, der passende Ausschnitt aus `system_profiler SPBluetoothDataType -json`, bei Logitech-Geräten zusätzlich die `ioreg`-Ausgabe von oben.

Danke an alle, die beigetragen haben:

- [@juanvisbal](https://github.com/juanvisbal): Akkustand von Bluetooth-Tastaturen und -Mäusen unter macOS 27.2 ([#1](https://github.com/andreasgoetzke/MorpheusBattery/pull/1))

## Über MorpheusBattery

<p align="center">
<img src="./img/about.png" width="420" alt="Info-Fenster von MorpheusBattery" />
</p>

MorpheusBattery basiert auf [AirBattery](https://github.com/lihaoyun6/AirBattery) von **lihaoyun6**. Danke für die Grundlage.

Weitere verwendete Projekte:

- [libimobiledevice](https://github.com/libimobiledevice/libimobiledevice): Programme und Bibliotheken für die Verbindung zu iPhone und iPad (1.4.0, mit libplist 2.8.1, libimobiledevice-glue 1.3.3, libusbmuxd 2.1.1 und [OpenSSL](https://www.openssl.org) 3.5.10 LTS). Universal gebaut mit `Tools/build-libimobiledevice.sh`; die Lizenztexte liegen in `MorpheusBattery/libimobiledevice/licenses`.
- [comptest](https://gist.github.com/nikias/ebc6e975dc908f3741af0f789c5b1088) von nikias: Vorbild für das eigene `Tools/libimobiledevice-tools/comptest.c`, das den Akkustand der Apple Watch über das iPhone liest (ohne Warten auf das Gerät und ohne den Absturz des Originals, wenn das iPhone nicht erreichbar ist).
- [MultipeerKit](https://github.com/insidegui/MultipeerKit) 0.4.0 von insidegui: Nearcast im lokalen Netzwerk.
- [Sparkle](https://sparkle-project.org) 2.10.1: Updates, signiert mit EdDSA.
- [Swift Argument Parser](https://github.com/apple/swift-argument-parser) 1.5.0 von Apple: Optionen des Terminal-Befehls `morpheusbattery`.

Wenn dir MorpheusBattery nützt, freue ich mich über einen ⭐ auf GitHub. Das hilft anderen, die App zu finden. Fehler und Wünsche gern als [Issue](https://github.com/andreasgoetzke/MorpheusBattery/issues). Ein Dank geht auch an [AirBattery](https://github.com/lihaoyun6/AirBattery), auf dem MorpheusBattery aufbaut.

## Lizenz

© 2026 Andreas Goetzke. Basiert auf AirBattery © 2024–2025 lihaoyun6.

Veröffentlicht unter der [GNU Affero General Public License 3.0](LICENSE).

---

<a id="english"></a>

# MorpheusBattery (English)

The battery level of all your devices at a glance: in the menu bar, in the Dock and in widgets. A fork of [AirBattery](https://github.com/lihaoyun6/AirBattery) by lihaoyun6.

The screenshots above show the German interface. MorpheusBattery is available in 14 languages.

## New in 1.8: battery history

MorpheusBattery now records the battery level of all your devices and shows it as a chart for 24 hours, 7 or 30 days. Charging periods are highlighted in green, and you can hover over the line to read each value with its time. From the current discharge, the app estimates how long the battery will last: hours for an iPhone, often weeks for a mouse or keyboard (see the screenshots in the German section above).

- **Open it:** double-click a device in the "Devices" window, or click the chart symbol that appears at the end of a row when you hover over it. You can also choose "Battery History…" in the menu bar menu.
- **Switch devices:** pick a device directly in the pop-up menu above the chart; the ‹ › buttons next to it or the ← and → keys switch to the previous or next device. The chosen period stays.
- **Gaps:** while the Mac is asleep, MorpheusBattery takes no readings. The line still runs through; such periods appear as a grey band behind it: pauses of at least 2 hours in "24 Hours", 8 hours in "7 Days" and 24 hours in "30 Days", so longer ranges aren't broken up by every night. Hover over it to see "Sleep – no measurement" with the time span and the level before and after.
- **Private:** the data stays on this Mac for 30 days. Under Settings › Devices you can turn recording off or delete the history.
- **Since 1.8.0:** recording started with version 1.8.0, so after updating, the chart fills up over the following hours and days.

### Recently added

| Version | What's new |
|---|---|
| 1.8.13 | `morpheusbattery --version` shows the app version; "Allow Wi-Fi connections" on the iPhone is only switched on when needed instead of on every query |
| 1.8.12 | More efficient device search: Bluetooth LE scans 5 instead of 15 seconds every 29 seconds; Bluetooth mice and keyboards read only the last few minutes of the system log each minute |
| 1.8.11 | "Launch at Login": MorpheusBattery appears in System Settings under "Login Items > Open at Login" |
| 1.8.10 | "Launch at Login" uses the current macOS API; AirPods case keeps its history in Chinese after a language switch; possible crash in the Widgets tab on macOS 15 fixed; Nearcast message corrected |
| 1.8.9 | Chinese complete; language setting recognizes languages with a region (e.g. pt-BR); battery history shows a note when the period has no values |
| 1.8.8 | Ten more languages: Danish, Dutch, French, Italian, Norwegian, Polish, Portuguese, Spanish, Swedish, Turkish |
| 1.8.7 | Battery history no longer spills over the chart edge when the last value is long ago; several Apple Watches on one iPhone; device names containing ": "; `morpheusbattery --csv` without padding |
| 1.8.6 | Battery history: wider window, device names in the pop-up menu no longer cut off; About window mentions Logitech devices over Bluetooth |
| 1.8.5 | Fixes from a full code review ("Transfer to…" removed, log reader for additional Bluetooth devices fixed, no orphaned Pencil listeners, battery alerts once per threshold and more); libimobiledevice 1.4.0 and OpenSSL 3.5 LTS; Apple Watch in 1–2 s instead of up to 45 s |
| 1.8.4 | Battery history: continuous line, sleep shown as a grey band instead of a dashed bridge; marked only from 2 h (24 Hours), 8 h (7 Days) or 24 h (30 Days) |
| 1.8.3 | "Battery History…" and "Check for Updates…" right in the menu bar menu instead of in every device submenu; pick the device in the battery history from a pop-up menu, larger ‹ › buttons; sleep gaps bridged with a dashed line |
| 1.8.2 | Flip through devices in the battery history with ← and → |
| 1.8.1 | Right-click a pinned device in the menu bar to remove it; chart symbol in the "Devices" window |
| 1.8.0 | Battery history with a chart and estimated time left |
| 1.7.12 | The last device you unpin from the menu bar disappears right away |
| 1.7.10 / 1.7.11 | Logitech devices directly over Bluetooth, such as MX Keys Mini and MX Master 3 |
| 1.7.9 | AirPods and Bluetooth keyboards show their battery level again on macOS 27.2 |

## What MorpheusBattery does

- **All devices in one place:** iPhone, iPad, Apple Watch, AirPods, Magic Keyboard, Magic Mouse and Magic Trackpad, plus Bluetooth accessories from other makers.
- **Apple Pencil:** MorpheusBattery reads the pencil's battery level through the iPad it is paired with, showing its name (such as "Apple Pencil Pro") and whether it is charging.
- **Logitech too:** keyboards and mice such as MX Keys S and MX Master 4 on a Logi Bolt or Unifying receiver and, since version 1.7.10, devices connected directly over Bluetooth such as the MX Keys Mini. MorpheusBattery reads their battery level directly via Logitech's HID++ protocol, without Logi Options+.
- **A menu like macOS:** devices in groups, percentage and battery symbol, actions in a submenu: "Battery Alert…", "Pin to Menu Bar", "Copy Device Name", "Hide From List". "Battery History…" is in the main menu. Right-click a pinned device in the menu bar to remove it again.
- **"Devices" window:** clicking the Dock icon opens a list of all devices. Right-click a device for its actions; the chart symbol at the end of a row opens its battery history.
- **Widgets** for the desktop and Notification Center.
- **Battery alerts:** a notification when a battery drops below or rises above a level – once each time the level is crossed; "Snooze for 30 minutes" reminds you again afterwards.
- **Battery history** (new in 1.8): a chart over 24 hours, 7 or 30 days, with charging periods and the estimated time left ("about 5 days left"). Double-click a device in the "Devices" window or choose "Battery History…" in the menu bar menu. The data stays on this Mac.
- **Other Macs:** with Nearcast you also see the devices of other Macs on your local network.
- **Terminal:** the `morpheusbattery` command lists all devices, as JSON or CSV if you like.
- **14 languages:** English, Danish, Dutch, French, German, Italian, Norwegian (Bokmål), Polish, Portuguese, Spanish, Swedish, Turkish and Chinese (Simplified and Traditional). You can choose the language in Settings, independently of macOS.

## Requirements

- macOS 15 or later
- For iPhone, iPad and Apple Watch: the devices must trust this Mac (see below).

## Installation

Download the latest version from [Releases](https://github.com/andreasgoetzke/MorpheusBattery/releases/latest). Unzip it, drag MorpheusBattery to Applications and launch it. The app is notarized by Apple and keeps itself up to date from then on.

### Building it yourself

```sh
git clone https://github.com/andreasgoetzke/MorpheusBattery.git
cd MorpheusBattery
open MorpheusBattery.xcodeproj
```

1. In Xcode, set your own team under Signing & Capabilities for the targets "MorpheusBattery", "MorpheusBatteryHelper" and "MorpheusBatteryWidgetExtension".
2. Build and copy the app to `/Applications`. The login helper and the widgets only work reliably from there.
3. Launch MorpheusBattery and turn on "Launch at Login" in Settings.

## Setting up iPhone, iPad and Apple Watch

MorpheusBattery reads the battery level of iPhone and iPad over your local network. Each device has to trust this Mac once:

1. Connect the iPhone to the Mac with a cable, unlock it and confirm "Trust This Computer".
2. In the Finder sidebar, click the iPhone and under "General" turn on "Show this iPhone when on Wi-Fi".
3. Repeat for the iPad.

After that the devices also appear without a cable, as long as they are on the same network. MorpheusBattery reads the Apple Watch through its paired iPhone.

### Apple Pencil

Turn on "Apple Pencil from your iPad" under Settings › Devices. MorpheusBattery then keeps listening to the iPad. iPadOS only reports the pencil's battery level at certain moments, though: when the pencil is attached or detached, or when the Batteries widget or Settings is opened on the iPad. So after turning it on, the pencil appears once one of these has happened. From then on MorpheusBattery keeps the last level as long as the iPad is reachable.

## Permissions

macOS asks for these permissions on first launch or first use. You can change all of them later under System Settings › Privacy & Security.

| Permission | What for | Without it |
|---|---|---|
| Bluetooth | AirPods, Magic Keyboard, mice, keyboards and other accessories | All Bluetooth devices are missing. |
| Local Network | iPhone, iPad and Apple Watch over Wi-Fi, Nearcast | iPhone, iPad and the devices of other Macs are missing. |
| Notifications | Battery alerts | The alerts don't appear. |
| Input Monitoring | Only Logitech keyboards connected directly over Bluetooth | These keyboards are missing, everything else works. |

macOS requires Input Monitoring for any app that opens a keyboard. MorpheusBattery only uses it to ask for the battery level and does not look at keystrokes. Logitech devices on a receiver and mice over Bluetooth don't need this permission.

## Questions and answers

**My iPhone or iPad is missing.**
Check that the device trusts this Mac and is on the same network (see above). iPhone and iPad with cellular can also be found via Bluetooth: turn on "Discover iOS devices via Bluetooth" under Settings › Devices.

**A device shows "Updated 12 min ago".**
The last value is at least ten minutes old. The device is usually switched off, asleep or out of range.

**My Apple Pencil is missing or shows an old level.**
Check that "Apple Pencil from your iPad" is on and that the iPad itself is listed. Attach the pencil to the iPad once or open the Batteries widget there, so iPadOS reports its level. This feature is in beta and may drain the iPad's battery a little faster.

**My Logitech mouse or keyboard is missing.**
Under Settings › Devices, "Discover Logitech devices" must be on. Devices with HID++ 2.0 on a Logi Bolt or Unifying receiver and, since version 1.7.10, devices connected directly over Bluetooth are supported. After the Mac wakes up, it takes about ten seconds for the values to come back.

**My Logitech keyboard over Bluetooth is missing.**
MorpheusBattery needs the "Input Monitoring" permission for it (see "Permissions"). The app asks once as soon as it finds such a keyboard. If you declined, Settings › Devices shows a hint with "Open Settings". Turn on MorpheusBattery there; if macOS offers to quit and reopen the app, accept. If the keyboard is still missing, please file a bug report with the output of `ioreg -r -c IOHIDDevice -l | grep -A40 "MX Keys"` (adjust the device name).

**How do I remove a device from the menu bar again?**
Right-click the device in the menu bar and choose "Unpin This Device". Or, in the device's submenu in the MorpheusBattery menu, uncheck "Pin to Menu Bar".

**My AirPods or my Bluetooth keyboard show no battery level.**
On macOS 27.2 and later, the case and earbuds of AirPods and Beats were missing, as were third-party keyboards and mice connected directly over Bluetooth. This is fixed in version 1.7.9. Get the update via "Check for Updates…" in the menu bar menu or in Settings.

**Why does MorpheusBattery need Bluetooth?**
Many devices only send their battery level via Bluetooth. MorpheusBattery reads these values. It does not connect to other people's devices.

**The battery history shows no time left.**
The estimate needs at least one hour of discharge and 3 % used since the last charge. For mice and keyboards that use about 1 % a day, that takes a few days. While a device is charging, there is no estimate.

**The battery history shows a grey band behind the line.**
If a device sent no values for a longer time, it was usually switched off, out of range, or the Mac was asleep. The grey band shows that the line there simply connects the value before the gap to the one after it, without readings in between.

**How do I use the terminal command?**
Under Settings › General › Command Line Tool, click "Install". After that, `morpheusbattery` lists all devices, and `morpheusbattery --json` or `--csv` gives you machine-readable output. The `update` field in the JSON output is the age of the reading in minutes, as a negative number: `-12` means "12 minutes ago". `morpheusbattery --nearcast` adds devices from other Macs, and `--version` shows the version.

## For developers

### Publishing updates (Sparkle)

- Feed: `https://raw.githubusercontent.com/andreasgoetzke/MorpheusBattery/main/appcast.xml`, set in `MorpheusBattery/Info.plist` together with the public EdDSA key.
- The private key is in the login keychain, account "MorpheusBattery". Sign with `sign_update --account MorpheusBattery <file>` or `generate_appcast --account MorpheusBattery <folder>`. Back it up with `generate_keys --account MorpheusBattery -x <file>`. Without this key, no further updates can be shipped.
- Increase the build number (`CURRENT_PROJECT_VERSION`) before every release; Sparkle compares it.
- `Tools/release.sh` builds, signs (including libimobiledevice and Sparkle), notarizes, staples and zips the app. Then, in this order:
  1. Add the entry to `appcast.xml` (signature and length are in `build/dist/MorpheusBattery-<version>.sparkle.txt`), commit it as "Appcast: X.Y.Z" and put the tag `vX.Y.Z` on that commit.
  2. Push only the tag and create the GitHub release with the ZIP: `gh release create vX.Y.Z build/dist/MorpheusBattery-X.Y.Z.zip --verify-tag`.
  3. Only then push `main`. Sparkle reads the appcast straight from `main`, so it never announces an update whose ZIP is missing.
- Once: `xcrun notarytool store-credentials "MorpheusBattery" --apple-id <Apple-ID> --team-id 93NTP8X5WB`.

### Logitech (HID++)

`LogitechBattery.swift` finds Logitech devices via `kIOHIDDeviceUsagePageKey` (0xFF00 on a receiver, 0xFF43 over Bluetooth), not via the primary usage. Over Bluetooth, macOS presents a device as a single HID device whose primary usage is keyboard or mouse; the HID++ collection then only appears in `DeviceUsagePairs`. Devices are opened one by one, Bluetooth keyboards only with Input Monitoring (`IOHIDCheckAccess`). Only name, device type and battery level are queried (features 0x0005, 0x1004, 0x1000); nothing on the devices is changed.

### App icon

`swift Tools/AppIcon.swift` redraws the app icon: the layers for `MorpheusBattery/AppIcon.icon` (macOS 26 and later) and the flat versions in `AppIcon.appiconset` for older versions.

## Contributing

Bug reports and pull requests are welcome – please open them here in [andreasgoetzke/MorpheusBattery](https://github.com/andreasgoetzke/MorpheusBattery) rather than in AirBattery. Please include your macOS version, the affected device and, for Bluetooth devices, the relevant part of `system_profiler SPBluetoothDataType -json`, and for Logitech devices also the `ioreg` output mentioned above.

Thanks to everyone who contributed:

- [@juanvisbal](https://github.com/juanvisbal): battery levels of Bluetooth keyboards and mice on macOS 27.2 ([#1](https://github.com/andreasgoetzke/MorpheusBattery/pull/1))

## About MorpheusBattery

MorpheusBattery is based on [AirBattery](https://github.com/lihaoyun6/AirBattery) by **lihaoyun6**. Thank you for the foundation.

Other projects used:

- [libimobiledevice](https://github.com/libimobiledevice/libimobiledevice): tools and libraries for connecting to iPhone and iPad (1.4.0, with libplist 2.8.1, libimobiledevice-glue 1.3.3, libusbmuxd 2.1.1 and [OpenSSL](https://www.openssl.org) 3.5.10 LTS). Built as universal binaries with `Tools/build-libimobiledevice.sh`; the license texts are in `MorpheusBattery/libimobiledevice/licenses`.
- [comptest](https://gist.github.com/nikias/ebc6e975dc908f3741af0f789c5b1088) by nikias: model for MorpheusBattery's own `Tools/libimobiledevice-tools/comptest.c`, which reads the Apple Watch battery level through the iPhone (without waiting for the device and without the original's crash when the iPhone is unreachable).
- [MultipeerKit](https://github.com/insidegui/MultipeerKit) 0.4.0 by insidegui: Nearcast on the local network.
- [Sparkle](https://sparkle-project.org) 2.10.1: updates, signed with EdDSA.
- [Swift Argument Parser](https://github.com/apple/swift-argument-parser) 1.5.0 by Apple: options of the `morpheusbattery` terminal command.

If MorpheusBattery is useful to you, a ⭐ on GitHub is much appreciated. It helps others find the app. Bugs and ideas are welcome as an [issue](https://github.com/andreasgoetzke/MorpheusBattery/issues). Thanks also to [AirBattery](https://github.com/lihaoyun6/AirBattery), which MorpheusBattery is based on.

## License

© 2026 Andreas Goetzke. Based on AirBattery © 2024–2025 lihaoyun6.

Released under the [GNU Affero General Public License 3.0](LICENSE).

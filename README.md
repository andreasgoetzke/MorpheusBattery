<p align="center">
<img src="./MorpheusBattery/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="160" height="160" alt="App-Symbol von MorpheusBattery" />
</p>

<h1 align="center">MorpheusBattery</h1>

<p align="center">Der Akkustand all deiner Geräte auf einen Blick: in der Menüleiste, im Dock und in Widgets.<br>
Ein Fork von <a href="https://github.com/lihaoyun6/AirBattery">AirBattery</a> von lihaoyun6.</p>

<p align="center">
<img src="./img/menu.png" width="420" alt="Geräte-Menü in der Menüleiste" />
<img src="./img/devices-window.png" width="380" alt="Fenster „Geräte“" />
</p>

## Was MorpheusBattery kann

- **Alle Geräte an einer Stelle:** iPhone, iPad, Apple Watch, AirPods, Magic Keyboard, Magic Mouse und Trackpad, dazu Bluetooth-Zubehör anderer Hersteller.
- **Auch Logitech:** Tastaturen und Mäuse wie MX Keys S und MX Master 4 am Logi-Bolt- oder Unifying-Empfänger. Den Akkustand liest MorpheusBattery direkt über das Logitech-Protokoll HID++, ohne Logi Options+.
- **Menü wie bei macOS:** Geräte nach Gruppen, Prozentzahl und Akku-Symbol, Aktionen im Untermenü: Akku-Hinweis, in der Menüleiste anzeigen, Namen kopieren, ausblenden.
- **Fenster „Geräte“:** Ein Klick aufs Dock-Symbol öffnet die Liste aller Geräte. Die Aktionen stehen per Rechtsklick bereit.
- **Widgets** für den Schreibtisch und die Mitteilungszentrale.
- **Akku-Hinweise:** Benachrichtigung, wenn ein Akku unter oder über einen Wert fällt.
- **Andere Macs:** Mit Nearcast siehst du auch die Geräte anderer Macs im lokalen Netzwerk.
- **Terminal:** Der Befehl `morpheusbattery` listet alle Geräte, auf Wunsch als JSON oder CSV.
- **Deutsch, Englisch und Chinesisch.** Die Sprache lässt sich in den Einstellungen unabhängig von macOS wählen.

<p align="center">
<img src="./img/settings-general.png" width="400" alt="Einstellungen, Bereich Allgemein" />
<img src="./img/settings-devices.png" width="400" alt="Einstellungen, Bereich Geräte" />
</p>

## Voraussetzungen

- macOS 15 oder neuer
- Für iPhone, iPad und Apple Watch: Die Geräte müssen diesem Mac vertrauen (siehe unten).

## Installieren

Ein fertiges Release gibt es noch nicht. Bis dahin baust du die App selbst:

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

## Fragen und Antworten

**Mein iPhone oder iPad fehlt.**
Prüfe, ob das Gerät diesem Mac vertraut und im selben Netzwerk ist (siehe oben). iPhone und iPad mit Mobilfunk lassen sich zusätzlich per Bluetooth finden. Das schaltest du unter Einstellungen › Geräte ein.

**Ein Gerät zeigt „Vor 12 Min. aktualisiert“.**
Der letzte Wert ist älter als zehn Minuten. Das Gerät ist dann meist ausgeschaltet, schläft oder ist außer Reichweite.

**Meine Logitech-Maus oder -Tastatur fehlt.**
Unter Einstellungen › Geräte muss „Logitech-Geräte suchen“ eingeschaltet sein. Unterstützt werden Geräte mit HID++ 2.0 am Logi-Bolt- oder Unifying-Empfänger. Nach dem Aufwachen des Mac dauert es etwa zehn Sekunden, bis die Werte wieder da sind.

**Warum braucht MorpheusBattery Bluetooth?**
Viele Geräte senden ihren Akkustand nur per Bluetooth. MorpheusBattery liest diese Werte, es verbindet sich nicht mit fremden Geräten.

**Wie nutze ich den Befehl im Terminal?**
Unter Einstellungen › Allgemein › Befehlszeilenwerkzeug auf „Installieren“ klicken. Danach zeigt `morpheusbattery` alle Geräte an. `morpheusbattery --json` oder `--csv` liefert sie maschinenlesbar.

## Für Entwickler

### Updates veröffentlichen (Sparkle)

- Feed: `https://raw.githubusercontent.com/andreasgoetzke/MorpheusBattery/main/appcast.xml`, eingetragen in `MorpheusBattery/Info.plist` zusammen mit dem öffentlichen EdDSA-Schlüssel.
- Der private Schlüssel liegt im Anmelde-Schlüsselbund, Konto „MorpheusBattery“. Signieren mit `sign_update --account MorpheusBattery <Datei>` oder `generate_appcast --account MorpheusBattery <Ordner>`. Sichern mit `generate_keys --account MorpheusBattery -x <Datei>`. Ohne diesen Schlüssel lassen sich keine Updates mehr ausliefern.
- Vor jedem Release die Build-Nummer (`CURRENT_PROJECT_VERSION`) erhöhen, Sparkle vergleicht sie.
- Für die Weitergabe muss die App mit „Developer ID Application“ signiert und notarisiert sein.

### App-Symbol

`swift Tools/AppIcon.swift` zeichnet das App-Symbol neu: die Ebenen für `MorpheusBattery/AppIcon.icon` (macOS 26 und neuer) und die flachen Fassungen in `AppIcon.appiconset` für ältere Versionen.

## Über MorpheusBattery

<p align="center">
<img src="./img/about.png" width="420" alt="Info-Fenster von MorpheusBattery" />
</p>

MorpheusBattery basiert auf [AirBattery](https://github.com/lihaoyun6/AirBattery) von **lihaoyun6**. Danke für die Grundlage.

Weitere verwendete Projekte:

- [libimobiledevice](https://github.com/libimobiledevice/libimobiledevice): Programme und Bibliotheken für die Verbindung zu iPhone und iPad (Stand `73b6fd1`).
- [comptest](https://gist.github.com/nikias/ebc6e975dc908f3741af0f789c5b1088) von nikias: liest den Akkustand der Apple Watch über das iPhone.
- [MultipeerKit](https://github.com/insidegui/MultipeerKit) von insidegui: Nearcast im lokalen Netzwerk.
- [Sparkle](https://sparkle-project.org): Updates.

## Lizenz

© 2026 Andreas Goetzke. Basiert auf AirBattery © 2024–2025 lihaoyun6.

Veröffentlicht unter der [GNU Affero General Public License 3.0](LICENSE).

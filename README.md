<p align="center">
<img src="./MorpheusBattery/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="160" height="160" alt="App-Symbol von MorpheusBattery" />
</p>

<h1 align="center">MorpheusBattery</h1>

<p align="center">Der Akkustand all deiner Geräte auf einen Blick: in der Menüleiste, im Dock und in Widgets.<br>
Ein Fork von <a href="https://github.com/lihaoyun6/AirBattery">AirBattery</a> von lihaoyun6.</p>

<p align="center"><a href="#deutsch">Deutsch</a> · <a href="#english">English</a></p>

<p align="center">
<img src="./img/menu.png" width="420" alt="Geräte-Menü in der Menüleiste" />
<img src="./img/devices-window.png" width="380" alt="Fenster „Geräte“" />
</p>

<a id="deutsch"></a>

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

Die aktuelle Version lädst du unter [Releases](https://github.com/andreasgoetzke/MorpheusBattery/releases/latest). ZIP entpacken, MorpheusBattery nach „Programme“ ziehen und starten. Die App ist von Apple notarisiert und aktualisiert sich danach selbst.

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
- `Tools/release.sh` baut, signiert (auch libimobiledevice und Sparkle), notarisiert, heftet und packt das ZIP. Danach den Eintrag in `appcast.xml` ergänzen und das ZIP als GitHub-Release hochladen. Einmalig: `xcrun notarytool store-credentials "MorpheusBattery" --apple-id <Apple-ID> --team-id 93NTP8X5WB`.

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

---

<a id="english"></a>

# MorpheusBattery (English)

The battery level of all your devices at a glance: in the menu bar, in the Dock and in widgets. A fork of [AirBattery](https://github.com/lihaoyun6/AirBattery) by lihaoyun6.

The screenshots above show the German interface. MorpheusBattery is also available in English and Chinese.

## What MorpheusBattery does

- **All devices in one place:** iPhone, iPad, Apple Watch, AirPods, Magic Keyboard, Magic Mouse and Trackpad, plus Bluetooth accessories from other makers.
- **Logitech too:** keyboards and mice such as MX Keys S and MX Master 4 on a Logi Bolt or Unifying receiver. MorpheusBattery reads their battery level directly via Logitech's HID++ protocol, without Logi Options+.
- **A menu like macOS:** devices in groups, percentage and battery symbol, actions in a submenu: battery alert, show in menu bar, copy name, hide.
- **"Devices" window:** clicking the Dock icon opens a list of all devices. Right-click a device for its actions.
- **Widgets** for the desktop and Notification Center.
- **Battery alerts:** a notification when a battery drops below or rises above a level.
- **Other Macs:** with Nearcast you also see the devices of other Macs on your local network.
- **Terminal:** the `morpheusbattery` command lists all devices, as JSON or CSV if you like.
- **German, English and Chinese.** You can choose the language in Settings, independently of macOS.

## Requirements

- macOS 15 or later
- For iPhone, iPad and Apple Watch: the devices must trust this Mac (see below).

## Installation

Download the latest version from [Releases](https://github.com/andreasgoetzke/MorpheusBattery/releases/latest). Unzip it, drag MorpheusBattery to Applications and launch it. The app is notarized by Apple and updates itself from then on.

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

## Questions and answers

**My iPhone or iPad is missing.**
Check that the device trusts this Mac and is on the same network (see above). iPhone and iPad with cellular can also be found via Bluetooth. Turn this on under Settings › Devices.

**A device shows "Updated 12 min ago".**
The last value is more than ten minutes old. The device is usually switched off, asleep or out of range.

**My Logitech mouse or keyboard is missing.**
Under Settings › Devices, "Discover Logitech devices" must be on. Devices with HID++ 2.0 on a Logi Bolt or Unifying receiver are supported. After the Mac wakes up, it takes about ten seconds until the values are back.

**Why does MorpheusBattery need Bluetooth?**
Many devices only send their battery level via Bluetooth. MorpheusBattery reads these values. It does not connect to other people's devices.

**How do I use the terminal command?**
Under Settings › General › Command Line Tool, click "Install". After that, `morpheusbattery` lists all devices, and `morpheusbattery --json` or `--csv` gives you machine-readable output.

## For developers

### Publishing updates (Sparkle)

- Feed: `https://raw.githubusercontent.com/andreasgoetzke/MorpheusBattery/main/appcast.xml`, set in `MorpheusBattery/Info.plist` together with the public EdDSA key.
- The private key is in the login keychain, account "MorpheusBattery". Sign with `sign_update --account MorpheusBattery <file>` or `generate_appcast --account MorpheusBattery <folder>`. Back it up with `generate_keys --account MorpheusBattery -x <file>`. Without this key, no further updates can be shipped.
- Increase the build number (`CURRENT_PROJECT_VERSION`) before every release, Sparkle compares it.
- `Tools/release.sh` builds, signs (including libimobiledevice and Sparkle), notarizes, staples and zips the app. Then add the entry to `appcast.xml` and upload the ZIP as a GitHub release. Once: `xcrun notarytool store-credentials "MorpheusBattery" --apple-id <Apple-ID> --team-id 93NTP8X5WB`.

### App icon

`swift Tools/AppIcon.swift` redraws the app icon: the layers for `MorpheusBattery/AppIcon.icon` (macOS 26 and later) and the flat versions in `AppIcon.appiconset` for older versions.

## About MorpheusBattery

MorpheusBattery is based on [AirBattery](https://github.com/lihaoyun6/AirBattery) by **lihaoyun6**. Thank you for the foundation.

Other projects used:

- [libimobiledevice](https://github.com/libimobiledevice/libimobiledevice): tools and libraries for connecting to iPhone and iPad (version `73b6fd1`).
- [comptest](https://gist.github.com/nikias/ebc6e975dc908f3741af0f789c5b1088) by nikias: reads the Apple Watch battery level through the iPhone.
- [MultipeerKit](https://github.com/insidegui/MultipeerKit) by insidegui: Nearcast on the local network.
- [Sparkle](https://sparkle-project.org): updates.

## License

© 2026 Andreas Goetzke. Based on AirBattery © 2024–2025 lihaoyun6.

Released under the [GNU Affero General Public License 3.0](LICENSE).

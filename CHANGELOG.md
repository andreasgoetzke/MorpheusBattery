# Änderungsprotokoll · Changelog

<a href="#deutsch">Deutsch</a> · <a href="#english">English</a>

Ausführliche Hinweise zu jeder Version stehen bei den [Releases auf GitHub](https://github.com/andreasgoetzke/MorpheusBattery/releases).

<a id="deutsch"></a>

## Deutsch

| Version | Neu |
|---|---|
| 1.11.0 | Neun weitere Sprachen: Bulgarisch, Finnisch, Griechisch, Kroatisch, Rumänisch, Slowakisch, Slowenisch, Tschechisch und Ungarisch – damit 23 Sprachen; Auswahl „MorpheusBattery zeigen in“ auf Polnisch korrigiert |
| 1.10.0 | Akkustand von Bluetooth-Mäusen und -Tastaturen anderer Hersteller (z. B. Mi Mouse, Keychron) unter neueren macOS-Versionen; AirPods Max 2 und AirPods Pro 3 werden erkannt; „Dieser Mac“ lässt sich aus der Liste ausblenden; die Suche nach iPhone und iPad per Bluetooth verbindet sich nur noch mit eigenen Geräten; sparsamere Abfrage von Bluetooth-Geräten; Symbol für das MacBook Neo; keine Fehlermeldungen mehr im Systemprotokoll von MacBooks |
| 1.9.2 | Weitere Absicherung gegen Abstürze, wenn sich nach dem Aufwachen mehrere Bluetooth-Geräte gleichzeitig verbinden |
| 1.9.1 | Angeheftete Geräte zeigen nach dem Aufwachen des Macs wieder ihr eigenes Symbol statt des Bluetooth-Symbols; mögliche Abstürze nach dem Aufwachen behoben |
| 1.9.0 | Kurzbefehle und Siri; Ladeerinnerung „Bald laden“ aus der Prognose; Hinweis „Lange nicht gesehen“; Akkuzustand (Kapazität, Ladezyklen) für Mac, iPhone und iPad; Verlauf als CSV exportieren; AirPods im Verlauf links und rechts getrennt; Menüleiste zeigt wahlweise das Gerät mit dem niedrigsten Akkustand |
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

<a id="english"></a>

## English

Detailed notes for every version are in the [GitHub releases](https://github.com/andreasgoetzke/MorpheusBattery/releases).

| Version | What's new |
|---|---|
| 1.11.0 | Nine more languages: Bulgarian, Croatian, Czech, Finnish, Greek, Hungarian, Romanian, Slovak and Slovenian – 23 languages in total; fixed the "Show MorpheusBattery" option in Polish |
| 1.10.0 | Battery level of third-party Bluetooth mice and keyboards (e.g. Mi Mouse, Keychron) on newer macOS versions; AirPods Max 2 and AirPods Pro 3 are recognised; "This Mac" can be hidden from the list; discovering iPhone and iPad via Bluetooth only connects to your own devices; lighter polling of Bluetooth devices; icon for the MacBook Neo; no more error messages in the system log on MacBooks |
| 1.9.2 | Further protection against crashes when several Bluetooth devices reconnect at the same time after waking up |
| 1.9.1 | Pinned devices show their own icon again after the Mac wakes up instead of the Bluetooth icon; fixed possible crashes after waking up |
| 1.9.0 | Shortcuts and Siri; "Charge Soon" reminder from the estimate; "Not seen for a while" reminder; battery health (capacity, charge cycles) for Mac, iPhone and iPad; export the history as CSV; AirPods left and right separate in the history; the menu bar can show the device with the lowest battery |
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

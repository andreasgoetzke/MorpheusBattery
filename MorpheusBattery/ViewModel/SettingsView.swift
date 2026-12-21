//
//  SettingsView.swift
//  MorpheusBattery
//
//  Einstellungsfenster nach den macOS-Vorgaben: Tabs in der Symbolleiste,
//  gruppierte Formulare, Erklärungen als Fußzeile unter dem Abschnitt.
//

import SwiftUI
import ServiceManagement
import WidgetKit

struct SettingsView: View {
    @AppStorage("showDebug") var showDebug: Bool = false
    /// Debug-Start (-showSettings): Tab, mit dem das Fenster aufgeht
    static var initialTab = "general"
    @State private var tab = SettingsView.initialTab

    var body: some View {
        TabView(selection: $tab) {
            GeneralView()
                .tabItem { Label("General", systemImage: "gearshape") }
                .tag("general")
            DevicesView()
                .tabItem { Label("Devices", systemImage: "keyboard.badge.ellipsis") }
                .tag("devices")
            DisplayView()
                .tabItem { Label("Display", systemImage: "menubar.dock.rectangle") }
                .tag("display")
            WidgetView()
                .tabItem { Label("Widgets", systemImage: "square.grid.2x2") }
                .tag("widgets")
            NearcastView()
                .tabItem { Label("Other Macs", systemImage: "macbook.and.iphone") }
                .tag("nearcast")
            if showDebug {
                DebugView()
                    .tabItem { Label("Debug", systemImage: "ladybug") }
                    .tag("debug")
            }
        }
        .frame(width: 560)
    }
}

// MARK: - Allgemein

struct GeneralView: View {
    @AppStorage("showOn") var showOn = "sbar"
    @AppStorage("launchAtLogin") var launchAtLogin = false
    @AppStorage("showDebug") var showDebug: Bool = false
    @State private var debugCount: Int = 0
    @State private var cltInstalled: Bool = CommandLineTool.isInstalled()
    @State private var appLanguage: String = AppLanguage.current

    var body: some View {
        Form {
            Section {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { newValue in LoginItem.set(newValue) }
                    // In den Systemeinstellungen entfernt oder hinzugefügt: Schalter nachziehen
                    .onAppear { launchAtLogin = LoginItem.isEnabled }
                Picker("Show MorpheusBattery", selection: $showOn) {
                    Text("Menu Bar").tag("sbar")
                    Text("Dock").tag("dock")
                    Text("Both").tag("both")
                    Text("None").tag("none")
                }
                .onChange(of: showOn) { newValue in applyShowOn(newValue) }
            } header: {
                Text("Startup")
            } footer: {
                if showOn == "dock" || showOn == "both" {
                    Text("Displaying MorpheusBattery on the Dock will consume more power, it is better to use Menu Bar mode or Widgets.")
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Picker("App Language", selection: $appLanguage) {
                    Text("System Default").tag(AppLanguage.system)
                    Divider()
                    // Sprachnamen stehen immer in der eigenen Sprache
                    ForEach(AppLanguage.languages, id: \.code) { language in
                        Text(verbatim: language.name).tag(language.code)
                    }
                }
                .onChange(of: appLanguage) { newValue in
                    AppLanguage.set(newValue)
                    let alert = createAlert(level: .informational, title: "Relaunch Required", message: "Relaunch MorpheusBattery to apply this change", button1: "Relaunch Now", button2: "Later")
                    if alert.runModal() == .alertFirstButtonReturn { AppLanguage.relaunch() }
                }
            } header: {
                Text("Language")
            } footer: {
                Text("MorpheusBattery switches the language after a relaunch. Widgets always follow the macOS language.")
                    .foregroundStyle(.secondary)
            }

            Section("Update") {
                UpdaterSettingsView(updater: updaterController.updater)
                LabeledContent {
                    CheckForUpdatesView(updater: updaterController.updater)
                } label: {
                    if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
                        Text(verbatim: "MorpheusBattery \(version)")
                            .onTapGesture {
                                debugCount += 1
                                if debugCount > 9 {
                                    debugCount = 0
                                    showDebug.toggle()
                                }
                            }
                    }
                }
            }

            Section {
                LabeledContent {
                    HStack {
                        Text(cltInstalled ? "Installed" : "Not Installed")
                            .foregroundStyle(.secondary)
                        Button(cltInstalled ? "Uninstall" : "Install") {
                            if cltInstalled {
                                CommandLineTool.uninstall { updateCTL() }
                            } else {
                                CommandLineTool.install { updateCTL() }
                            }
                        }
                    }
                } label: {
                    Text(verbatim: "morpheusbattery")
                        .font(.body.monospaced())
                }
            } header: {
                Text("Command Line Tool")
            } footer: {
                Text("After installation, you can run \"morpheusbattery\" in your terminal to list all devices.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(height: 560)
    }

    func updateCTL() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            cltInstalled = CommandLineTool.isInstalled()
        }
    }
}

/// Zeigt MorpheusBattery in der Menüleiste, im Dock, in beiden oder nirgends
func applyShowOn(_ value: String) {
    let inMenuBar = value == "sbar" || value == "both"
    let inDock = value == "dock" || value == "both"
    statusBarItem.isVisible = inMenuBar
    for item in pinnedItems { item.isVisible = inMenuBar }
    NSApp.setActivationPolicy(inDock ? .regular : .accessory)
}

// MARK: - Geräte

struct DevicesView: View {
    @AppStorage("ideviceOverBLE") var ideviceOverBLE = false
    @AppStorage("readBTDevice") var readBTDevice = true
    @AppStorage("readBLEDevice") var readBLEDevice = false
    @AppStorage("readPencil") var readPencil = false
    @AppStorage("readIDevice") var readIDevice = true
    @AppStorage("readBTHID") var readBTHID = true
    @AppStorage("readLogitech") var readLogitech = true
    @AppStorage("updateInterval") var updateInterval = 1
    @AppStorage("disappearTime") var disappearTime = 20
    @AppStorage("twsMerge") var twsMerge = 5
    @AppStorage("whitelistMode") var whitelistMode = false
    @AppStorage("recordHistory") var recordHistory = true
    @AppStorage("forecastReminderHours") var forecastReminderHours = 48
    @AppStorage("unseenReminderDays") var unseenReminderDays = 7
    @State private var confirmClearHistory = false

    @State private var hiddenNames = (ud.object(forKey: "blackList") as? [String]) ?? []
    @State private var blockedItems = (ud.object(forKey: "blockedDevices") as? [String]) ?? []
    @State private var newBlockedName = ""
    private let intervals = [1, 2, 3, 5, 10, 15, 30]

    var body: some View {
        ScrollViewReader { proxy in
        Form {
            Section("Scanner") {
                Toggle(isOn: $readIDevice) {
                    Text("Discover iOS devices via Network")
                    Text("Your iPhone and iPad must trust this Mac.")
                }
                .onChange(of: readIDevice) { newValue in
                    // Nicht bis zum nächsten Suchlauf warten
                    if newValue { IDeviceBattery.shared.scanDevices() }
                }
                Toggle(isOn: $ideviceOverBLE) {
                    Text("Discover iOS devices via Bluetooth")
                    Text("Only iPhone and iPad with cellular.")
                }
                .onChange(of: ideviceOverBLE) { newValue in
                    if newValue { bleBattery.scan(longScan: true) }
                }
                Toggle(isOn: $readBTDevice) {
                    Text("Discover BT and BLE devices")
                    Text("Mouse, keyboard, headphones and more.")
                }
                Toggle(isOn: $readBTHID) {
                    Text("Discover more BT devices")
                    Text("Updates when a device connects or the Mac wakes up.")
                }
                Toggle(isOn: $readLogitech) {
                    Text("Discover Logitech devices")
                    Text("Via Logi Bolt or Unifying receiver and Bluetooth.")
                }
                .onChange(of: readLogitech) { newValue in
                    if newValue { LogitechBattery.shared.scanDevices() }
                }
                if readLogitech && LogitechHIDPP.needsInputMonitoring && !LogitechHIDPP.inputMonitoringGranted {
                    HStack {
                        Text("Logitech keyboards via Bluetooth need Input Monitoring access.")
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button("Open Settings") { LogitechBattery.openInputMonitoringSettings() }
                    }
                }
                Toggle(isOn: $readBLEDevice) {
                    Text("Discover more BLE devices")
                    Text("Beta. Also finds devices that aren't yours. Hide them below.")
                }
                Toggle(isOn: $readPencil) {
                    Text("Apple Pencil from your iPad")
                    Text("Beta. The level appears once you attach the pencil or open the Batteries widget on the iPad. May drain your iPad's battery faster.")
                }
            }

            Section {
                Picker("Refresh Interval", selection: $updateInterval) {
                    ForEach(intervals, id: \.self) { minutes in
                        Text("\(minutes) min").tag(minutes)
                    }
                    if !intervals.contains(updateInterval) {
                        Text("\(updateInterval) min").tag(updateInterval)
                    }
                }
                if updateDelay != updateInterval {
                    LabeledContent("Relaunch MorpheusBattery to apply this change") {
                        Button("Relaunch Now") { AppLanguage.relaunch() }
                    }
                }
                Picker("Remove Offline Device", selection: $disappearTime) {
                    Text("after 20min").tag(20)
                    Text("after 40min").tag(40)
                    Text("after 60min").tag(60)
                    Text("Never").tag(Int(UInt32.max))
                }
                LabeledContent("Earbud Merging Threshold") {
                    HStack(spacing: 4) {
                        Text("\(twsMerge) %").monospacedDigit()
                        Stepper("Earbud Merging Threshold", value: $twsMerge, in: 1...99).labelsHidden()
                    }
                }
            } header: {
                Text("Updating")
            } footer: {
                Text("If the difference in battery usage between the left and right earbuds is less than this value, MorpheusBattery will show them as one device.")
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle(isOn: $recordHistory) {
                    Text("Record Battery History")
                    Text("Keeps the battery level of all devices for 30 days, only on this Mac.")
                }
                Picker(selection: $forecastReminderHours) {
                    Text("Off").tag(0)
                    Text("1 day ahead").tag(24)
                    Text("2 days ahead").tag(48)
                    Text("3 days ahead").tag(72)
                } label: {
                    Text("Charge Reminder")
                    Text("For mice, keyboards and other accessories, based on the estimated time left.")
                }
                .disabled(!recordHistory)
                Picker(selection: $unseenReminderDays) {
                    Text("Off").tag(0)
                    Text("After 3 days").tag(3)
                    Text("After 7 days").tag(7)
                } label: {
                    Text("Not-Seen Reminder")
                    Text("For accessories that stop reporting, for example a mouse left in a drawer.")
                }
                .disabled(!recordHistory)
                LabeledContent("Delete the recorded history of all devices") {
                    Button("Delete History…") { confirmClearHistory = true }
                }
            } header: {
                Text("Battery History")
            } footer: {
                Text("Double-click a device in the Devices window or choose Battery History… in the menu bar menu to see the chart and the estimated time left.")
                    .foregroundStyle(.secondary)
            }
            .id("history")
            .confirmationDialog("Delete the battery history of all devices?", isPresented: $confirmClearHistory) {
                Button("Delete History", role: .destructive) { BatteryHistory.shared.clear() }
            }

            Section {
                if hiddenNames.isEmpty {
                    Text("No hidden devices").foregroundStyle(.secondary)
                }
                ForEach(hiddenNames, id: \.self) { name in
                    LabeledContent(name.displayName) {
                        Button("Show") {
                            hiddenNames.removeAll { $0 == name }
                            ud.set(hiddenNames, forKey: "blackList")
                            refeshPinnedBar()
                        }
                    }
                }
            } header: {
                Text("Hidden Devices")
            } footer: {
                Text("Devices you hide in the menu appear here.")
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle("Allowlist Mode", isOn: $whitelistMode)
                ForEach(blockedItems, id: \.self) { name in
                    LabeledContent(name) {
                        Button("Delete") { blockedItems.removeAll { $0 == name } }
                    }
                }
                HStack {
                    TextField("Enter Device Name", text: $newBlockedName)
                        .labelsHidden()
                        .onSubmit(addBlocked)
                    Button("Add", action: addBlocked)
                        .disabled(newBlockedName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            } header: {
                Text("Blocklist")
            } footer: {
                Text(whitelistMode ? "Only the following devices will be showed" : "The following devices will be ignored")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(height: 640)
        .onChange(of: blockedItems) { ud.setValue($0, forKey: "blockedDevices") }
        .onAppear {
            hiddenNames = (ud.object(forKey: "blackList") as? [String]) ?? []
            // Debug-Start (-scrollTo <id>): zu einem Abschnitt scrollen, für Bildschirmfotos
            if let i = CommandLine.arguments.firstIndex(of: "-scrollTo"), i + 1 < CommandLine.arguments.count {
                let id = CommandLine.arguments[i + 1]
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { proxy.scrollTo(id, anchor: .bottom) }
            }
        }
        }
    }

    private func addBlocked() {
        let name = newBlockedName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        if !blockedItems.contains(name) { blockedItems.append(name) }
        newBlockedName = ""
    }
}

// MARK: - Darstellung

struct DisplayView: View {
    @AppStorage("appearance") var appearance = "auto"
    @AppStorage("showThisMac") var showThisMac = "icon"
    @AppStorage("carouselMode") var carouselMode = true
    @AppStorage("colorfulBattery") var colorfulBattery = false
    @AppStorage("iosBatteryStyle") var iosBatteryStyle = false
    @AppStorage("intBattOnStatusBar") var intBattOnStatusBar = true
    @AppStorage("statusBarSource") var statusBarSource = "mac"
    @AppStorage("batteryPercent") var batteryPercent = "outside"
    @AppStorage("hideLevel") var hideLevel = 90
    private let levelList = [95, 90, 80, 70, 60, 50, 40, 30, 20, 10]
    private let hasBattery = InternalBattery.status.hasBattery

    var body: some View {
        Form {
            Section {
                Picker("Menu Bar Shows", selection: $statusBarSource) {
                    Text("This Mac's Battery").tag("mac")
                    Text("Device with Lowest Battery").tag("lowest")
                }
                Toggle("Dynamic Battery Icon", isOn: $intBattOnStatusBar)
                    .disabled(statusBarSource == "lowest")
                Group {
                    Toggle("Colorful Battery Icon", isOn: $colorfulBattery)
                    Picker("Battery Icon Style", selection: $iosBatteryStyle) {
                        Text("macOS").tag(false)
                        Text("iOS").tag(true)
                    }
                    Picker("Show Percentage", selection: $batteryPercent) {
                        Text("Hidden").tag("hide")
                        Text("Inside").tag("inside")
                        Text("Outside").tag("outside")
                    }
                    Picker("Hide percentage when above", selection: $hideLevel) {
                        Text("Never").tag(100)
                        ForEach(levelList, id: \.self) { number in
                            Text("\(number) %").tag(number)
                        }
                        if !levelList.contains(hideLevel) && hideLevel != 100 {
                            Text("\(hideLevel) %").tag(hideLevel)
                        }
                    }
                    .disabled(batteryPercent == "hide")
                }
                .disabled(!intBattOnStatusBar || statusBarSource == "lowest")
            } header: {
                Text("Menu Bar")
            } footer: {
                if statusBarSource == "lowest" {
                    Text("Shows the device with the lowest battery level, not counting this Mac. Devices that are charging only count when all of them are charging.")
                        .foregroundStyle(.secondary)
                } else if !hasBattery {
                    Text("These settings apply to Macs with a built-in battery.")
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Picker("Appearance", selection: $appearance) {
                    Text("Automatic").tag("auto")
                    Text("Light").tag("false")
                    Text("Dark").tag("true")
                }
                .pickerStyle(.segmented)
                Picker("Built-in Battery Style", selection: $showThisMac) {
                    Text("Hidden").tag("hidden")
                    Text("Device Icon").tag("icon")
                    Text("Percent").tag("percent")
                }
                Toggle("Carousel Mode", isOn: $carouselMode)
            } header: {
                Text("Dock")
            } footer: {
                Text("Cycle through all found devices in the Dock icon")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(height: 480)
    }
}

// MARK: - Widgets

struct WidgetView: View {
    @AppStorage("revListOnWidget") var revListOnWidget = false
    @AppStorage("widgetInterval") var widgetInterval = 0

    var body: some View {
        Form {
            Section {
                Toggle("Reverse Device List", isOn: $revListOnWidget)
                Picker("Refresh Interval", selection: $widgetInterval) {
                    Text("System Default").tag(-1)
                    Text("Same as Refresh Interval").tag(0)
                }
                LabeledContent("Reload All Widgets") {
                    Button("Reload") {
                        MorpheusBatteryModel.writeData()
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                }
            } header: {
                Text("Widgets")
            } footer: {
                Text("System Default: Determined by macOS\n\nSame as Refresh Interval: as often as MorpheusBattery looks for devices")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(height: 320)
    }
}

// MARK: - Andere Macs (Nearcast)

struct NearcastView: View {
    @AppStorage("nearCast") var nearCast = false
    @AppStorage("ncGroupID") var ncGroupID = ""
    @State private var copied = false

    private var groupIDValid: Bool { ncGroupID != "" && isGroudIDValid(id: ncGroupID) }

    var body: some View {
        Form {
            Section {
                Toggle("Enable Nearcast", isOn: $nearCast)
                    .disabled(!groupIDValid && !nearCast)
                    .onChange(of: nearCast) { newValue in
                        if newValue && groupIDValid {
                            netcastService.resume()
                        } else {
                            netcastService.stop()
                        }
                    }
                LabeledContent("Group ID") {
                    HStack {
                        TextField("Group ID", text: $ncGroupID)
                            .labelsHidden()
                            .font(.body.monospaced())
                            .disabled(nearCast)
                        Button("New") {
                            ncGroupID = "nc-" + randomString(length: 20)
                        }
                        .disabled(nearCast)
                        Button(copied ? "Copied" : "Copy") {
                            copyToClipboard(ncGroupID)
                            copied = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copied = false }
                        }
                        .disabled(!groupIDValid)
                    }
                }
            } header: {
                Text("Nearcast")
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    if !groupIDValid {
                        Text("Please create or enter a valid Group ID before use!")
                    }
                    Text("Nearcast will broadcast your battery data within the local network.")
                    Text("Your data has been encrypted using the group id, don't share it with others.")
                    Text("Do not add too many Macs to a group, this can be tiring for the router!")
                }
                .foregroundStyle(.secondary)
            }

            Section("Peer Info") {
                LabeledContent("Local ID") {
                    Text(netcastService.transceiver.localPeerId ?? "")
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                }
            }
        }
        .formStyle(.grouped)
        .frame(height: 420)
    }
}

// MARK: - Fehlersuche

struct DebugView: View {
    @AppStorage("test_debug") var test_debug = false
    @AppStorage("test_hasib") var test_hasib = false
    @AppStorage("test_acpower") var test_ac = false
    @AppStorage("test_full") var test_full = false
    @AppStorage("test_iblevel") var test_iblevel = 100
    @AppStorage("showDebug") var showDebug: Bool = false

    @State private var deviceName: String = "Virtual Device"
    @State private var deviceType: String = "virtual"
    @State private var batteryLevel: Int = 100
    @State private var isCharging: Bool = false
    @State private var lowPower: Bool = false

    var body: some View {
        Form {
            Section {
                Toggle("Debug Mode", isOn: $test_debug)
                LabeledContent("Data Folder") {
                    Button("Open") { NSWorkspace.shared.open(ncFolder.deletingLastPathComponent()) }
                }
            }
            Section("Built-in Battery") {
                Toggle("Built-in Battery", isOn: $test_hasib)
                Toggle("AC Powered", isOn: $test_ac)
                Toggle("Paused", isOn: $test_full)
                Stepper(value: $test_iblevel, in: 1...100) {
                    LabeledContent("Level", value: "\(test_iblevel) %")
                }
            }
            Section("Remote Battery") {
                TextField("Device Name", text: $deviceName)
                TextField("Device Type", text: $deviceType)
                Stepper(value: $batteryLevel, in: 0...100) {
                    LabeledContent("Level", value: "\(batteryLevel) %")
                }
                Toggle("Charging", isOn: $isCharging)
                Toggle("Low Power", isOn: $lowPower)
                LabeledContent("Create Item") {
                    Button("Add") {
                        let device = Device(deviceID: randomString(length: 10), deviceType: deviceType, deviceName: deviceName, batteryLevel: batteryLevel, isCharging: isCharging ? 1 : 0, lowPower: lowPower, lastUpdate: Date().timeIntervalSince1970)
                        MorpheusBatteryModel.updateDevice(device)
                    }
                }
            }
            Section {
                Button("Hide Debug Menu") {
                    test_debug = false
                    showDebug = false
                }
            }
        }
        .formStyle(.grouped)
        .frame(height: 560)
    }
}

/// Sprache der App, unabhängig von der Sprache von macOS
enum AppLanguage {
    static let system = "system"
    static let languages: [(code: String, name: String)] = [
        ("cs", "Čeština"),
        ("da", "Dansk"),
        ("de", "Deutsch"),
        ("en", "English"),
        ("es", "Español"),
        ("fr", "Français"),
        ("hr", "Hrvatski"),
        ("it", "Italiano"),
        ("hu", "Magyar"),
        ("nl", "Nederlands"),
        ("nb", "Norsk bokmål"),
        ("pl", "Polski"),
        ("pt", "Português"),
        ("ro", "Română"),
        ("sk", "Slovenčina"),
        ("sl", "Slovenščina"),
        ("fi", "Suomi"),
        ("sv", "Svenska"),
        ("tr", "Türkçe"),
        ("el", "Ελληνικά"),
        ("bg", "Български"),
        ("zh-Hans", "简体中文"),
        ("zh-Hant", "繁體中文"),
    ]

    /// Gewählte Sprache oder `system`, wenn die App der Sprache von macOS folgt
    static var current: String {
        // Nur die Einstellung der App selbst zählt, nicht die globale von macOS
        guard let domain = Bundle.main.bundleIdentifier,
              let own = UserDefaults.standard.persistentDomain(forName: domain)?["AppleLanguages"] as? [String],
              let first = own.first else { return system }
        // macOS schreibt bei der Sprachwahl je App auch Codes mit Region („pt-BR“, „zh-Hans-CN“)
        return languages.first(where: { first == $0.code || first.hasPrefix($0.code + "-") })?.code ?? system
    }

    static func set(_ code: String) {
        if code == system {
            ud.removeObject(forKey: "AppleLanguages")
        } else {
            ud.set([code], forKey: "AppleLanguages")
        }
        ud.synchronize()
    }

    /// Startet MorpheusBattery neu, etwa nach einem Sprachwechsel
    static func relaunch() {
        let path = Bundle.main.bundlePath
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", path]
        try? task.run()
        NSApp.terminate(nil)
    }
}

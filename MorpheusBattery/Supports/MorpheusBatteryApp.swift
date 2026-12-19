//
//  MorpheusBatteryApp.swift
//  MorpheusBattery
//
//  Created by apple on 2023/9/4.
//
import AppKit
import SwiftUI
import WidgetKit
import UserNotifications
import IOBluetooth
import Sparkle
import ServiceManagement

let fd = FileManager.default
let ud = UserDefaults.standard
var updaterController: SPUStandardUpdaterController!
var statusBarItem: NSStatusItem!
var pinnedItems = [NSStatusItem]()
var netcastService: MultipeerService = MultipeerService(serviceType: "morpheusbat-nc")
let ncFolder = fd.urls(for: .libraryDirectory, in: .userDomainMask).first!.appendingPathComponent("Containers/\(MorpheusBatteryModel.key)/Data/Documents/NearcastData")
let systemUUID = getMacDeviceUUID()
let deviceMenu = DeviceMenuController()
let dockMenu = DeviceMenuController(forDock: true)
let bleBattery = BLEBattery()
let btdBattery = BTDBattery()
var updateDelay = 1
var keepAliveActivity: NSObjectProtocol? = nil

@main
struct MorpheusBatteryApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    init() {
        // If you want to start the updater manually, pass false to startingUpdater and call .startUpdater() later
        // This is where you can also pass an updater delegate if you need one
        updaterController = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        registerNotificationCategory()
    }
    
    var body: some Scene {
        Settings {
            SettingsView()
        }
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About MorpheusBattery") { openAboutPanel() }
            }
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, UNUserNotificationCenterDelegate {
    @AppStorage("showOn") var showOn = "sbar"
    @AppStorage("machineType") var machineType = "mac"
    @AppStorage("deviceName") var deviceName = "Mac"
    @AppStorage("ncGroupID") var ncGroupID = ""
    @AppStorage("nearCast") var nearCast = false
    @AppStorage("launchAtLogin") var launchAtLogin = false
    @AppStorage("intBattOnStatusBar") var intBattOnStatusBar = true
    @AppStorage("batteryPercent") var batteryPercent = "outside"
    @AppStorage("alertSound") var alertSound = true
    @AppStorage("readBTHID") var readBTHID = true
    @AppStorage("hideLevel") var hideLevel = 90
    @AppStorage("disappearTime") var disappearTime = 20
    @AppStorage("whitelistMode") var whitelistMode = false
    @AppStorage("iosBatteryStyle") var iosBatteryStyle = false
    @AppStorage("updateInterval") var updateInterval = 1
    @AppStorage("carouselMode") var carouselMode = true
    
    //加载旧版设置项
    @AppStorage("alertLevel") var alertLevel = 10
    @AppStorage("fullyLevel") var fullyLevel = 100
    
    var startTime = Date()
    let nc = NSWorkspace.shared.notificationCenter
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        
        if response.actionIdentifier == "DELAY_30_MIN" {
            let deviceName = response.notification.request.content.userInfo["customInfo"] as? String ?? ""
            lowPowerNoteDelay[deviceName] = Date().timeIntervalSince1970 + 1800
            // Nach Ablauf der 30 Minuten soll der Hinweis erneut erscheinen
            batteryAlertsSent = batteryAlertsSent.filter { !$0.hasSuffix(":" + deviceName) }
            if var unseen = ud.dictionary(forKey: "unseenNotified") {
                unseen[deviceName] = nil
                ud.set(unseen, forKey: "unseenNotified")
            }
        }
        completionHandler()
    }
    
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // Klick aufs Dock-Symbol öffnet das Fenster „Geräte“
        DevicesWindowController.shared.show()
        return false
    }
    
    func applicationWillFinishLaunching(_ notification: Notification) {
        // default defaults (used if not set)
        ud.register(
            defaults: [
                "showOn": "sbar",
                "machineType": "mac",
                "deviceName": "Mac",
                "launchAtLogin": false,
                "intBattOnStatusBar": true,
                "statusBarSource": "mac",
                "deviceOnWidget": "",
                "updateInterval": 1,
                "widgetInterval": 0,
                "forecastReminderHours": 48,
                "unseenReminderDays": 7,
                "hideLevel": 90,
                "nearCast": false,
                "readBTHID": true,
                "readLogitech": true,
                "whitelistMode": false,
                "neverRemindMe": [String]()
            ]
        )
        
        updateDelay = updateInterval
        machineType = getMacDeviceType()
        deviceName = getMacDeviceName()
        InternalBattery.status = getPowerState()
        
        if showOn == "dock" || showOn == "both" { NSApp.setActivationPolicy(.regular) }
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds, .withTimeZone]
        
        //处理旧版偏好设置
        if let alertList = (ud.object(forKey: "alertList") ?? []) as? [String] {
            let alerts: [btAlert] = alertList.map({
                btAlert(name: $0, full: fullyLevel == 100 ? 99 : fullyLevel, fullOn: true, fullSound: alertSound, low: alertLevel, lowOn: true, lowSound: alertSound)
            })
            ud.set([], forKey: "alertList")
            ud.set(object: alerts, forKey: "alertList")
        }
        
        if !fd.fileExists(atPath: ncFolder.path) {
            do {
                try fd.createDirectory(at: ncFolder, withIntermediateDirectories: true, attributes: nil)
                print("ℹ️ Folder created at: \(ncFolder.path)")
            } catch {
                print("⚠️ Failed to create folder: \(error)")
            }
        } else {
            let oldFiles = getFiles(withExtension: "json", in: ncFolder)
            for url in oldFiles { try? fd.removeItem(at: url) }
        }
        
        startTime = Date()
        nc.addObserver(self, selector: #selector(onDisplayWake), name: NSWorkspace.screensDidWakeNotification, object: nil)
        IOBluetoothDevice.register(forConnectNotifications: self, selector: #selector(deviceIsConnected(notification:fromDevice:)))
        NSAppleEventManager.shared().setEventHandler(self, andSelector: #selector(handleURLEvent(_:replyEvent:)), forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL))
        LoginItem.migrateHelper()
        launchAtLogin = LoginItem.isEnabled
        migrateCaseNames()
        BatteryHistory.shared.splitMergedPods()
        print("⚙️ Launch MorpheusBattery at login = \(launchAtLogin)")
        print("⚙️ Icon mode = \(showOn)")
        if ncGroupID != "" { if nearCast { netcastService.resume() } }
        if let result = process(path: "/usr/sbin/system_profiler", arguments: ["SPBluetoothDataType", "-json"]) { SPBluetoothDataModel.shared.data = result }
        
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error { print("⚠️ Notification authorization denied: \(error.localizedDescription)") }
        }
        UNUserNotificationCenter.current().delegate = self
        
        // Von einer abgestürzten früheren Instanz übrig gebliebene Pencil-Mithörer beenden
        PencilListener.killOrphans()
        bleBattery.startScan()
        btdBattery.startScan()
        MagicBattery.shared.startScan()
        IDeviceBattery.shared.startScan()
        LogitechBattery.shared.startScan()
        BatteryHistory.shared.start()
        
        restartStaleWidgetExtension()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            MorpheusBatteryModel.writeData()
            _ = MorpheusBatteryModel.singleDeviceName()
            WidgetCenter.shared.reloadAllTimelines()
        }
        
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusBarItem.button {
            button.target = self
            let ib = getPowerState()
            let iconView = NSHostingView(rootView: mainBatteryView())
            if ib.hasBattery && intBattOnStatusBar {
                iconView.frame = NSRect(x: 0, y: 0, width: 42, height: 21.5)
            } else {
                iconView.frame = NSRect(x: 0, y: 0, width: 36, height: 21.5)
            }
            button.image = NSImage()
            button.addSubview(iconView)
            button.frame = iconView.frame
            button.setAccessibilityLabel("MorpheusBattery")
        }
        statusBarItem.menu = deviceMenu.menu
        statusBarItem.isVisible = !(showOn == "dock" || showOn == "none")
        NSApp.dockTile.contentView = NSHostingView(rootView: MultiBatteryView())
        NSApp.dockTile.display()
        if nearCast {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                netcastService.refeshAll()
            }
        }
    }
    
    /// Nach einem Update läuft die Widget-Erweiterung oft noch aus der alten Version weiter. macOS lehnt dann
    /// jedes Neuladen ab („Bundle version did not match“), und das Widget zeigt stundenlang alte Werte.
    /// Beim ersten Start einer neuen Version die alte Erweiterung beenden; macOS startet sie neu.
    private func restartStaleWidgetExtension() {
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        guard ud.string(forKey: "lastLaunchedBuild") != build else { return }
        ud.set(build, forKey: "lastLaunchedBuild")
        let pkill = Process()
        pkill.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
        pkill.arguments = ["-f", "MorpheusBatteryWidgetExtension.appex/Contents/MacOS/MorpheusBatteryWidgetExtension"]
        try? pkill.run()
        pkill.waitUntilExit()
    }

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        let opts: ProcessInfo.ActivityOptions = [.automaticTerminationDisabled, .suddenTerminationDisabled]
        keepAliveActivity = ProcessInfo.processInfo.beginActivity(options: opts, reason: "MorpheusBattery menu bar monitoring")
        #if DEBUG
        // Bildschirmfoto des Akku-Hinweis-Dialogs ohne Klick
        if CommandLine.arguments.contains("-showAlertDialog") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                AlertWindowController.shared.showAlert(
                    with: btAlert(name: "Magic Keyboard", full: 80, fullOn: true, fullSound: true, low: 20, lowOn: true, lowSound: false),
                    iconName: "keyboard.fill", onConfirm: { _ in })
            }
        }
        // Menüleisten-Menü nach <Sekunden> öffnen (für Screenshots): -showMenu <Sekunden>
        if let i = CommandLine.arguments.firstIndex(of: "-showMenu"), i + 1 < CommandLine.arguments.count,
           let delay = Double(CommandLine.arguments[i + 1]) {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { statusBarItem.button?.performClick(nil) }
        }
        // Info-Fenster öffnen (für Screenshots): -showAbout
        if let i = CommandLine.arguments.firstIndex(of: "-showAbout") {
            let delay = i + 1 < CommandLine.arguments.count ? Double(CommandLine.arguments[i + 1]) ?? 2 : 2
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { AboutWindowController.shared.show() }
        }
        // Einstellungen auf einem Tab öffnen: -showSettings <general|devices|display|widgets|nearcast>
        // Ladeerinnerung sofort prüfen statt nach 5 Minuten: -testForecast
        if CommandLine.arguments.contains("-testForecast") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 25) { batteryAlert() }
        }
        if let i = CommandLine.arguments.firstIndex(of: "-showSettings"), i + 1 < CommandLine.arguments.count {
            SettingsView.initialTab = CommandLine.arguments[i + 1]
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { openSettingPanel() }
        }
        // Rechtsklick-Menü des ersten angehefteten Geräts prüfen und dessen letzten Eintrag (Ablösen) wählen: -testUnpinMenu
        if CommandLine.arguments.contains("-testUnpinMenu") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 20) {
                guard let name = pinnedItems.first?.button?.toolTip else { FileHandle.standardError.write("TESTUNPIN keine Symbole\n".data(using: .utf8)!); return }
                let menu = PinnedItemMenu.shared.menu(for: name)
                FileHandle.standardError.write("TESTUNPIN Menü für \(name): \(menu.items.map { $0.isSeparatorItem ? "—" : $0.title })\n".data(using: .utf8)!)
                menu.performActionForItem(at: menu.items.count - 1)
                FileHandle.standardError.write("TESTUNPIN danach: Symbole \(pinnedItems.compactMap { $0.button?.toolTip }), Liste \(ud.stringArray(forKey: "pinnedList") ?? [])\n".data(using: .utf8)!)
            }
        }
        // Hauptmenü aufbauen, Einträge und Gerätemenüs ausgeben, dann „Battery History…“ wählen: -testMainMenu
        if CommandLine.arguments.contains("-testMainMenu") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 20) {
                let controller = DeviceMenuController()
                controller.rebuild()
                let items = controller.menu.items
                FileHandle.standardError.write("TESTMENU \(items.map { $0.isSeparatorItem ? "—" : "\($0.title)\($0.isEnabled ? "" : " (aus)")" })\n".data(using: .utf8)!)
                for item in items where item.submenu != nil {
                    FileHandle.standardError.write("TESTMENU   \(item.title): \(item.submenu!.items.map { $0.isSeparatorItem ? "—" : $0.title })\n".data(using: .utf8)!)
                }
                if let i = items.firstIndex(where: { $0.title == "Battery History…".local }) { controller.menu.performActionForItem(at: i) }
            }
        }
        // Akku-Verlauf eines Geräts ohne Klick: -showHistory "<Gerätename>" [-week | -month]
        if let i = CommandLine.arguments.firstIndex(of: "-showHistory"), i + 1 < CommandLine.arguments.count {
            let name = CommandLine.arguments[i + 1]
            // Geräte erscheinen erst nach und nach: bis zu fünf Minuten warten
            var tries = 0
            Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { timer in
                tries += 1
                if let d = deviceGroups().flatMap(\.devices).first(where: { $0.deviceName == name }) {
                    HistoryWindowController.shared.show(d, range: CommandLine.arguments.contains("-month") ? .month : CommandLine.arguments.contains("-week") ? .week : .day)
                    timer.invalidate()
                } else if tries > 150 { timer.invalidate() }
            }
        }
        #endif

        if readBTHID {
            // Bootstrap Enhanced HID scan incrementally with a short initial window
            DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
                LogReader.shared.run(.bootstrap)
            }
        }
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        if let act = keepAliveActivity { ProcessInfo.processInfo.endActivity(act) }
        BatteryHistory.shared.flush()

        // Nur die eigenen Mithörer beenden, nicht jedes idevicesyslog auf dem Mac
        PencilListener.shared.stopAllNow()
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                    willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }
    
    @objc func onDisplayWake() {
        // Bluetooth-Liste von macOS neu einlesen: Die vor dem Ruhezustand gelesene kennt frisch verbundene Geräte nicht
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 8) { SPBluetoothDataModel.shared.refeshData { _ in } }
        // Logitech-Geräte melden sich nach dem Aufwachen erst wieder beim Empfänger an
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { LogitechBattery.shared.scanDevices() }
        if readBTHID {
            DispatchQueue.global().asyncAfter(deadline: .now() + 10) {
                LogReader.shared.run(.wake)
            }
        }
    }
    
    private let btConnectQueue = DispatchQueue(label: "de.morpheusbattery.btconnect", qos: .utility)

    @objc func deviceIsConnected(notification: IOBluetoothUserNotification, fromDevice device: IOBluetoothDevice) {
        if readBTHID {
            let now = Date()
            if now.timeIntervalSince(startTime) >= 10 {
                if let name = device.name, let macAdd = device.addressString {
                    if MorpheusBatteryModel.checkIfBlocked(name: name) { return }
                        print("ℹ️ \(name) (\(macAdd)) connected")
                        // IOBluetoothDevice ist nicht threadsicher: hier auf dem aufrufenden Thread lesen und nur
                        // das Ergebnis mitnehmen, damit das Gerät nicht im Hintergrund freigegeben wird
                        let isAppleDevice = device.isAppleDevice
                        // Nacheinander statt parallel: Nach dem Aufwachen verbinden sich oft mehrere Geräte zugleich
                        btConnectQueue.async {
                            usleep(2500000)
                            if !isAppleDevice {
                                SPBluetoothDataModel.shared.refeshData { _ in
                                    LogReader.shared.run(.connect)
                                    MagicBattery.shared.getIOBTBattery()
                                    MagicBattery.shared.getOtherBTBattery()
                                }
                            } else {
                                if let device = MorpheusBatteryModel.getByName(name) {
                                    if ["Trackpad", "Keyboard", "MMouse", "Mouse"].contains(device.deviceType) {
                                        SPBluetoothDataModel.shared.refeshData { _ in MagicBattery.shared.scanDevices() }
                                    }
                                } else {
                                    SPBluetoothDataModel.shared.refeshData { _ in MagicBattery.shared.scanDevices() }
                                }
                            }
                        }
                }
            }
        }
    }
    
    @objc func handleURLEvent(_ event: NSAppleEventDescriptor, replyEvent: NSAppleEventDescriptor) {
        if let urlString = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue,
           let url = URL(string: urlString) {
            if url.scheme == "morpheusbattery"{
                switch url.host {
                case "writedata" :
                    print("Writing data to disk...")
                    MorpheusBatteryModel.writeData()
                case "reloadwingets" :
                    print("Reloading all widgets...")
                    MorpheusBatteryModel.writeData()
                    WidgetCenter.shared.reloadAllTimelines()
                default: print("Unknow command!")
                }
            }
        }
    }
     
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        dockMenu.rebuild()
        return dockMenu.menu
    }
}

extension NSImage {
    func resized(to maxSize: NSSize) -> NSImage {
        let aspectWidth = maxSize.width / self.size.width
        let aspectHeight = maxSize.height / self.size.height
        let aspectRatio = min(aspectWidth, aspectHeight)
        
        let newSize = NSSize(width: self.size.width * aspectRatio, height: self.size.height * aspectRatio)
        
        let newImage = NSImage(size: newSize)
        newImage.lockFocus()
        self.draw(in: NSRect(origin: .zero, size: newSize),
                  from: NSRect(origin: .zero, size: self.size),
                  operation: .sourceOver,
                  fraction: 1.0)
        newImage.unlockFocus()
        
        return newImage
    }
}

public extension UserDefaults {
    func set<T: Codable>(object: T, forKey: String) {
        if let jsonData = try? JSONEncoder().encode(object) {
            set(jsonData, forKey: forKey)
        }
    }
    
    func get<T: Codable>(objectType: T.Type, forKey: String) -> T? {
        guard let result = value(forKey: forKey) as? Data else {
            return nil
        }

        return try? JSONDecoder().decode(objectType, from: result)
    }
}

/// Rechtsklick auf ein angeheftetes Gerät in der Menüleiste: kleines Menü zum Ablösen
final class PinnedItemMenu: NSObject {
    static let shared = PinnedItemMenu()

    @objc func clicked(_ sender: NSStatusBarButton) {
        guard let name = sender.toolTip,
              let item = pinnedItems.first(where: { $0.button === sender }) else { return }
        // Menü nur für diesen Klick anhängen, sonst öffnet es auch der Linksklick
        item.menu = menu(for: name)
        sender.performClick(nil)
        item.menu = nil
    }

    func menu(for name: String) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        let title = NSMenuItem(title: name, action: nil, keyEquivalent: "")
        title.isEnabled = false
        menu.addItem(title)
        if let d = deviceGroups().flatMap(\.devices).first(where: { $0.deviceName == name }), d.hasBattery {
            menu.addItem(ActionMenuItem(title: "Battery History…".local) { HistoryWindowController.shared.show(d) })
        }
        menu.addItem(.separator())
        menu.addItem(ActionMenuItem(title: "Unpin This Device".local) { DeviceActions.unpin(name) })
        return menu
    }
}

/// Zuletzt gesetztes Symbol je angeheftetem Gerät
var pinnedIcons: [String: String] = [:]

private func pinnedImage(_ icon: String) -> NSImage? {
    guard let image = NSImage(named: icon) ?? NSImage(named: "questionmark.circle.fill") else { return nil }
    let resized = image.resized(to: NSSize(width: 17, height: 17))
    resized.isTemplate = true
    return resized
}

func refeshPinnedBar(unpin: String? = nil) {
    var pinnedList = (ud.object(forKey: "pinnedList") as? [String]) ?? []
    if let unpin = unpin { pinnedList.removeAll(where: { $0 == unpin }) }
    // Nichts mehr angeheftet: verbliebene Symbole entfernen (sonst bleibt das zuletzt abgelöste Gerät bis zum Neustart stehen)
    if pinnedList.isEmpty {
        let expItems = pinnedItems
        pinnedItems.removeAll()
        DispatchQueue.main.async { for e in expItems { NSStatusBar.system.removeStatusItem(e) } }
        return
    }
    var allDevices = MorpheusBatteryModel.getAll()
    let ncFiles = getFiles(withExtension: "json", in: ncFolder)
    for ncFile in ncFiles { allDevices += MorpheusBatteryModel.ncGetAll(url: ncFile) }
    let pinnedDevices = allDevices.filter({ pinnedList.contains($0.deviceName) })
    let deviceNames = pinnedDevices.map({ $0.deviceName })
    for device in pinnedDevices {
        let icon = getDeviceIcon(device)
        if let index = pinnedItems.firstIndex(where: { $0.button?.toolTip == device.deviceName }) {
            pinnedItems[index].button?.title = "\(device.batteryLevel)\(device.isCharging != 0  ? "⚡︎" : "%")"
            // Symbol nachziehen, wenn sich der Gerätetyp geändert hat (z. B. nach dem Aufwachen erst „Bluetooth“)
            if pinnedIcons[device.deviceName] != icon, let button = pinnedItems[index].button {
                button.image = pinnedImage(icon)
                pinnedIcons[device.deviceName] = icon
            }
        } else {
            let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            if let button = statusItem.button {
                button.image = pinnedImage(icon)
                pinnedIcons[device.deviceName] = icon
                button.title = "\(device.batteryLevel)\(device.isCharging != 0  ? "⚡︎" : "%")"
                button.toolTip = device.deviceName
                button.target = PinnedItemMenu.shared
                button.action = #selector(PinnedItemMenu.clicked(_:))
                button.sendAction(on: [.rightMouseUp])
            }
            pinnedItems.append(statusItem)
        }
    }
    let expItems = pinnedItems.filter({ !pinnedList.contains($0.button?.toolTip ?? "") || !deviceNames.contains($0.button?.toolTip ?? "") })
    let expNames = expItems.map({ $0.button?.toolTip ?? "" })
    DispatchQueue.main.async { for e in expItems { NSStatusBar.system.removeStatusItem(e) } }
    pinnedItems.removeAll{ expNames.contains($0.button?.toolTip ?? "") }
}

/// „Beim Anmelden öffnen“: MorpheusBattery trägt sich selbst als Anmeldeobjekt ein (SMAppService.mainApp).
/// So erscheint die App in den Systemeinstellungen unter „Allgemein > Anmeldeobjekte > Beim Anmelden öffnen“
/// und lässt sich dort auch entfernen. Bis 1.8.10 startete ein eigener Helfer die App; den listet macOS nur
/// unter „Im Hintergrund erlauben“. Er wird beim ersten Start einmalig durch den Eintrag der App ersetzt.
enum LoginItem {
    static let app = SMAppService.mainApp
    static let helper = SMAppService.loginItem(identifier: "de.morpheusbattery.helper")

    /// Eingeschaltet, auch wenn macOS noch auf die Bestätigung in den Systemeinstellungen wartet
    static var isEnabled: Bool { app.status == .enabled || app.status == .requiresApproval }

    static func set(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        do {
            if enabled { try app.register() } else { try app.unregister() }
        } catch {
            print("⚠️ Anmeldeobjekt: \(error.localizedDescription)")
        }
    }

    /// Alten Helfer abmelden; war er eingeschaltet, stattdessen die App selbst eintragen
    static func migrateHelper() {
        guard !ud.bool(forKey: "loginItemMigrated") else { return }
        let helperWasOn = helper.status == .enabled
            || NSWorkspace.shared.runningApplications.contains { $0.bundleIdentifier == "de.morpheusbattery.helper" }
        if helper.status != .notRegistered { try? helper.unregister() }
        if helperWasOn { set(true) }
        ud.set(true, forKey: "loginItemMigrated")
    }
}

/// Bis 1.8.9 hieß die Ladecase auf Chinesisch „(充电盒)“ bzw. „(充電盒)“, weil der Zusatz übersetzt in den
/// Gerätenamen einging. Verlauf, Hinweise, Sperr- und Ausblendliste sowie angeheftete Geräte einmalig auf den
/// einheitlichen Namen umstellen.
func migrateCaseNames() {
    guard !ud.bool(forKey: "caseNamesMigrated") else { return }
    let old = [" (充电盒)", " (充電盒)"]
    func fixed(_ name: String) -> String {
        for o in old where name.hasSuffix(o) { return String(name.dropLast(o.count)) + caseSuffix }
        return name
    }
    for key in ["pinnedList", "blockedDevices", "blackList"] {
        if let list = ud.object(forKey: key) as? [String] {
            var seen = Set<String>()
            ud.set(list.map(fixed).filter { seen.insert($0).inserted }, forKey: key)
        }
    }
    if let alerts = ud.get(objectType: [btAlert].self, forKey: "alertList") {
        var seen = Set<String>()
        let renamed = alerts.map { btAlert(name: fixed($0.name), full: $0.full, fullOn: $0.fullOn, fullSound: $0.fullSound, low: $0.low, lowOn: $0.lowOn, lowSound: $0.lowSound) }
        ud.set(object: renamed.filter { seen.insert($0.name).inserted }, forKey: "alertList")
    }
    if let single = ud.string(forKey: "deviceOnWidget") { ud.set(fixed(single), forKey: "deviceOnWidget") }
    for name in BatteryHistory.shared.allNames where fixed(name) != name {
        BatteryHistory.shared.rename(name, to: fixed(name))
    }
    ud.set(true, forKey: "caseNamesMigrated")
}

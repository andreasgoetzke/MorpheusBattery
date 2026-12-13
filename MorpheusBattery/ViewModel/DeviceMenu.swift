//
//  DeviceMenu.swift
//  MorpheusBattery
//
//  Geräte-Menü in der Menüleiste und im Dock, aufgebaut wie das Batterie- und
//  das Bluetooth-Menü von macOS: Geräte nach Gruppen, Aktionen im Untermenü,
//  Befehle als Menüzeilen mit Tastenkürzel.
//

import AppKit
import SwiftUI

// MARK: - Gruppen und Zustände

struct DeviceGroup {
    let title: String
    let devices: [Device]
    let isRemote: Bool
}

private let mobileTypes: Set<String> = ["iPhone", "iPad", "iPod", "Watch", "RealityDevice", "ApplePencil", "Pencil", "MobilePhone"]

/// Alle angezeigten Geräte, nach Gruppen geordnet
func deviceGroups(includeRemote: Bool = true) -> [DeviceGroup] {
    var groups = [DeviceGroup]()
    let ibStatus = InternalBattery.status
    if ibStatus.hasBattery {
        groups.append(DeviceGroup(title: "This Mac".local, devices: [ib2ab(ibStatus)], isRemote: false))
    }
    let local = MorpheusBatteryModel.getAll()
    let accessories = local.filter { !mobileTypes.contains($0.deviceType) }
    let mobiles = local.filter { mobileTypes.contains($0.deviceType) }
    if !accessories.isEmpty { groups.append(DeviceGroup(title: "Accessories".local, devices: accessories, isRemote: false)) }
    if !mobiles.isEmpty { groups.append(DeviceGroup(title: "iPhone, iPad and Watch".local, devices: mobiles, isRemote: false)) }
    if includeRemote && ud.bool(forKey: "nearCast") {
        for url in getFiles(withExtension: "json", in: ncFolder) {
            let devices = MorpheusBatteryModel.ncGetAll(url: url)
            // Das erste Gerät einer Nearcast-Datei ist der andere Mac selbst
            if let mac = devices.first {
                groups.append(DeviceGroup(title: mac.deviceName, devices: devices, isRemote: true))
            }
        }
    }
    return groups
}

/// Farbe wie bei macOS: grün beim Laden, gelb im Stromsparmodus, rot ab 20 % abwärts, sonst keine
func batteryTint(_ d: Device) -> NSColor? {
    if isCharging(d) { return .systemGreen }
    if d.lowPower { return .systemYellow }
    if d.batteryLevel <= 20 { return .systemRed }
    return nil
}

func isCharging(_ d: Device) -> Bool {
    // 5 heißt: am Netzteil, Laden pausiert
    if d.deviceID == "@MacInternalBattery" { return d.isCharging != 0 && d.acPowered }
    return d.isCharging != 0 && d.isCharging != 5
}

/// SF Symbol für den Akkustand
func batterySymbolName(_ d: Device) -> String {
    if isCharging(d) { return "battery.100percent.bolt" }
    switch d.batteryLevel {
    case ..<13: return "battery.0percent"
    case ..<38: return "battery.25percent"
    case ..<63: return "battery.50percent"
    case ..<88: return "battery.75percent"
    default: return "battery.100percent"
    }
}

/// Wie lange der letzte Wert her ist, falls er älter als 10 Minuten ist
func staleText(_ d: Device) -> String? {
    if d.deviceID == "@MacInternalBattery" { return nil }
    let reference = d.realUpdate != 0 ? d.realUpdate : d.lastUpdate
    let minutes = Int((Date().timeIntervalSince1970 - reference) / 60)
    guard minutes >= 10 else { return nil }
    return String(format: "Updated %lld min ago".local, minutes)
}

/// Vorlesetext für VoiceOver, z. B. „MX Master 4, 40 Prozent, lädt“
func accessibilityText(_ d: Device) -> String {
    guard d.hasBattery else { return d.deviceName }
    var text = String(format: "%@, %lld percent".local, d.deviceName, d.batteryLevel)
    if isCharging(d) { text += ", " + "charging".local }
    return text
}

func deviceIconImage(_ d: Device, size: CGFloat = 16) -> NSImage? {
    guard let icon = NSImage(named: getDeviceIcon(d))?.resized(to: NSSize(width: size, height: size)) else { return nil }
    // Mittig in ein festes Quadrat, damit die Gerätenamen im Menü bündig stehen.
    let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
        icon.draw(in: NSRect(x: (rect.width - icon.size.width) / 2, y: (rect.height - icon.size.height) / 2,
                             width: icon.size.width, height: icon.size.height))
        return true
    }
    image.isTemplate = true
    return image
}

// MARK: - Aktionen für ein Gerät

enum DeviceActions {
    static func alert(for d: Device) -> btAlert? {
        (ud.get(objectType: [btAlert].self, forKey: "alertList") ?? []).first { $0.name == d.deviceName }
    }

    static func editAlert(_ d: Device) {
        let existing = alert(for: d)
        let start = existing ?? btAlert(name: d.deviceName, full: 80, fullOn: true, fullSound: true, low: 20, lowOn: true, lowSound: true)
        NSApp.activate(ignoringOtherApps: true)
        AlertWindowController.shared.showAlert(with: start, iconName: getDeviceIcon(d), onConfirm: { newAlert in
            var list = ud.get(objectType: [btAlert].self, forKey: "alertList") ?? []
            list.removeAll { $0.name == d.deviceName }
            list.append(newAlert)
            ud.set(object: list, forKey: "alertList")
        }, onCancel: {})
    }

    static func isPinned(_ d: Device) -> Bool {
        ((ud.object(forKey: "pinnedList") as? [String]) ?? []).contains(d.deviceName)
    }

    static func unpin(_ name: String) {
        var list = (ud.object(forKey: "pinnedList") as? [String]) ?? []
        list.removeAll { $0 == name }
        ud.set(list, forKey: "pinnedList")
        refeshPinnedBar(unpin: name)
    }

    static func togglePin(_ d: Device) {
        var list = (ud.object(forKey: "pinnedList") as? [String]) ?? []
        if list.contains(d.deviceName) {
            unpin(d.deviceName)
        } else {
            list.append(d.deviceName)
            ud.set(list, forKey: "pinnedList")
            refeshPinnedBar()
        }
    }

    static func hide(_ d: Device) {
        var list = (ud.object(forKey: "blackList") as? [String]) ?? []
        if !list.contains(d.deviceName) { list.append(d.deviceName) }
        ud.set(list, forKey: "blackList")
        refeshPinnedBar()
    }

    static func unhide(_ name: String) {
        var list = (ud.object(forKey: "blackList") as? [String]) ?? []
        list.removeAll { $0 == name }
        ud.set(list, forKey: "blackList")
        refeshPinnedBar()
    }

    static func canTransfer(_ d: Device) -> Bool {
        ud.bool(forKey: "nearCast") && ["Trackpad", "Keyboard", "Mouse", "MMouse"].contains(d.deviceType)
    }

    static func transfer(_ d: Device, to peer: String) {
        createNotification(title: "Transmitting".local, message: String(format: "%@ from %@".local, d.deviceName, peer), interval: 1)
        DispatchQueue.global(qos: .background).async {
            if BTTool.disconnect(mac: d.deviceID) {
                netcastService.transDevice(device: d, to: peer)
            } else {
                createNotification(title: "Transmission Failed".local, message: String(format: "Failed to disconnect %@!".local, d.deviceName))
            }
        }
    }
}

// MARK: - Menü

final class DeviceMenuController: NSObject, NSMenuDelegate {
    let menu = NSMenu()
    private let forDock: Bool
    /// Rechter Rand der Prozentzahl, abhängig vom längsten Gerätenamen
    private var levelTab: CGFloat = 250

    init(forDock: Bool = false) {
        self.forDock = forDock
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        rebuild()
    }

    func rebuild() {
        menu.removeAllItems()
        let groups = deviceGroups()
        let font = NSFont.menuFont(ofSize: 0)
        let longest = groups.flatMap { $0.devices }.map { ($0.deviceName as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        levelTab = max(220, ceil(longest) + 100)
        if groups.isEmpty {
            let empty = NSMenuItem(title: "No Device Found!".local, action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        }
        for (index, group) in groups.enumerated() {
            if index > 0 { menu.addItem(.separator()) }
            menu.addItem(.sectionHeader(title: group.title))
            for device in group.devices {
                menu.addItem(deviceItem(device, remote: group.isRemote))
            }
        }

        let hidden = (ud.object(forKey: "blackList") as? [String]) ?? []
        if !hidden.isEmpty {
            menu.addItem(.separator())
            let hiddenItem = NSMenuItem(title: "Hidden Devices".local, action: nil, keyEquivalent: "")
            let submenu = NSMenu()
            for name in hidden {
                let item = ActionMenuItem(title: name) { DeviceActions.unhide(name) }
                item.toolTip = "Show".local
                submenu.addItem(item)
            }
            hiddenItem.submenu = submenu
            menu.addItem(hiddenItem)
        }

        // Im Dock-Menü ergänzt macOS selbst „Optionen“, „Einblenden“ und „Beenden“
        guard !forDock else { return }
        menu.addItem(.separator())
        // Akku-Verlauf für alle Geräte (im Fenster mit ← / → blättern) und Update-Suche
        let history = ActionMenuItem(title: "Battery History…".local) { HistoryWindowController.shared.showAny() }
        history.isEnabled = !HistorySelection.candidates().isEmpty
        menu.addItem(history)
        let updates = ActionMenuItem(title: "Check for Updates…".local) {
            NSApp.activate(ignoringOtherApps: true)
            updaterController.checkForUpdates(nil)
        }
        updates.isEnabled = updaterController?.updater.canCheckForUpdates ?? false
        menu.addItem(updates)
        menu.addItem(.separator())
        let settings = ActionMenuItem(title: "Settings...".local, key: ",") { openSettingPanel() }
        menu.addItem(settings)
        menu.addItem(ActionMenuItem(title: "About MorpheusBattery".local) { openAboutPanel() })
        menu.addItem(.separator())
        menu.addItem(ActionMenuItem(title: "Quit MorpheusBattery".local, key: "q") { NSApp.terminate(nil) })
    }

    private func deviceItem(_ d: Device, remote: Bool) -> NSMenuItem {
        let item = NSMenuItem(title: d.deviceName, action: nil, keyEquivalent: "")
        item.image = deviceIconImage(d)
        // Ab macOS 27 blendet AppKit Bilder in Menüpunkten sonst aus.
        if #available(macOS 27.0, *) { item.preferredImageVisibility = .visible }
        item.attributedTitle = deviceTitle(d)
        item.setAccessibilityLabel(accessibilityText(d))
        if d.deviceID == "@MacInternalBattery" {
            let status = InternalBattery.status
            if !status.timeLeft.isEmpty {
                item.subtitle = (status.isCharging ? "Until Full:" : "Until Empty:").local + " " + status.timeLeft
            }
        } else if let stale = staleText(d) {
            item.subtitle = stale
        }
        item.submenu = actionsMenu(d, remote: remote)
        return item
    }

    /// Name links, Prozent und Akku-Symbol rechtsbündig
    private func deviceTitle(_ d: Device) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.tabStops = [NSTextTab(textAlignment: .right, location: levelTab)]
        let font = NSFont.menuFont(ofSize: 0)
        let title = NSMutableAttributedString(string: d.deviceName, attributes: [.font: font, .paragraphStyle: paragraph])
        guard d.hasBattery else { return title }
        var levelAttributes: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: font.pointSize - 1, weight: .regular), .paragraphStyle: paragraph]
        let tint = batteryTint(d)
        if let tint { levelAttributes[.foregroundColor] = tint }
        title.append(NSAttributedString(string: "\t\(d.batteryLevel) %  ", attributes: levelAttributes))
        let config = NSImage.SymbolConfiguration(pointSize: font.pointSize, weight: .regular)
            .applying(tint.map { NSImage.SymbolConfiguration(paletteColors: [$0, .secondaryLabelColor]) } ?? NSImage.SymbolConfiguration(hierarchicalColor: .labelColor))
        if let symbol = NSImage(systemSymbolName: batterySymbolName(d), accessibilityDescription: nil)?.withSymbolConfiguration(config) {
            let attachment = NSTextAttachment()
            attachment.image = symbol
            attachment.bounds = CGRect(x: 0, y: -2, width: symbol.size.width, height: symbol.size.height)
            title.append(NSAttributedString(attachment: attachment))
        }
        return title
    }

    private func actionsMenu(_ d: Device, remote: Bool) -> NSMenu {
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        if d.hasBattery {
            let alertItem = ActionMenuItem(title: "Battery Alert…".local) { DeviceActions.editAlert(d) }
            alertItem.state = DeviceActions.alert(for: d) != nil ? .on : .off
            submenu.addItem(alertItem)
        }
        if d.deviceID != "@MacInternalBattery" {
            let pinItem = ActionMenuItem(title: "Pin to Menu Bar".local) { DeviceActions.togglePin(d) }
            pinItem.state = DeviceActions.isPinned(d) ? .on : .off
            submenu.addItem(pinItem)
        }
        submenu.addItem(ActionMenuItem(title: "Copy Device Name".local) { copyToClipboard(d.deviceName) })
        if !remote && DeviceActions.canTransfer(d) {
            let transferItem = NSMenuItem(title: "Transfer to...".local, action: nil, keyEquivalent: "")
            let peers = NSMenu()
            let available = netcastService.transceiver.availablePeers
            if available.isEmpty {
                let none = NSMenuItem(title: "No Available Peers".local, action: nil, keyEquivalent: "")
                none.isEnabled = false
                peers.addItem(none)
            }
            for peer in available {
                peers.addItem(ActionMenuItem(title: peer.name) { DeviceActions.transfer(d, to: peer.name) })
            }
            transferItem.submenu = peers
            submenu.addItem(.separator())
            submenu.addItem(transferItem)
        }
        if !remote && d.deviceID != "@MacInternalBattery" {
            submenu.addItem(.separator())
            submenu.addItem(ActionMenuItem(title: "Hide From List".local) { DeviceActions.hide(d) })
        }
        return submenu
    }
}

/// Menüzeile, die eine Closure ausführt
final class ActionMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(title: String, key: String = "", handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(run), keyEquivalent: key)
        target = self
    }

    required init(coder: NSCoder) { fatalError("init(coder:) wird nicht genutzt") }

    @objc private func run() { handler() }
}

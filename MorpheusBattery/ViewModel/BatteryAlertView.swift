//
//  BatteryAlertView.swift
//  MorpheusBattery
//
//  Created by apple on 2024/10/18.
//

import SwiftUI

struct btAlert: Codable, Equatable {
    let name: String
    let full: Int
    let fullOn: Bool
    let fullSound: Bool
    let low: Int
    let lowOn: Bool
    let lowSound: Bool
}

/// Akku-Hinweis für ein Gerät: normales macOS-Fenster mit gruppiertem Formular,
/// „Abbrechen“ (Esc) und „Sichern“ (Return) unten rechts, „Löschen“ links.
struct AlertInputView: View {
    @State private var full: Int
    @State private var low: Int
    @State private var fullOn: Bool
    @State private var lowOn: Bool
    @State private var fullSound: Bool
    @State private var lowSound: Bool

    let name: String
    let iconName: String
    let canDelete: Bool
    var onConfirm: (btAlert) -> Void
    var onDelete: () -> Void
    var onCancel: () -> Void

    init(alert: btAlert, iconName: String, canDelete: Bool, onConfirm: @escaping (btAlert) -> Void,
         onDelete: @escaping () -> Void, onCancel: @escaping () -> Void) {
        name = alert.name
        _full = State(initialValue: alert.full)
        _low = State(initialValue: alert.low)
        _fullOn = State(initialValue: alert.fullOn)
        _lowOn = State(initialValue: alert.lowOn)
        _fullSound = State(initialValue: alert.fullSound)
        _lowSound = State(initialValue: alert.lowSound)
        self.iconName = iconName
        self.canDelete = canDelete
        self.onConfirm = onConfirm
        self.onDelete = onDelete
        self.onCancel = onCancel
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    HStack(spacing: 10) {
                        Image(iconName)
                            .resizable()
                            .renderingMode(.template)
                            .scaledToFit()
                            .frame(width: 24, height: 24)
                        Text(name.displayName).font(.headline)
                    }
                }
                Section {
                    Toggle("Notify me when battery charged above:", isOn: $fullOn)
                    levelSlider(value: Binding(get: { full }, set: { full = lowOn ? max($0, low + 1) : $0 }), on: fullOn)
                    Toggle("Play Sound", isOn: $fullSound).disabled(!fullOn)
                }
                Section {
                    Toggle("Notify me when battery goes below:", isOn: $lowOn)
                    levelSlider(value: Binding(get: { low }, set: { low = fullOn ? min($0, full - 1) : $0 }), on: lowOn)
                    Toggle("Play Sound", isOn: $lowSound).disabled(!lowOn)
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
            HStack {
                if canDelete {
                    Button("Delete", role: .destructive, action: onDelete)
                }
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    onConfirm(btAlert(name: name, full: full, fullOn: fullOn, fullSound: fullSound,
                                      low: low, lowOn: lowOn, lowSound: lowSound))
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding([.horizontal, .bottom], 20)
            .padding(.top, 4)
        }
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func levelSlider(value: Binding<Int>, on: Bool) -> some View {
        HStack(spacing: 12) {
            Slider(value: Binding(get: { Double(value.wrappedValue) }, set: { value.wrappedValue = Int($0.rounded()) }),
                   in: 1...99)
                .labelsHidden()
            Text("\(value.wrappedValue) %")
                .monospacedDigit()
                .foregroundStyle(on ? getPowerColor(value.wrappedValue) : .secondary)
                .frame(width: 44, alignment: .trailing)
        }
        .disabled(!on)
    }

    func getPowerColor(_ level: Int) -> Color {
        if level <= 10 { return .red }
        if level <= 20 { return .myYellow }
        return .green
    }
}

/// Ein Fenster für den Akku-Hinweis; ein neuer Aufruf ersetzt den Inhalt
final class AlertWindowController {
    static let shared = AlertWindowController()
    private var window: NSWindow?

    func showAlert(with alert: btAlert, iconName: String, onConfirm: @escaping (btAlert) -> Void, onCancel: @escaping () -> Void = {}) {
        let list = ud.get(objectType: [btAlert].self, forKey: "alertList") ?? []
        let view = AlertInputView(
            alert: alert, iconName: iconName, canDelete: list.contains { $0.name == alert.name },
            onConfirm: { [weak self] newAlert in
                self?.window?.close()
                onConfirm(newAlert)
            },
            onDelete: { [weak self] in
                var list = ud.get(objectType: [btAlert].self, forKey: "alertList") ?? []
                list.removeAll { $0.name == alert.name }
                ud.set(object: list, forKey: "alertList")
                self?.window?.close()
            },
            onCancel: { [weak self] in
                self?.window?.close()
                onCancel()
            })
        let hosting = NSHostingController(rootView: view)
        hosting.sizingOptions = [.preferredContentSize]
        if window == nil {
            let window = NSWindow(contentViewController: hosting)
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.isRestorable = false
            self.window = window
        } else {
            window?.contentViewController = hosting
        }
        window?.title = String(format: "Battery Alert for %@".local, alert.name.displayName)
        window?.center()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

/// Ladeerinnerung aus der Prognose des Akku-Verlaufs: „reicht noch etwa 2 Tage“. Nur für Zubehör wie Maus und
/// Tastatur, das man selten lädt; iPhone, Watch, AirPods und den Mac lädt man ohnehin regelmäßig.
/// Einmal je Entladephase; wieder scharf, sobald das Gerät lädt oder die Prognose deutlich darüber liegt.
func forecastReminder(_ devices: [Device], notify: (String, String, String, Bool, Device) -> Void) {
    let hours = Double(ud.integer(forKey: "forecastReminderHours"))
    guard hours > 0, BatteryHistory.isEnabled else { return }
    for device in devices where forecastEligible(device) {
        let key = "forecast:" + device.deviceName
        guard !isCharging(device),
              let e = BatteryHistory.shared.estimate(for: device.deviceName, level: device.batteryLevel) else {
            batteryAlertsSent.remove(key); continue
        }
        if e.remainingHours < hours {
            notify(key, "Charge Soon".local,
                   String(format: "\"%@\" at %lld %%: %@".local, device.deviceName.displayName, device.batteryLevel, remainingText(e)),
                   true, device)
        } else if e.remainingHours > hours * 1.5 {
            batteryAlertsSent.remove(key)
        }
    }
}

func forecastEligible(_ d: Device) -> Bool {
    d.hasBattery && d.deviceID != "@MacInternalBattery" && !mobileTypes.contains(d.deviceType) && !d.deviceType.hasPrefix("ap_")
}

/// Bereits gezeigte Hinweise („low:Name“ / „full:Name“). Ein Hinweis erscheint einmal, wenn die Schwelle
/// über- bzw. unterschritten wird, und erst wieder, nachdem der Zustand vorbei war oder „30 Minuten später“ abgelaufen ist.
var batteryAlertsSent = Set<String>()

func batteryAlert() {
    @AppStorage("nearCast") var nearCast = false
    
    let now = Date()
    lowPowerNoteDelay = lowPowerNoteDelay.filter { $0.value >= now.timeIntervalSince1970 }
    
    let alertList = ud.get(objectType: [btAlert].self, forKey: "alertList") ?? []
    var allDevices = MorpheusBatteryModel.getAll()
    let ibStatus = InternalBattery.status
    if ibStatus.hasBattery { allDevices.append(ib2ab(ibStatus)) }
    let ncFiles = getFiles(withExtension: "json", in: ncFolder)
    for ncFile in ncFiles { allDevices += MorpheusBatteryModel.ncGetAll(url: ncFile) }

    func notify(_ key: String, _ title: String, _ body: String, _ sound: Bool, _ device: Device) {
        // Zurückgestellt: dieses Gerät überspringen (nicht die Prüfung aller weiteren abbrechen)
        if let delay = lowPowerNoteDelay[device.deviceName], delay > now.timeIntervalSince1970 { return }
        guard batteryAlertsSent.insert(key).inserted else { return }
        createNotification(title: title, message: body, alertSound: sound, delay: true, info: device.deviceName)
        if nearCast, let info = netcastService.createInfo(title: title, info: body) { netcastService.sendMessage(info) }
    }

    forecastReminder(MorpheusBatteryModel.getAll(), notify: notify)

    for device in allDevices {
        guard let alert = alertList.first(where: { $0.name == device.deviceName }) else { continue }
        let lowKey = "low:" + device.deviceName, fullKey = "full:" + device.deviceName
        if device.batteryLevel < alert.low && device.isCharging == 0 && alert.lowOn {
            notify(lowKey, "Low Battery".local,
                   String(format: "\"%@\" remaining battery %d%%".local, device.deviceName.displayName, device.batteryLevel),
                   alert.lowSound, device)
        } else {
            batteryAlertsSent.remove(lowKey)
        }
        if device.batteryLevel > alert.full && device.isCharging != 0 && alert.fullOn {
            notify(fullKey, "Fully Charged".local,
                   String(format: "\"%@\" battery has reached %d%%".local, device.deviceName.displayName, device.batteryLevel),
                   alert.fullSound, device)
        } else {
            batteryAlertsSent.remove(fullKey)
        }
    }
}

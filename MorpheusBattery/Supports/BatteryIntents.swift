//
//  BatteryIntents.swift
//  MorpheusBattery
//
//  Kurzbefehle und Siri: Akkustände abfragen (App Intents). Ergänzt die AppleScript-Befehle.
//

import AppIntents
import Foundation

/// Alle Geräte mit Akku, wie im Menü (ohne ausgeblendete), je Name einmal
@MainActor func batteryDeviceList() -> [Device] {
    var seen = Set<String>()
    return deviceGroups().flatMap(\.devices).filter { $0.hasBattery && seen.insert($0.deviceName).inserted }
}

/// Gerät mit dem niedrigsten Akkustand, ohne den Mac selbst. Geräte, die gerade laden, nur wenn alle laden.
@MainActor func lowestBatteryDevice() -> Device? {
    let list = batteryDeviceList().filter { $0.deviceID != "@MacInternalBattery" }
    let notCharging = list.filter { $0.isCharging == 0 }
    return (notCharging.isEmpty ? list : notCharging).min { $0.batteryLevel < $1.batteryLevel }
}

struct BatteryDeviceEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Device"
    static var defaultQuery: BatteryDeviceQuery { BatteryDeviceQuery() }

    let id: String
    @Property(title: "Battery Level") var level: Int
    @Property(title: "Charging") var charging: Bool

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(id.displayName)", subtitle: "\(level) %")
    }

    init(_ d: Device) {
        id = d.deviceName
        level = d.batteryLevel
        charging = d.isCharging != 0
    }

    var spoken: String { String(format: "\"%@\": %lld %%".local, id.displayName, level) }
}

struct BatteryDeviceQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [BatteryDeviceEntity] {
        await MainActor.run { batteryDeviceList() }.filter { identifiers.contains($0.deviceName) }.map(BatteryDeviceEntity.init)
    }

    func suggestedEntities() async throws -> [BatteryDeviceEntity] {
        await MainActor.run { batteryDeviceList() }.map(BatteryDeviceEntity.init)
    }
}

struct NoBatteryDevicesError: Error, CustomLocalizedStringResourceConvertible {
    var localizedStringResource: LocalizedStringResource { "No devices with a battery found." }
}

struct GetBatteryLevelIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Battery Level"
    static let description = IntentDescription("Returns the battery level of a device in percent.")

    @Parameter(title: "Device") var device: BatteryDeviceEntity

    static var parameterSummary: some ParameterSummary { Summary("Get battery level of \(\.$device)") }

    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let name = device.id
        let current = await MainActor.run { batteryDeviceList().first { $0.deviceName == name } }.map(BatteryDeviceEntity.init) ?? device
        return .result(value: current.level, dialog: IntentDialog(stringLiteral: current.spoken))
    }
}

struct GetAllBatteryLevelsIntent: AppIntent {
    static let title: LocalizedStringResource = "Get All Battery Levels"
    static let description = IntentDescription("Returns all devices with a battery and their battery levels.")

    func perform() async throws -> some IntentResult & ReturnsValue<[BatteryDeviceEntity]> & ProvidesDialog {
        let list = await MainActor.run { batteryDeviceList() }.map(BatteryDeviceEntity.init)
        guard !list.isEmpty else { throw NoBatteryDevicesError() }
        return .result(value: list, dialog: IntentDialog(stringLiteral: list.map(\.spoken).joined(separator: "\n")))
    }
}

struct GetLowestBatteryIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Lowest Battery"
    static let description = IntentDescription("Returns the device with the lowest battery level, not counting this Mac.")

    func perform() async throws -> some IntentResult & ReturnsValue<BatteryDeviceEntity> & ProvidesDialog {
        guard let d = await MainActor.run(body: { lowestBatteryDevice() }) else { throw NoBatteryDevicesError() }
        let e = BatteryDeviceEntity(d)
        return .result(value: e, dialog: IntentDialog(stringLiteral: e.spoken))
    }
}

struct MorpheusBatteryShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: GetAllBatteryLevelsIntent(),
                    phrases: ["Battery levels in \(.applicationName)", "Show my batteries in \(.applicationName)"],
                    shortTitle: "Battery Levels", systemImageName: "battery.75percent")
        AppShortcut(intent: GetLowestBatteryIntent(),
                    phrases: ["Lowest battery in \(.applicationName)", "Which device needs charging in \(.applicationName)"],
                    shortTitle: "Lowest Battery", systemImageName: "battery.25percent")
    }
}

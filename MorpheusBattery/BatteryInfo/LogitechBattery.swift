//
//  LogitechBattery.swift
//  MorpheusBattery
//
//  Liest den Akkustand von Logitech-Geräten über das HID++-2.0-Protokoll,
//  z. B. MX Keys S und MX Master 4 am Logi-Bolt- oder Unifying-Empfänger.
//  Es werden nur Werte abgefragt, an den Geräten wird nichts verändert.
//

import SwiftUI
import Foundation
import IOKit.hid
import IOBluetooth

class LogitechBattery {
    static let shared = LogitechBattery()

    @AppStorage("readLogitech") var readLogitech = true
    @AppStorage("deviceName") var deviceName = "Mac"

    private var scanTimer: Timer?
    private let scanLock = NSLock()

    func startScan() {
        let interval = TimeInterval(59 * max(1, updateInterval))
        scanTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in self?.scanDevices() }
        print("ℹ️ Start scanning Logitech devices...")
        scanDevices()
    }

    func scanDevices() {
        guard readLogitech else { return }
        Thread.detachNewThread { [self] in
            // Nie zwei Abfragen gleichzeitig an dieselben Empfänger schicken
            guard scanLock.try() else { return }
            defer { scanLock.unlock() }
            let paired = (IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice]) ?? []
            for device in LogitechHIDPP.readAll() {
                // Per Bluetooth meldet macOS dasselbe Gerät oft schon selbst, unter seinem Bluetooth-Namen
                // („MX Master 3“ statt „Wireless Mouse MX Master 3“). Den gleichen Namen und die Adresse
                // verwenden, sonst erscheint das Gerät doppelt.
                var id = device.id
                var name = device.name
                if let address = device.bluetoothAddress {
                    let match = paired.first { LogitechHIDPP.normalizedAddress($0.addressString ?? "") == address }
                    if let btName = match?.name, !btName.isEmpty { name = btName }
                    else if let product = device.bluetoothProduct, !product.isEmpty { name = product }
                    if let btAddress = match?.addressString { id = btAddress }
                } else if let product = device.bluetoothProduct, !product.isEmpty {
                    name = product
                }
                MorpheusBatteryModel.updateDevice(Device(
                    deviceID: id,
                    deviceType: device.type,
                    deviceName: name,
                    batteryLevel: device.level,
                    isCharging: device.charging ? 1 : 0,
                    isCharged: device.charged,
                    acPowered: device.externalPower,
                    parentName: deviceName,
                    lastUpdate: Date().timeIntervalSince1970,
                    realUpdate: Date().timeIntervalSince1970))
            }
            requestInputMonitoringOnce()
        }
    }
}

extension LogitechBattery {
    /// Bittet einmalig um „Eingabeüberwachung“, sobald eine Logitech-Tastatur per Bluetooth gefunden wurde.
    /// Danach steht die App in den Systemeinstellungen; der Hinweis in den Einstellungen führt dorthin.
    func requestInputMonitoringOnce() {
        guard LogitechHIDPP.needsInputMonitoring, !LogitechHIDPP.inputMonitoringGranted,
              !ud.bool(forKey: "logitechAskedInputMonitoring") else { return }
        ud.set(true, forKey: "logitechAskedInputMonitoring")
        DispatchQueue.main.async { _ = IOHIDRequestAccess(kIOHIDRequestTypeListenEvent) }
    }

    static func openInputMonitoringSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }
}

struct LogitechDevice {
    let id: String
    let name: String
    let type: String
    let level: Int
    let charging: Bool
    let charged: Bool
    let externalPower: Bool
    /// Nur bei direkt per Bluetooth verbundenen Geräten: Adresse (nur Hex-Ziffern, klein) und Name laut macOS
    var bluetoothAddress: String? = nil
    var bluetoothProduct: String? = nil
}

/// Minimale HID++-2.0-Abfrage. Muss auf einem eigenen Thread laufen, weil sie dessen Run Loop nutzt.
final class LogitechHIDPP {
    private static let vendorID = 0x046D
    private static let softwareID: UInt8 = 0x0A
    private static let longReportID: UInt8 = 0x11
    private static let longReportSize = 20

    private let device: IOHIDDevice
    /// IOKit schreibt eingehende Berichte auch nach dem Registrieren in diesen Puffer. Ein `&array` wäre nur
    /// während des Aufrufs gültig; deshalb ein eigener Speicherbereich, der so lange lebt wie die Sitzung.
    private static let inputBufferSize = 64
    private let inputBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: LogitechHIDPP.inputBufferSize)
    private var response: [UInt8]?

    private init(device: IOHIDDevice) {
        self.device = device
        inputBuffer.initialize(repeating: 0, count: Self.inputBufferSize)
    }

    deinit {
        inputBuffer.deallocate()
    }

    /// Fragt alle Logitech-Empfänger und direkt per Bluetooth verbundenen Logitech-Geräte ab.
    static func readAll() -> [LogitechDevice] {
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        // HID++ läuft über herstellereigene Collections: 0xFF00 (Empfänger) und 0xFF43 (Bluetooth).
        // Am USB-Empfänger ist das eine eigene Schnittstelle. Per Bluetooth (LE) meldet macOS das
        // Gerät aber als ein einziges HID-Gerät, dessen Hauptnutzung Tastatur oder Maus ist; die
        // HID++-Collection steht dann nur in DeviceUsagePairs. Deshalb über die Device-Usage suchen.
        let matching = [0xFF00, 0xFF43].map { [kIOHIDVendorIDKey: vendorID, kIOHIDDeviceUsagePageKey: $0] }
        IOHIDManagerSetDeviceMatchingMultiple(manager, matching as CFArray)
        guard let runLoop = CFRunLoopGetCurrent(),
              let hidDevices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice> else { return [] }

        var result = [LogitechDevice]()
        for hidDevice in hidDevices where (property(hidDevice, kIOHIDMaxOutputReportSizeKey) as? Int ?? 0) >= longReportSize {
            let transport = (property(hidDevice, kIOHIDTransportKey) as? String) ?? ""
            // Bluetooth-Tastaturen lassen sich nur mit der Freigabe „Eingabeüberwachung“ öffnen
            if transport != "USB" && IOHIDDeviceConformsTo(hidDevice, UInt32(kHIDPage_GenericDesktop), UInt32(kHIDUsage_GD_Keyboard)) {
                needsInputMonitoring = true
                guard inputMonitoringGranted else { continue }
            }
            // Jedes Gerät einzeln öffnen: Scheitert eins, sollen die anderen trotzdem gelesen werden
            guard IOHIDDeviceOpen(hidDevice, IOOptionBits(kIOHIDOptionsTypeNone)) == kIOReturnSuccess else {
                print("⚠️ Logitech: \(property(hidDevice, kIOHIDProductKey) as? String ?? "?") lässt sich nicht öffnen")
                continue
            }
            IOHIDDeviceScheduleWithRunLoop(hidDevice, runLoop, CFRunLoopMode.defaultMode.rawValue)
            defer {
                IOHIDDeviceUnscheduleFromRunLoop(hidDevice, runLoop, CFRunLoopMode.defaultMode.rawValue)
                IOHIDDeviceClose(hidDevice, IOOptionBits(kIOHIDOptionsTypeNone))
            }
            let session = LogitechHIDPP(device: hidDevice)
            session.listen()
            // Rückruf abmelden, solange die Sitzung (und ihr Puffer) sicher noch lebt
            defer { session.stopListening() }
            let productID = property(hidDevice, kIOHIDProductIDKey) as? Int ?? 0
            let serial = (property(hidDevice, kIOHIDSerialNumberKey) as? String) ?? String(format: "%04X", productID)
            // Am Empfänger haben die Geräte die Nummern 1 bis 6, direkt verbunden antwortet das Gerät auf 0xFF
            let indices: [UInt8] = transport == "USB" ? Array(1...6) : [0xFF]
            for index in indices {
                if var device = session.readDevice(index: index, idPrefix: "logitech-\(serial)-\(index)") {
                    if transport != "USB" {
                        let address = (property(hidDevice, "DeviceAddress") as? String) ?? serial
                        let normalized = normalizedAddress(address)
                        device.bluetoothAddress = normalized.count == 12 ? normalized : nil
                        device.bluetoothProduct = property(hidDevice, kIOHIDProductKey) as? String
                    }
                    result.append(device)
                }
            }
        }
        return result
    }

    /// Bluetooth-Adresse ohne Trennzeichen, klein geschrieben („E4-A4:…“ → „e4a4…“)
    static func normalizedAddress(_ address: String) -> String {
        address.lowercased().filter { $0.isHexDigit }
    }

    /// Wurde beim letzten Suchen eine Logitech-Tastatur per Bluetooth gefunden?
    static var needsInputMonitoring = false

    static var inputMonitoringGranted: Bool {
        IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted
    }

    private static func property(_ device: IOHIDDevice, _ key: String) -> Any? {
        IOHIDDeviceGetProperty(device, key as CFString)
    }

    private func stopListening() {
        IOHIDDeviceRegisterInputReportCallback(device, inputBuffer, Self.inputBufferSize, nil, nil)
    }

    private func listen() {
        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDDeviceRegisterInputReportCallback(device, inputBuffer, Self.inputBufferSize, { context, _, _, _, reportID, report, length in
            guard let context, length >= 4 else { return }
            let session = Unmanaged<LogitechHIDPP>.fromOpaque(context).takeUnretainedValue()
            let bytes = Array(UnsafeBufferPointer(start: report, count: length))
            let isError = bytes[2] == 0x8F || bytes[2] == 0xFF
            // Nur Antworten auf eigene Anfragen (Software-ID) oder Fehlermeldungen übernehmen
            if (reportID == 0x10 || reportID == 0x11) && (isError || (bytes[3] & 0x0F) == LogitechHIDPP.softwareID) {
                session.response = bytes
            }
        }, context)
    }

    private func request(_ index: UInt8, _ feature: UInt8, _ function: UInt8, _ params: [UInt8] = []) -> [UInt8]? {
        var report = [UInt8](repeating: 0, count: Self.longReportSize)
        report[0] = Self.longReportID
        report[1] = index
        report[2] = feature
        report[3] = (function << 4) | Self.softwareID
        for (offset, value) in params.prefix(16).enumerated() { report[4 + offset] = value }
        response = nil
        guard IOHIDDeviceSetReport(device, kIOHIDReportTypeOutput, CFIndex(Self.longReportID), report, report.count) == kIOReturnSuccess else { return nil }
        let deadline = Date().addingTimeInterval(1.5)
        while Date() < deadline {
            CFRunLoopRunInMode(.defaultMode, 0.05, true)
            if let answer = response, answer[1] == index {
                // Fehler kommen bei HID++ 1.0 als kurzer Bericht (0x8F), bei HID++ 2.0 als 0xFF
                if answer[2] == 0x8F || answer[2] == 0xFF { return nil }
                if answer.count >= Self.longReportSize && answer[2] == feature && answer[3] >> 4 == function { return answer }
            }
        }
        return nil
    }

    /// Index eines HID++-2.0-Features über das Root-Feature (0x0000)
    private func featureIndex(_ index: UInt8, _ featureID: UInt16) -> UInt8? {
        guard let answer = request(index, 0x00, 0, [UInt8(featureID >> 8), UInt8(featureID & 0xFF)]), answer[4] != 0 else { return nil }
        return answer[4]
    }

    private func readDevice(index: UInt8, idPrefix: String) -> LogitechDevice? {
        // Ping über das Root-Feature: nur verbundene Geräte mit HID++ 2.0 antworten
        guard request(index, 0x00, 1, [0, 0, 0xAA]) != nil else { return nil }

        var name = ""
        var type = "hid"
        if let nameFeature = featureIndex(index, 0x0005) {
            if let count = request(index, nameFeature, 0) {
                let length = Int(count[4])
                var bytes = [UInt8]()
                while bytes.count < length, let chunk = request(index, nameFeature, 1, [UInt8(bytes.count)]) {
                    let part = chunk[4..<Self.longReportSize].prefix(length - bytes.count)
                    if part.isEmpty { break }
                    bytes += part
                }
                name = String(decoding: bytes, as: UTF8.self).trimmingCharacters(in: .controlCharacters)
            }
            if let kind = request(index, nameFeature, 2) {
                switch kind[4] {
                case 0, 2: type = "Keyboard"
                case 3, 5: type = "Mouse"
                case 4: type = "Trackpad"
                default: type = "hid"
                }
            }
        }
        if name.isEmpty { name = "Logitech \(index)" }

        // Bevorzugt Unified Battery (0x1004), ältere Geräte haben Battery Status (0x1000)
        if let battery = featureIndex(index, 0x1004), let status = request(index, battery, 1) {
            let charging = status[6] == 1 || status[6] == 2
            return LogitechDevice(id: idPrefix, name: name, type: type, level: min(100, Int(status[4])),
                                  charging: charging, charged: status[6] == 3, externalPower: status[7] != 0)
        }
        if let battery = featureIndex(index, 0x1000), let status = request(index, battery, 0) {
            let charging = status[6] == 1 || status[6] == 2
            return LogitechDevice(id: idPrefix, name: name, type: type, level: min(100, Int(status[4])),
                                  charging: charging, charged: status[6] == 3, externalPower: charging || status[6] == 3)
        }
        return nil
    }
}

//
//  MorpheusBatteryModel.swift
//  MorpheusBattery
//
//  Created by apple on 2024/2/6.
//
import SwiftUI
import Foundation
import os
import IOKit

class IDeviceBattery {
    static var shared: IDeviceBattery = IDeviceBattery()
    
    @AppStorage("readPencil") var readPencil = false
    @AppStorage("readIDevice") var readIDevice = true
    @AppStorage("updateInterval") var updateInterval = 1
    
    func startScan() {
        print("ℹ️ Start scanning iDevice devices...")
        scanDevices()
    }
    
    /// Läuft gerade eine Suche? Der Auslöser kommt alle 5 s; hängt ein Abruf (iPhone schläft, WLAN weg),
    /// sollen sich nicht Threads und Prozesse stapeln.
    private let scanLock = NSLock()

    /// Namen der iPhones/iPads, die diesem Mac vertrauen (über libimobiledevice gefunden)
    private let namesLock = NSLock()
    private var _trustedNames: Set<String> = []
    var trustedNames: Set<String> {
        namesLock.lock(); defer { namesLock.unlock() }
        return _trustedNames
    }

    @objc func scanDevices() {
        guard readIDevice else { return }
        Thread.detachNewThread {
            guard self.scanLock.try() else { return }
            defer { self.scanLock.unlock() }
            self.getIDeviceBattery()
        }
    }

    private func tool(_ name: String, _ arguments: [String], timeout: Int) -> String? {
        process(path: "\(Bundle.main.resourcePath!)/libimobiledevice/bin/\(name)", arguments: arguments.filter { !$0.isEmpty }, timeout: timeout)
    }

    /// Wert hinter „Schlüssel: “ in der Ausgabe von ideviceinfo/comptest. Nur Zeilen, die genau mit dem
    /// Schlüssel beginnen; der Wert darf selbst „: “ enthalten (Gerätename „iPhone: Arbeit“).
    static func value(_ key: String, in lines: [String]) -> String? {
        let prefix = key + ": "
        guard let line = lines.first(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix(prefix) }) else { return nil }
        return String(line.trimmingCharacters(in: .whitespaces).dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
    }

    /// comptest-Ausgabe in Abschnitte je Watch zerlegen („Checking watch <ID>“ und die Zeilen danach),
    /// damit sich die Werte mehrerer Watches nicht vermischen
    static func watchSections(_ lines: [String]) -> [(id: String, lines: [String])] {
        var sections = [(id: String, lines: [String])]()
        for line in lines {
            if line.hasPrefix("Checking watch "), let id = line.components(separatedBy: " ").last, !id.isEmpty {
                sections.append((id, []))
            } else if !sections.isEmpty {
                sections[sections.count - 1].lines.append(line)
            }
        }
        return sections
    }
    
    /// Stift eines iPads: Der Mithörer läuft dauerhaft (je iPad einer) und hält den letzten Stand frisch.
    func getPencil(d: Device, type: String = "") {
        guard d.deviceType == "iPad" else { return }
        if readPencil {
            PencilListener.shared.watch(iPad: d, network: type == "-n")
        } else {
            PencilListener.shared.stopAll()
        }
    }
    
    func getIDeviceBattery() {
        if let result = tool("idevice_id", ["-n"], timeout: 10) {
            for id in result.components(separatedBy: .newlines) where !id.isEmpty {
                if let d = MorpheusBatteryModel.getByID(id) {
                    if (Double(Date().timeIntervalSince1970) - d.lastUpdate) > Double(60 * updateInterval) { writeBatteryInfo(id, "-n") }
                    getPencil(d: d, type: "-n")
                } else {
                    writeBatteryInfo(id, "-n")
                }
            }
        }
        if let result = tool("idevice_id", ["-l"], timeout: 10) {
            for id in result.components(separatedBy: .newlines) where !id.isEmpty {
                if let d = MorpheusBatteryModel.getByID(id) {
                    if (Double(Date().timeIntervalSince1970) - d.lastUpdate) > Double(60 * updateInterval) { writeBatteryInfo(id, "") }
                    getPencil(d: d)
                } else {
                    writeBatteryInfo(id, "")
                }
            }
        }
    }
    
    /// iPhones/iPads, bei denen „WLAN-Verbindungen erlauben“ in dieser Sitzung schon geprüft ist
    private var wifiSyncChecked = Set<String>()

    /// Am iPhone „WLAN-Verbindungen erlauben“ einschalten, damit es später auch über WLAN gefunden wird.
    /// Nur einmal je Sitzung und nur, wenn es aus ist; früher wurde es bei jeder Abfrage neu geschrieben.
    private func enableWifiSync(_ id: String) {
        guard !wifiSyncChecked.contains(id) else { return }
        guard let status = tool("wificonnection", ["-u", id], timeout: 10) else { return }
        if status.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix(": true") {
            wifiSyncChecked.insert(id)
        } else if let result = tool("wificonnection", ["-u", id, "true"], timeout: 10), result.contains("set to 'true'") {
            wifiSyncChecked.insert(id)
        }
    }

    func writeBatteryInfo(_ id: String, _ connectType: String) {
        let lastUpdate = Date().timeIntervalSince1970
        if connectType == "" { enableWifiSync(id) }
        // Fehlende oder unerwartete Felder überspringen das Gerät, statt die App abstürzen zu lassen
        guard let deviceInfo = tool("ideviceinfo", [connectType, "-u", id], timeout: 15) else { return }
        let i = deviceInfo.components(separatedBy: .newlines)
        if let name = Self.value("DeviceName", in: i), BatteryHealthStore.isStale(name),
           let diag = tool("idevicediagnostics", [connectType, "-u", id, "ioregentry", "AppleSmartBattery"], timeout: 15),
           let health = BatteryHealthStore.parseDiagnostics(diag) {
            BatteryHealthStore.set(name, health)
        }
        guard let deviceName = Self.value("DeviceName", in: i),
              let model = Self.value("ProductType", in: i),
              let type = Self.value("DeviceClass", in: i),
              let batteryInfo = tool("ideviceinfo", [connectType, "-u", id, "-q", "com.apple.mobile.battery"], timeout: 15) else { return }
        let b = batteryInfo.components(separatedBy: .newlines)
        guard let level = Self.value("BatteryCurrentCapacity", in: b).flatMap({ Int($0) }), (0...100).contains(level) else { return }
        let charging = Self.value("BatteryIsCharging", in: b) == "true"
        namesLock.lock(); _trustedNames.insert(deviceName.bluetoothNameKey); namesLock.unlock()
        MorpheusBatteryModel.updateDevice(Device(deviceID: id, deviceType: type, deviceName: deviceName, deviceModel: model, batteryLevel: level, isCharging: charging ? 1 : 0, lastUpdate: lastUpdate))
        // Gekoppelte Apple Watches; eine, die gerade nicht antwortet, liefert keine Werte und wird übersprungen
        guard let watchInfo = tool("comptest", [id], timeout: 20) else { return }
        for watch in Self.watchSections(watchInfo.components(separatedBy: .newlines)) {
            let w = watch.lines
            guard let watchName = Self.value("DeviceName", in: w),
                  let watchModel = Self.value("ProductType", in: w),
                  let watchLevel = Self.value("BatteryCurrentCapacity", in: w).flatMap({ Int($0) }), (0...100).contains(watchLevel) else { continue }
            let watchCharging = Self.value("BatteryIsCharging", in: w) == "true"
            MorpheusBatteryModel.updateDevice(Device(deviceID: watch.id, deviceType: "Watch", deviceName: watchName, deviceModel: watchModel, batteryLevel: watchLevel, isCharging: watchCharging ? 1 : 0, parentName: deviceName, lastUpdate: lastUpdate))
        }
    }
}

/// Liest den Ladestand des Apple Pencil aus dem Protokoll des iPads.
///
/// iPadOS schreibt den Stand nur in bestimmten Momenten ins Protokoll: wenn BatteryCenter seine Geräte
/// neu einliest (Stift angesetzt oder abgenommen, Batterien-Widget oder Einstellungen geöffnet, Ladezustand
/// des iPads geändert). Früher lauschte die App bei jedem Abruf nur 11 Sekunden und verpasste das meist.
/// Jetzt läuft je iPad ein `idevicesyslog` dauerhaft; der zuletzt gemeldete Stand wird bei jedem Abruf
/// erneut eingetragen, solange das iPad erreichbar ist und der Stift zuletzt verbunden war.
///
/// Zwei Formate (beide von SpringBoard, Kategorie BatteryCenter):
/// - einzeilig (iPadOS 26/27): `Found device: <BCBatteryDevice: …; productIdentifier = 1106; … name = Apple Pencil Pro; …
///   percentCharge = 80; … connected = YES; charging = NO; … accessoryCategory = Pencil; …>`
/// - mehrzeilig (älter): `Found power source: { "Accessory Category" = Pencil; "Current Capacity" = 80; … }`
final class PencilListener {
    static let shared = PencilListener()

    struct Reading: Equatable {
        var name: String
        var level: Int
        var charging: Bool
        var connected: Bool
        var productID: String
        var apple: Bool
    }

    private let queue = DispatchQueue(label: "de.morpheusbattery.pencil")
    private let log = Logger(subsystem: "de.morpheusbattery.app", category: "Pencil")
    private var tasks: [String: (process: Process, network: Bool, started: Date)] = [:]
    /// Wann der Mithörer zuletzt irgendetwas geliefert hat. Schläft das iPad, kann die WLAN-Verbindung
    /// offen bleiben, ohne je wieder Daten zu bringen; dann neu verbinden.
    private var lastOutput: [String: Date] = [:]
    private static let silenceLimit: TimeInterval = 180
    /// Wann ein iPad zuletzt über WLAN bzw. USB gesehen wurde (Schlüssel: ID + Weg)
    private var seen: [String: Date] = [:]
    private var readings: [String: Reading] = [:]
    private var buffers: [String: String] = [:]
    private var blocks: [String: [String]] = [:]

    /// Mithörer für dieses iPad starten, falls er nicht schon läuft, und den letzten Stand frisch halten.
    func watch(iPad: Device, network: Bool) {
        queue.async {
            let id = iPad.deviceID, now = Date()
            self.seen[id + (network ? "-n" : "-l")] = now
            if let running = self.tasks[id], running.network != network {
                // Läuft auf dem anderen Weg: wechseln, wenn das iPad dort seit 30 s nicht mehr gesehen wurde
                let other = self.seen[id + (running.network ? "-n" : "-l")] ?? .distantPast
                if now.timeIntervalSince(other) > 30 {
                    self.tasks[id] = nil
                    running.process.terminate()
                }
            }
            if let running = self.tasks[id],
               now.timeIntervalSince(self.lastOutput[id] ?? running.started) > Self.silenceLimit {
                self.log.notice("Mithörer für \(iPad.deviceName, privacy: .public) seit 3 min stumm, verbinde neu")
                self.tasks[id] = nil
                running.process.terminate()
            }
            if self.tasks[id] == nil { self.start(iPad: iPad, network: network) }
            if let r = self.readings[iPad.deviceID], r.connected { Self.publish(r, iPad: iPad) }
        }
    }

    func stopAll() {
        queue.async { self.terminateAll() }
    }

    /// Beim Beenden der App: alle Mithörer sofort stoppen (nur die eigenen, nicht fremde idevicesyslog)
    func stopAllNow() {
        queue.sync { self.terminateAll() }
    }

    private func terminateAll() {
        for task in tasks.values where task.process.isRunning { task.process.terminate() }
        tasks.removeAll()
        readings.removeAll()
    }

    /// Mithörer, die eine abgestürzte oder hart beendete frühere Instanz zurückgelassen hat
    static func killOrphans() {
        let path = "\(Bundle.main.resourcePath!)/libimobiledevice/bin/idevicesyslog"
        _ = process(path: "/usr/bin/pkill", arguments: ["-f", "^" + NSRegularExpression.escapedPattern(for: path)], timeout: 5)
    }

    /// Startet idevicesyslog in einer Shell-Hülle: Sie beendet den Mithörer, wenn sie selbst beendet
    /// wird (terminate) oder wenn die App nicht mehr läuft (Absturz, kill). Sonst liefe er weiter,
    /// hielte die Verbindung zum iPad offen und kostete dort Akku.
    private static let watchdog = """
    trap 'kill $c 2>/dev/null; exit 0' TERM INT HUP
    "$0" "$@" & c=$!
    p=$PPID
    while kill -0 $p 2>/dev/null && kill -0 $c 2>/dev/null; do sleep 5 & wait $!; done
    kill $c 2>/dev/null
    """

    private func start(iPad: Device, network: Bool) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        // Ohne „-m Pencil“: Jede SpringBoard-Zeile ist ein Lebenszeichen; Stift-Meldungen filtert consume()
        task.arguments = ["-c", Self.watchdog, "\(Bundle.main.resourcePath!)/libimobiledevice/bin/idevicesyslog"]
            + (network ? ["-n"] : []) + ["-u", iPad.deviceID, "--process", "SpringBoard",
               // Ab libimobiledevice 1.4 liest idevicesyslog sonst über „ostrace“; der bisherige Weg liefert
               // genau die Meldungen, auf die consume() abgestimmt ist
               "--syslog-relay"]
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice
        let id = iPad.deviceID
        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let self else { return }
            let text = String(decoding: data, as: UTF8.self)
            self.queue.async {
                self.lastOutput[id] = Date()
                self.consume(text, iPad: iPad)
            }
        }
        task.terminationHandler = { [weak self] ended in
            pipe.fileHandleForReading.readabilityHandler = nil
            // Beim nächsten Abruf neu starten (iPad wieder erreichbar)
            self?.queue.async { if self?.tasks[id]?.process === ended { self?.tasks[id] = nil } }
        }
        do {
            try task.run()
            tasks[id] = (task, network, Date())
            lastOutput[id] = nil
            log.notice("Mithörer für \(iPad.deviceName, privacy: .public) gestartet (\(network ? "WLAN" : "USB", privacy: .public))")
        } catch {
            log.error("Mithörer nicht gestartet: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func consume(_ text: String, iPad: Device) {
        let id = iPad.deviceID
        var buffer = (buffers[id] ?? "") + text
        var lines: [String] = []
        while let nl = buffer.firstIndex(of: "\n") {
            lines.append(String(buffer[..<nl]))
            buffer = String(buffer[buffer.index(after: nl)...])
        }
        buffers[id] = buffer
        for line in lines {
            if var block = blocks[id] {
                block.append(line)
                if line.trimmingCharacters(in: .whitespaces) == "}" {
                    blocks[id] = nil
                    if let r = Self.parseBlock(block) { update(r, iPad: iPad) }
                } else if block.count > 60 {
                    blocks[id] = nil
                } else {
                    blocks[id] = block
                }
            } else if line.contains("Found power source: {") {
                blocks[id] = []
            } else if let r = Self.parseLine(line) {
                update(r, iPad: iPad)
            }
        }
    }

    private func update(_ r: Reading, iPad: Device) {
        if readings[iPad.deviceID] != r {
            log.notice("\(r.name, privacy: .public) an \(iPad.deviceName, privacy: .public): \(r.level) %\(r.charging ? ", lädt" : "", privacy: .public)\(r.connected ? "" : ", getrennt", privacy: .public)")
        }
        readings[iPad.deviceID] = r
        if r.connected { Self.publish(r, iPad: iPad) }
    }

    private static func publish(_ r: Reading, iPad: Device) {
        let name = r.name.isEmpty ? (r.apple ? "Apple Pencil".local : "Pencil".local) : r.name
        MorpheusBatteryModel.updateDevice(Device(deviceID: "Pencil_" + iPad.deviceID, deviceType: r.apple ? "ApplePencil" : "Pencil",
                                                 deviceName: name, deviceModel: r.productID, batteryLevel: r.level,
                                                 isCharging: r.charging ? 1 : 0, parentName: iPad.deviceName,
                                                 lastUpdate: Date().timeIntervalSince1970))
    }

    // MARK: Auswerten

    /// Einzeilige Meldung `<BCBatteryDevice: …>`; nur Stifte.
    static func parseLine(_ line: String) -> Reading? {
        guard line.contains("BCBatteryDevice"), line.contains("accessoryCategory = Pencil") else { return nil }
        func field(_ key: String) -> String? {
            guard let range = line.range(of: " \(key) = ") ?? line.range(of: ";\(key) = ") ?? line.range(of: "<\(key) = ") else { return nil }
            let rest = line[range.upperBound...]
            let end = rest.firstIndex(of: ";") ?? rest.endIndex
            return String(rest[..<end]).trimmingCharacters(in: .whitespaces)
        }
        guard let level = field("percentCharge").flatMap(Int.init) else { return nil }
        return Reading(name: field("name") ?? "", level: level, charging: field("charging") == "YES",
                       connected: field("connected") != "NO", productID: field("productIdentifier") ?? "",
                       apple: (field("vendor") ?? "Apple") == "Apple")
    }

    /// Mehrzeilige Meldung `Found power source: { … }`; nur Stifte.
    static func parseBlock(_ lines: [String]) -> Reading? {
        var values: [String: String] = [:]
        for line in lines {
            let parts = line.split(separator: "=", maxSplits: 1)
            guard parts.count == 2 else { continue }
            let clean: (Substring) -> String = { $0.trimmingCharacters(in: CharacterSet(charactersIn: " \t\";")) }
            values[clean(parts[0])] = clean(parts[1])
        }
        guard values["Accessory Category"] == "Pencil", let level = values["Current Capacity"].flatMap(Int.init) else { return nil }
        return Reading(name: values["Name"] ?? "", level: level, charging: values["Is Charging"] == "1",
                       connected: values["Is Present"] != "0", productID: values["Product ID"] ?? "",
                       apple: (values["Vendor ID"] ?? "76") == "76")
    }
}

// MARK: - Akkuzustand (Kapazität und Ladezyklen)

struct BatteryHealth: Codable {
    var capacity: Int   // aktuelle volle Ladung in Prozent der Nennkapazität
    var cycles: Int
    var updated: Double
}

/// Akkuzustand je Gerätename. iPhone und iPad liefern ihn über die Diagnose-Schnittstelle (höchstens alle
/// 6 Stunden abgefragt, gespeichert), den Mac liest MorpheusBattery direkt aus der IORegistry.
enum BatteryHealthStore {
    private static let lock = NSLock()
    private static var values: [String: BatteryHealth] = {
        guard let data = ud.data(forKey: "batteryHealth"),
              let v = try? JSONDecoder().decode([String: BatteryHealth].self, from: data) else { return [:] }
        return v
    }()

    static func get(_ name: String) -> BatteryHealth? {
        lock.lock(); defer { lock.unlock() }
        return values[name]
    }

    static func set(_ name: String, _ health: BatteryHealth) {
        lock.lock()
        values[name] = health
        let data = try? JSONEncoder().encode(values)
        lock.unlock()
        if let data { ud.set(data, forKey: "batteryHealth") }
    }

    static func isStale(_ name: String) -> Bool {
        guard let h = get(name) else { return true }
        return Date().timeIntervalSince1970 - h.updated > 6 * 3600
    }

    static func health(for d: Device) -> BatteryHealth? {
        d.deviceID == "@MacInternalBattery" ? macHealth() : get(d.deviceName)
    }

    /// Aus den Akkudaten (IORegistry von Mac oder iPhone): volle Ladung / Nennkapazität, Ladezyklen
    static func parse(_ dict: [String: Any]) -> BatteryHealth? {
        func int(_ key: String) -> Int? { (dict[key] as? NSNumber)?.intValue }
        guard let design = int("DesignCapacity"), design > 0,
              let full = int("NominalChargeCapacity") ?? int("AppleRawMaxCapacity") ?? int("MaxCapacity").flatMap({ $0 > 100 ? $0 : nil }),
              let cycles = int("CycleCount") else { return nil }
        let capacity = Int((Double(full) / Double(design) * 100).rounded())
        guard (1...150).contains(capacity) else { return nil }
        return BatteryHealth(capacity: min(100, capacity), cycles: cycles, updated: Date().timeIntervalSince1970)
    }

    static func macHealth() -> BatteryHealth? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        var props: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dict = props?.takeRetainedValue() as? [String: Any] else { return nil }
        return parse(dict)
    }

    /// Ausgabe von „idevicediagnostics ioregentry AppleSmartBattery“ (Property-List) auswerten
    static func parseDiagnostics(_ output: String) -> BatteryHealth? {
        guard let start = output.range(of: "<?xml") ?? output.range(of: "<plist"),
              let data = String(output[start.lowerBound...]).data(using: .utf8),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) else { return nil }
        // iOS legt die Ladezyklen oben ab, die Kapazitäten im Unterabschnitt „BatteryData“: Werte aller Ebenen
        // zusammenführen, die äußere Ebene hat Vorrang
        var merged = [String: Any]()
        var queue: [Any] = [plist]
        while !queue.isEmpty {
            let any = queue.removeFirst()
            if let d = any as? [String: Any] {
                for (k, v) in d {
                    if v is [String: Any] || v is [Any] { queue.append(v) } else if merged[k] == nil { merged[k] = v }
                }
            } else if let a = any as? [Any] {
                queue.append(contentsOf: a)
            }
        }
        return parse(merged)
    }
}

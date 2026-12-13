//
//  BTDBattery.swift
//  MorpheusBattery
//
//  Created by apple on 2024/6/23.
//

import SwiftUI
import Foundation
import IOBluetooth

class BTDBattery {
    var scanTimer: Timer?
    static var allDevices = [String]()
    @AppStorage("readBTHID") var readBTHID = true
    
    func startScan() {
        let interval = TimeInterval(59 * updateInterval)
        scanTimer = Timer.scheduledTimer(timeInterval: interval, target: self, selector: #selector(timerScan), userInfo: nil, repeats: true)
        print("ℹ️ Start scanning Bluetooth HID devices...")
        scanDevices(longScan: true)
    }
    
    /// Vom Timer: nur die Protokollmeldungen seit dem letzten Lauf (mit Überlappung). Nicht direkt
    /// scanDevices(longScan:) als Selector nehmen: Der Timer übergibt sich selbst als Argument, das kam als
    /// longScan = true an, und jede Minute wurden zwei Stunden Systemprotokoll gelesen.
    @objc func timerScan() { scanDevices(longScan: false) }

    func scanDevices(longScan: Bool = false) {
        let window = "\(max(2, updateInterval * 2))m"
        Thread.detachNewThread {
            if self.readBTHID {
                if longScan {
                    BTDBattery.getOtherDevice(last: "2h", timeout: 25)
                } else {
                    BTDBattery.getOtherDevice(last: window, timeout: 15)
                }
                let connects = BTDBattery.getConnected()
                BTDBattery.allDevicesLock.lock()
                let names = BTDBattery.allDevices.filter({ connects.contains($0) })
                BTDBattery.allDevicesLock.unlock()
                for name in names {
                    if var device = MorpheusBatteryModel.getByName(name) {
                        device.lastUpdate = Date().timeIntervalSince1970
                        MorpheusBatteryModel.updateDevice(device)
                    }
                }
            }
        }
    }
    
    static func getConnected(mac: Bool = false) -> [String]{
        guard var bluetoothDevices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else { return [] }
        bluetoothDevices = bluetoothDevices.filter({ $0.isConnected() })
        if mac {
            let devices = bluetoothDevices.map({ ($0.addressString ?? "").uppercased().replacingOccurrences(of: "-", with: ":") })
            return devices.filter({ $0 != "" })
        }
        return bluetoothDevices.map({ $0.name ?? "" }).filter({ $0 != "" })
    }
    
    private static let allDevicesLock = NSLock()

    static func getOtherDevice(last: String = "10m", timeout: Int = 0) {
        let parent = ud.string(forKey: "deviceName") ?? "Mac"
        guard let result = process(path: "/bin/bash", arguments: ["\(Bundle.main.resourcePath!)/logReader.sh", "mac", last], timeout: timeout) else { return }
        let connected = getConnected(mac: true)
        // Je Gerät (Name, Adresse, Typ) nur die letzte Meldung; Zeilen mit fehlenden Feldern überspringen
        var latest = [String: [String: Any]]()
        var order = [String]()
        for line in result.components(separatedBy: "\n") {
            guard let json = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
                  let mac = json["mac"] as? String, let name = json["name"] as? String, let type = json["type"] as? String,
                  json["level"] is Int else { continue }
            let key = name + "|" + mac + "|" + type
            if latest[key] == nil { order.append(key) }
            latest[key] = json
        }
        for key in order {
            guard let d = latest[key], let mac = d["mac"] as? String, var name = d["name"] as? String,
                  let type = d["type"] as? String, let level = d["level"] as? Int else { continue }
            let time = d["time"] as? String ?? ""
            let status = (d["status"] as? String) == "+" ? 1 : 0
            if name == "" { name = "\(type) (\(mac))" }
            if connected.contains(mac) {
                allDevicesLock.lock()
                if !allDevices.contains(name) { allDevices.append(name) }
                allDevicesLock.unlock()
                MorpheusBatteryModel.updateDevice(Device(deviceID: mac, deviceType: type, deviceName: name, batteryLevel: min(100, max(0, level)), isCharging: status, parentName: parent, lastUpdate: Date().timeIntervalSince1970, realUpdate: isoFormatter.date(from: time)?.timeIntervalSince1970 ?? 0.0))
            }
        }
    }
}

//
//  AirpodsBattery.swift
//  MorpheusBattery
//
//  Created by apple on 2024/2/9.
//
//  =================================================
//  AirPods Pro/Beats BLE 常规广播数据包定义分析:
//  advertisementData长度 = 29bit
//  00~01: 制造商ID, 固定4c00
//  02~04: 未知
//  05~06: 设备型号ID:
//           0220 = Airpods
//           0e20 = Airpods Pro
//           0a20 = Airpods Max
//           0f20 = Airpods 2
//           1320 = Airpods 3
//           1420 = Airpods Pro 2
//           0320 = PowerBeats
//           0b20 = PowerBeats Pro
//           0c20 = Beats Solo Pro
//           1120 = Beats Studio Buds
//           1020 = Beats Flex
//           0520 = BeatsX
//           0620 = Beats Solo3
//           0920 = Beats Studio3
//           1720 = Beats Studio Pro
//           1220 = Beats Fit Pro
//           1620 = Beats Studio Buds+
//  07.1:  未知
//  07.2:  耳机取出状态:
//           5 = 两只耳机都在盒内
//           1 = 任意一只耳机被取出
//  08.1:  粗略电量(左耳):
//           0~10: x10 = 电量, f: 失联
//  08.2:  粗略电量(右耳):
//           0~10: x10 = 电量, f: 失联
//  09.1:  未知
//  09.2:  充电状态
//  10.1:  翻转指示
//  10.2:  未知
//  14:    左耳电量/充电指示
//           ff = 失联
//           <64(hex) = 未充电, 当前电量
//           >64(hex) = 在充电, 减80(hex)为当前电量
//  15:    右耳电量/充电指示
//           ff = 失联
//           <64(hex) = 未充电, 当前电量
//           >64(hex) = 电量(在充电, 减80(hex)为当前电量)
//  16:    充电盒电量/充电指示
//           ff = 失联
//           <64(hex) = 未在充电
//           >64(hex) = 在充电, 减80(hex)为当前电量
//  17~19: 未知
//  20~23: 未知
//  24~28: 未知
//  =================================================
//  AirPods Pro 2 BLE 合盖广播数据包定义分析:
//  advertisementData长度 = 25bit
//  00~01: 制造商ID, 固定4c00
//  02~03: 未知
//  04:    耳机取出状态:
//           24 = 双耳都在盒外
//           26 = 仅右耳被取出
//           2c = 仅左耳被取出
//           2e = 双耳都在盒内
//  05:    未知
//  06~10: 未知
//  11:    未知
//  12:    充电盒电量/充电指示
//           失联 = ff
//           <64(hex) = 电量(未在充电)
//           >64(hex) = 电量(在充电, 减80(hex)为当前电量)
//  13:    左耳电量/充电指示
//           被取出 = ff
//           >64(hex) = 电量(在充电, 减80(hex)为当前电量)
//  14:    右耳电量/充电指示
//           被取出 = ff
//           >64(hex) = 电量(在充电, 减80(hex)为当前电量)
//  15~20: 未知
//  21~22: 未知
//  23~24: 未知
//  =================================================
import SwiftUI
import Foundation
import CoreBluetooth

class BLEBattery: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    @AppStorage("ideviceOverBLE") var ideviceOverBLE = false
    @AppStorage("readBTDevice") var readBTDevice = true
    @AppStorage("readBLEDevice") var readBLEDevice = false
    @AppStorage("updateInterval") var updateInterval = 1
    @AppStorage("twsMerge") var twsMerge = 5
    
    var centralManager: CBCentralManager!
    /// Gerade verbundene Geräte; nach dem Auslesen (spätestens nach 15 s) wird die Verbindung wieder getrennt
    var peripherals: [CBPeripheral] = []
    var otherAppleDevices: [String] = []
    var bleDevicesLevel: [String:UInt8] = [:]
    var bleDevicesVendor: [String:String] = [:]
    /// Modell (2A24) bis der Hersteller (2A29) da ist – beide kommen in beliebiger Reihenfolge an
    var bleDevicesModel: [String:String] = [:]
    /// Geräte ohne Akkustand (kein Merkmal 2A19). Sie werden bis zum Beenden der App nicht mehr verbunden,
    /// sonst verbindet sich MorpheusBattery bei jedem Suchlauf neu mit ihnen.
    var noBatteryPeripherals: Set<UUID> = []
    /// Je Gerät: wie viele Dienste (180F/180A) noch auf ihre Merkmale warten, ob 2A19 dabei war, ob ein Fehler kam
    var pendingServices: [UUID: (remaining: Int, hasBattery: Bool, failed: Bool)] = [:]
    private let batteryServiceUUIDs = [CBUUID(string: "180F"), CBUUID(string: "180A")]
    var scanTimer: Timer?
    
    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }
    
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn {
            // 开始扫描
            scan(longScan: true)
        } else {
            // 蓝牙不可用，停止扫描
        }
    }

    func startScan() {
        // 每隔一段时间启动一次扫描
        let interval = TimeInterval(29 * updateInterval)
        scanTimer = Timer.scheduledTimer(timeInterval: interval, target: self, selector: #selector(timerScan), userInfo: nil, repeats: true)
        print("ℹ️ Start scanning BLE devices...")
        // 立即启动一次扫描
        scan(longScan: true)
    }

    /// Vom Timer: kurzer Suchlauf. Nicht direkt scan(longScan:) als Selector nehmen, denn der Timer übergibt
    /// sich selbst als Argument, und das kam als longScan = true an (15 statt 5 Sekunden Funk alle 29 Sekunden).
    @objc func timerScan() { scan(longScan: false) }

    func scan(longScan: Bool = false) {
        if centralManager.state == .poweredOn && !centralManager.isScanning {
            centralManager.scanForPeripherals(withServices: nil, options: nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + (longScan ? 15.0 : 5.0)) {
                self.stopScan()
            }
        }
    }

    func stopScan() {
        centralManager.stopScan()
    }
    
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.delegate = self
        // Nur Akku (180F) und Geräteinformation (180A) – die übrigen Dienste braucht MorpheusBattery nicht
        peripheral.discoverServices(batteryServiceUUIDs)
    }
    
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        var get = false
        let now = Double(Date().timeIntervalSince1970)
        if let deviceName = peripheral.name{
            if MorpheusBatteryModel.checkIfBlocked(name: deviceName) { return }
            if let data = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data, data.count > 0 {
                if data[0] != 76 {
                    //获取非Apple的普通BLE设备数据
                    if readBLEDevice && !noBatteryPeripherals.contains(peripheral.identifier) {
                        if let device = MorpheusBatteryModel.getByName(deviceName) {
                            if now - device.lastUpdate > Double(60 * updateInterval) { get = true } } else { get = true }
                    }
                } else {
                    if data.count > 2 {
                        //获取ios个人热点广播数据
                        // Nur eigene Geräte: Jedes iPhone in der Nähe sendet dieses Signal, und eine Verbindung
                        // zu einem fremden iPhone lässt dort immer wieder ein Fenster mit Bestätigungscode erscheinen
                        if [16, 12].contains(data[2]) && !otherAppleDevices.contains(deviceName) && ideviceOverBLE && isOwnDevice(deviceName) {
                            if let device = MorpheusBatteryModel.getByName(deviceName), let _ = device.deviceModel { if now - device.lastUpdate > Double(60 * updateInterval) { get = true } } else { get = true }
                        }
                        //获取Airpods合盖状态消息
                        if data.count == 25 && data[2] == 18 && readBTDevice { getAirpods(peripheral: peripheral, data: data, messageType: "close") }
                        //获取Airpods开盖状态消息
                        if data.count == 29 && data[2] == 7 && readBTDevice { getAirpods(peripheral: peripheral, data: data, messageType: "open") }
                    }
                }
            }
        }
        // Nicht doppelt verbinden, solange eine Abfrage für dieses Gerät läuft
        if get && !peripherals.contains(peripheral) {
            peripherals.append(peripheral)
            centralManager.connect(peripheral, options: nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in self?.finish(peripheral) }
        }
    }

    /// Verbindung trennen: Akkustand und Modell sind dann gelesen. Offen gelassene Verbindungen kosten
    /// das Gerät Akku, und die Liste wuchs bei jedem Abruf.
    private func finish(_ peripheral: CBPeripheral) {
        pendingServices[peripheral.identifier] = nil
        guard let index = peripherals.firstIndex(of: peripheral) else { return }
        peripherals.remove(at: index)
        centralManager.cancelPeripheralConnection(peripheral)
    }

    /// Alle Dienste eines Geräts sind abgefragt. Ohne Akkustand gleich trennen und vormerken,
    /// sonst kurz warten, bis die Antworten auf readValue da sind (kommen asynchron).
    private func doneDiscovering(_ peripheral: CBPeripheral, hasBattery: Bool, failed: Bool) {
        pendingServices[peripheral.identifier] = nil
        if hasBattery {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in self?.finish(peripheral) }
        } else {
            // Bei einem Fehler war die Liste vielleicht unvollständig: dann nicht vormerken
            if !failed { noBatteryPeripherals.insert(peripheral.identifier) }
            finish(peripheral)
        }
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        pendingServices[peripheral.identifier] = nil
        if let index = peripherals.firstIndex(of: peripheral) { peripherals.remove(at: index) }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        let services = (peripheral.services ?? []).filter { batteryServiceUUIDs.contains($0.uuid) }
        if services.isEmpty {
            doneDiscovering(peripheral, hasBattery: false, failed: error != nil)
            return
        }
        pendingServices[peripheral.identifier] = (services.count, false, error != nil)
        for service in services {
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        var hasBattery = false
        if batteryServiceUUIDs.contains(service.uuid) {
            for characteristic in service.characteristics ?? [] {
                if characteristic.uuid == CBUUID(string: "2A19") { hasBattery = true }
                if characteristic.uuid == CBUUID(string: "2A19") || characteristic.uuid == CBUUID(string: "2A24") || characteristic.uuid == CBUUID(string: "2A29") {
                    peripheral.readValue(for: characteristic)
                }
            }
        }
        let id = peripheral.identifier
        guard var state = pendingServices[id] else { return }
        state.remaining -= 1
        state.hasBattery = state.hasBattery || hasBattery
        state.failed = state.failed || error != nil
        pendingServices[id] = state
        if state.remaining <= 0 { doneDiscovering(peripheral, hasBattery: state.hasBattery, failed: state.failed) }
    }
    
    //电量信息
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        
        if characteristic.uuid == CBUUID(string: "2A19"){
            if let data = characteristic.value, !data.isEmpty, let deviceName = peripheral.name {
                let now = Date().timeIntervalSince1970
                let level = Int(data[0])
                if level > 100 { return }
                var charging = 0
                if let lastLevel = bleDevicesLevel[deviceName] {
                    if level > lastLevel { charging = 1 }
                }
                bleDevicesLevel[deviceName] = data[0]
                if var device = MorpheusBatteryModel.getByName(deviceName) {
                    device.deviceID = peripheral.identifier.uuidString
                    device.batteryLevel = level
                    device.lastUpdate = now
                    if charging != -1 { device.isCharging = charging }
                    MorpheusBatteryModel.updateDevice(device)
                } else {
                    let device = Device(deviceID: peripheral.identifier.uuidString, deviceType: getType(deviceName), deviceName: deviceName, batteryLevel: level, isCharging: charging, lastUpdate: now)
                    MorpheusBatteryModel.updateDevice(device)
                }
            }
        }
        
        //设备型号
        if characteristic.uuid == CBUUID(string: "2A24") {
            if let data = characteristic.value, let model = data.ascii(), let deviceName = peripheral.name {
                bleDevicesModel[deviceName] = model
                applyModel(deviceName)
            }
        }
        
        //厂商信息
        if characteristic.uuid == CBUUID(string: "2A29") {
            if let deviceName = peripheral.name {
                //Apple = Apple Inc.
                if let data = characteristic.value, let vendor = data.ascii() {
                    bleDevicesVendor[deviceName] = vendor
                    applyModel(deviceName)
                }
            }
        }
    }

    /// Gehört das Gerät zu diesem Mac? Es ist hier per Bluetooth gekoppelt oder vertraut dem Mac (Netzwerk-Suche).
    private func isOwnDevice(_ name: String) -> Bool {
        let key = name.bluetoothNameKey
        return SPBluetoothDataModel.shared.knownNames.contains(key) || IDeviceBattery.shared.trustedNames.contains(key)
    }

    /// Gerätetyp und Modell setzen, sobald Modell und Hersteller beide bekannt sind
    private func applyModel(_ deviceName: String) {
        guard let model = bleDevicesModel[deviceName], let vendor = bleDevicesVendor[deviceName] else { return }
        if vendor == "Apple Inc." && model.contains("Watch") {
            if !otherAppleDevices.contains(deviceName) { otherAppleDevices.append(deviceName) }
            return
        }
        if var device = MorpheusBatteryModel.getByName(deviceName), device.deviceModel != model {
            if vendor == "Apple Inc." {
                device.deviceType = model.replacingOccurrences(of: ",", with: "").replacingOccurrences(of: "\\d", with: "", options: .regularExpression, range: nil)
                device.deviceModel = model
            } else {
                device.deviceType = getType(deviceName)
            }
            device.lastUpdate = Date().timeIntervalSince1970
            MorpheusBatteryModel.updateDevice(device)
        }
    }
    
    func getLevel(_ name: String, _ side: String) -> UInt8{
        if let json = try? JSONSerialization.jsonObject(with: Data(SPBluetoothDataModel.shared.data.utf8), options: []) as? [String: Any],
        let SPBluetoothDataTypeRaw = json["SPBluetoothDataType"] as? [Any],
        let SPBluetoothDataType = SPBluetoothDataTypeRaw.first as? [String: Any],
        let device_connected = SPBluetoothDataType["device_connected"] as? [Any] {
            for device in device_connected{
                guard let d = device as? [String: Any] else { continue }
                if let n = d.keys.first,n == name,let info = d[n] as? [String: Any] {
                    if let level = info["device_batteryLevel"+side] as? String {
                        return level.percentLevel.map(UInt8.init) ?? 255
                    }
                }
            }
        }
        return 255
    }
    
    func getType(_ name: String) -> String{
        if let json = try? JSONSerialization.jsonObject(with: Data(SPBluetoothDataModel.shared.data.utf8), options: []) as? [String: Any],
        let SPBluetoothDataTypeRaw = json["SPBluetoothDataType"] as? [Any],
        let SPBluetoothDataType = SPBluetoothDataTypeRaw.first as? [String: Any],
        let device_connected = SPBluetoothDataType["device_connected"] as? [Any] {
            for device in device_connected{
                guard let d = device as? [String: Any] else { continue }
                if let n = d.keys.first,n == name,let info = d[n] as? [String: Any] {
                    if let type = info["device_minorType"] as? String {
                        return type
                    }
                }
            }
        }
        return "general_bt"
    }
    
    func getAirpods(peripheral: CBPeripheral, data: Data, messageType: String) {
        guard let name = peripheral.name else { return }
        if MorpheusBatteryModel.checkIfBlocked(name: name) { return }
        
        if let deviceName = peripheral.name{
            let now = Date().timeIntervalSince1970
            let dataHex = data.hexEncodedString()
            let index = dataHex.index(dataHex.startIndex, offsetBy: 14)
            let flip = (strtoul(String(dataHex[index]), nil, 16) & 0x02) == 0
            let deviceID = peripheral.identifier.uuidString
            var model = (messageType == "open" ? getHeadphoneModel(String(format: "%02x%02x", data[6], data[5])) : "Airpods Pro 2")
            if let Case = MorpheusBatteryModel.getByName(deviceName + caseSuffix) { model = Case.deviceModel ?? model }
            
            var caseLevel = data[messageType == "open" ? 16 : 12]
            var caseCharging = 0
            if caseLevel != 255 {
                caseCharging = caseLevel > 100 ? 1 : 0
                caseLevel = (caseLevel ^ 128) & caseLevel
                if caseLevel > 100 { caseLevel = 255 }  // unplausibel: wie „kein Wert“ behandeln
            }else{ caseLevel = getLevel(deviceName, "Case") }
            
            var leftLevel = data[messageType == "open" ? (flip ? 15 : 14) : 13]
            var leftCharging = 0
            if leftLevel != 255 {
                leftCharging = leftLevel > 100 ? 1 : 0
                leftLevel = (leftLevel ^ 128) & leftLevel
                if leftLevel > 100 { leftLevel = 255 }  // unplausibel: wie „kein Wert“ behandeln
            }else{ leftLevel = getLevel(deviceName, "Left") }
            
            var rightLevel = data[messageType == "open" ? (flip ? 14 : 15) : 14]
            var rightCharging = 0
            if rightLevel != 255 {
                rightCharging = rightLevel > 100 ? 1 : 0
                rightLevel = (rightLevel ^ 128) & rightLevel
                if rightLevel > 100 { rightLevel = 255 }  // unplausibel: wie „kein Wert“ behandeln
            }else{ rightLevel = getLevel(deviceName, "Right") }
            
            if !["Airpods Max", "Beats Solo Pro", "Beats Solo 3", "Beats Studio Pro"].contains(model) {
                if caseLevel != 255 { MorpheusBatteryModel.updateDevice(Device(deviceID: deviceID, deviceType: "ap_case", deviceName: deviceName + caseSuffix, deviceModel: model, batteryLevel: Int(caseLevel), isCharging: caseCharging, lastUpdate: now)) }
                
                if leftLevel != 255 && rightLevel != 255 && (abs(Int(leftLevel) - Int(rightLevel)) < twsMerge) && leftCharging == rightCharging {
                    // Einzelgeräte versteckt weiterführen: Der Akku-Verlauf zeichnet links und rechts getrennt auf
                    MorpheusBatteryModel.updateDevice(Device(deviceID: deviceID + "_Left", deviceType: "ap_pod_left", deviceName: deviceName + " 🄻", deviceModel: model, batteryLevel: Int(leftLevel), isCharging: leftCharging, isHidden: true, parentName: deviceName + caseSuffix, lastUpdate: now))
                    MorpheusBatteryModel.updateDevice(Device(deviceID: deviceID + "_Right", deviceType: "ap_pod_right", deviceName: deviceName + " 🅁", deviceModel: model, batteryLevel: Int(rightLevel), isCharging: rightCharging, isHidden: true, parentName: deviceName + caseSuffix, lastUpdate: now))
                    MorpheusBatteryModel.updateDevice(Device(deviceID: deviceID + "_All", deviceType: "ap_pod_all", deviceName: deviceName + " 🄻🅁", deviceModel: model, batteryLevel: Int(min(leftLevel, rightLevel)), isCharging: leftCharging, isHidden: false, parentName: deviceName + caseSuffix, lastUpdate: now))
                } else {
                    MorpheusBatteryModel.hideDevice(deviceName + " 🄻🅁")
                    if leftLevel != 255 { MorpheusBatteryModel.updateDevice(Device(deviceID: deviceID + "_Left", deviceType: "ap_pod_left", deviceName: deviceName + " 🄻", deviceModel: model, batteryLevel: Int(leftLevel), isCharging: leftCharging, isHidden: false, parentName: deviceName + caseSuffix ,lastUpdate: now)) }
                    if rightLevel != 255 { MorpheusBatteryModel.updateDevice(Device(deviceID: deviceID + "_Right", deviceType: "ap_pod_right", deviceName: deviceName + " 🅁", deviceModel: model, batteryLevel: Int(rightLevel), isCharging: rightCharging, isHidden: false, parentName: deviceName + caseSuffix, lastUpdate: now)) }
                }
            } else {
                if model == "Beats Studio Pro" {
                    // 255 heißt: kein Wert
                    guard rightLevel != 255 else { return }
                    MorpheusBatteryModel.updateDevice(Device(deviceID: deviceID, deviceType: "ap_case", deviceName: deviceName, deviceModel: model, batteryLevel: Int(rightLevel), isCharging: rightCharging, lastUpdate: now))
                } else {
                    leftLevel = leftLevel != 255 ? leftLevel : 0
                    rightLevel = rightLevel != 255 ? rightLevel : 0
                    MorpheusBatteryModel.updateDevice(Device(deviceID: deviceID, deviceType: "ap_case", deviceName: deviceName, deviceModel: model, batteryLevel: Int(max(rightLevel, leftLevel)), isCharging: rightCharging + leftCharging > 0 ? 1 : 0, lastUpdate: now))
                }
            }
        }
    }
    
}

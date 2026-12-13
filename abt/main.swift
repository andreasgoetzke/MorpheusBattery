//
//  main.swift
//  abt
//
//  Created by apple on 2025/5/19.
//

import AppKit
import ArgumentParser

let fd = FileManager.default
let ud = UserDefaults.standard
let key = "de.morpheusbattery.app.widget"
let ncFolder = fd.urls(for: .libraryDirectory, in: .userDomainMask).first!.appendingPathComponent("Containers/\(MorpheusBatteryModel.key)/Data/Documents/NearcastData")

extension Device {
    func toItem() -> item {
        var status = "?"
        if isCharged || acPowered || (isCharging != 0) {
            status = "+"
        } else if isPaused {
            status = "="
        } else {
            status = "-"
        }
        let stamp = realUpdate != 0.0 ? realUpdate : lastUpdate
        let min = Int((stamp - Double(Date().timeIntervalSince1970)) / 60)
        return item(
            device: deviceName,
            level: batteryLevel,
            status: status,
            update: min
        )
    }
}

struct item: Codable, Equatable {
    let device: String
    let level: Int
    let status: String
    let update: Int
}


struct MorpheusBatteryCommand: ParsableCommand {
    static var configuration = CommandConfiguration(commandName: "morpheusbattery", version: appVersion)

    /// Version der App, in der das Werkzeug liegt (…/MorpheusBattery.app/Contents/Resources/abt,
    /// meist über den Link /usr/local/bin/morpheusbattery aufgerufen)
    static var appVersion: String {
        // Nicht CommandLine.arguments[0]: Über den Suchpfad aufgerufen steht dort nur „morpheusbattery“
        guard let exe = Bundle.main.executableURL?.resolvingSymlinksInPath() else { return "unknown" }
        let plist = exe.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Info.plist")
        guard let info = NSDictionary(contentsOf: plist),
              let version = info["CFBundleShortVersionString"] as? String else { return "unknown" }
        if let build = info["CFBundleVersion"] as? String { return "\(version) (\(build))" }
        return version
    }
    
    @Flag(name: .shortAndLong, help: "Including Nearcast devices")
    var nearcast: Bool = false
    
    @Flag(name: .shortAndLong, help: "Print in JSON format")
    var json: Bool = false
    
    @Flag(name: .shortAndLong, help: "Print in CSV format")
    var csv: Bool = false
    
    mutating func validate() throws {
        let arguments = [json, csv]
        let activeCount = arguments.filter { $0 }.count
        if activeCount > 1 {
            throw ValidationError("These options cannot be used together!")
        }
    }

    mutating func run() throws {
        if let url = URL(string: "morpheusbattery://writedata") {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = false
            NSWorkspace.shared.open(url, configuration: config)
        }
        usleep(500000)
        var devices = MorpheusBatteryModel.readData()
        if nearcast {
            let allNearcast = getFiles(withExtension: "json", in: ncFolder)
            for jsonUrl in allNearcast {
                devices += MorpheusBatteryModel.ncGetAll(url: jsonUrl, fromWidget: true)
            }
        }
        let items: [item] = devices.map { $0.toItem() }
        if json {
            do {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                
                let jsonData = try encoder.encode(items)
                if let jsonString = String(data: jsonData, encoding: .utf8) {
                    print(jsonString)
                }
            } catch {
                print("Get JSON error：\(error)")
            }
            return
        }
        
        if csv {
            // Ohne Auffüllen, Felder mit Komma oder Anführungszeichen in Anführungszeichen (RFC 4180)
            func field(_ s: String) -> String {
                s.contains(",") || s.contains("\"") ? "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : s
            }
            let lines = ["Device,Level,Status"] + items.map { "\(field($0.device)),\($0.level)%,\($0.status)" }
            print(lines.joined(separator: "\n"))
            return
        }

        var rows = items.map { "\($0.device)\t\(String(format: "%3d", $0.level))%\t\($0.status)" }
        rows.insert("Device\tLevel\tStatus",at:0)
        rows.insert("-------\t------\t-------",at:1)
        let joined = rows.joined(separator: "\n") + "\n"
        let process = Process()
        process.launchPath = "/usr/bin/env"
        process.arguments = ["column", "-t", "-s", "\t"]

        let inputPipe = Pipe()
        let outputPipe = Pipe()
        process.standardInput = inputPipe
        process.standardOutput = outputPipe

        process.launch()
        inputPipe.fileHandleForWriting.write(joined.data(using: .utf8)!)
        inputPipe.fileHandleForWriting.closeFile()

        let result = outputPipe.fileHandleForReading.readDataToEndOfFile()
        if let output = String(data: result, encoding: .utf8) {
            print(output.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
}

MorpheusBatteryCommand.main()

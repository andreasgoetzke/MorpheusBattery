//
//  AboutView.swift
//  MorpheusBattery
//
//  Info-Fenster („Über MorpheusBattery“) nach dem Vorbild von MorpheusBackup:
//  Nachtblau aus dem Icon-Verlauf, ein Ladering aus Segmenten um das App-Symbol.
//

import AppKit
import SwiftUI

/// Name, Version und Copyright aus dem App-Bundle
enum AppInfo {
    static var name: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "MorpheusBattery" }
    static var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–" }
    static var build: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–" }
    static var copyright: String {
        Bundle.main.localizedInfoDictionary?["NSHumanReadableCopyright"] as? String
            ?? Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String ?? ""
    }
    static let sourceURL = URL(string: "https://github.com/andreasgoetzke/MorpheusBattery")!
    static let originalURL = URL(string: "https://github.com/lihaoyun6/AirBattery")!
    static let licenseURL = URL(string: "https://www.gnu.org/licenses/agpl-3.0.html")!
}

final class AboutWindowController {
    static let shared = AboutWindowController()
    private var window: NSWindow?

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: AboutView())
            let window = NSWindow(contentViewController: hosting)
            window.title = String(format: "About %@".local, AppInfo.name)
            // Ohne Titelleiste, feste Größe, mittig – wie bei MorpheusBackup
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.isMovableByWindowBackground = true
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct AboutView: View {
    private let night = Color(red: 0x1E / 255, green: 0x3A / 255, blue: 0x8A / 255)
    private let blue = Color(red: 0x3B / 255, green: 0x74 / 255, blue: 0xF0 / 255)
    /// brand-300: Blau für Linien und Text auf dunklem Grund
    private let light = Color(red: 0x8E / 255, green: 0xA8 / 255, blue: 0xF8 / 255)

    @State private var devices = deviceGroups().flatMap { $0.devices }.filter { $0.hasBattery }

    var body: some View {
        VStack(spacing: 0) {
            header
            VStack(spacing: 18) {
                VStack(spacing: 4) {
                    Text(AppInfo.name)
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                    Text(String(format: "Version %@ (Build %@)".local, AppInfo.version, AppInfo.build))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                Text("The battery level of all your devices at a glance: in the menu bar, in the Dock and in widgets.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    principle("ipad.and.iphone", "All your devices", "iPhone, iPad, Watch, AirPods and more")
                    principle("keyboard", "Logitech too", "MX devices via receiver or Bluetooth")
                    principle("bell.badge", "Battery alerts", "Before a battery runs empty")
                }
                .fixedSize(horizontal: false, vertical: true)

                statusRow
            }
            .padding(.horizontal, 28)
            .padding(.top, 20)
            .padding(.bottom, 18)

            Divider()
            VStack(spacing: 6) {
                if !AppInfo.copyright.isEmpty {
                    Text(AppInfo.copyright)
                        .multilineTextAlignment(.center)
                }
                HStack(spacing: 14) {
                    Link("AirBattery by lihaoyun6", destination: AppInfo.originalURL)
                    Link("Source code", destination: AppInfo.sourceURL)
                    Link("License", destination: AppInfo.licenseURL)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.vertical, 12)
        }
        .frame(width: 520)
        .background(.background)
        .onReceive(dockTimer) { _ in
            devices = deviceGroups().flatMap { $0.devices }.filter { $0.hasBattery }
        }
    }

    // MARK: Kopf mit App-Symbol

    private var header: some View {
        ZStack {
            // Ladering aus Segmenten als Rahmen um das Symbol, zu drei Vierteln hell
            ChargeRing(segments: 40, lit: 30)
                .stroke(light.opacity(0.9), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .frame(width: 196, height: 196)
                .shadow(color: blue.opacity(0.7), radius: 5)
            ChargeRing(segments: 40, lit: 40, from: 30)
                .stroke(light.opacity(0.22), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .frame(width: 196, height: 196)
            // Wie Finder und Dock (beim Icon-Composer-Format liefert applicationIconImage einen Platzhalter)
            Image(nsImage: NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath))
                .resizable()
                .interpolation(.high)
                .frame(width: 136, height: 136)
                .shadow(color: .black.opacity(0.55), radius: 14, y: 8)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 236)
        // Der Hintergrund reicht bis unter die ausgeblendete Titelleiste, die Ampel-Knöpfe sitzen auf Nachtblau
        .background {
            ZStack {
                LinearGradient(colors: [night, Color(red: 0.05, green: 0.09, blue: 0.24)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [blue.opacity(0.45), .clear], center: .center, startRadius: 10, endRadius: 170)
            }
            .ignoresSafeArea(edges: .top)
        }
        .environment(\.colorScheme, .dark)
        .accessibilityHidden(true)
    }

    private func principle(_ icon: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(Color.accentColor)
                .frame(height: 26)
            Text(title).font(.callout.weight(.semibold))
            Text(detail).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.vertical, 12)
        .padding(.horizontal, 4)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }

    // MARK: Zustand

    /// Die eigenen Geräte auf einen Blick: Anzahl und das Gerät mit dem niedrigsten Akkustand
    private var statusRow: some View {
        let lowest = devices.min { $0.batteryLevel < $1.batteryLevel }
        let tint = lowest.flatMap { batteryTint($0) }.map { Color(nsColor: $0) }
        return HStack(spacing: 12) {
            Image(systemName: lowest.map { batterySymbolName($0) } ?? "battery.0percent")
                .font(.title2)
                .foregroundStyle(tint ?? .secondary)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(devices.count == 1 ? "1 device found".local : String(format: "%lld devices found".local, devices.count))
                    .font(.callout.weight(.semibold))
                if let lowest {
                    Text(String(format: "Lowest battery: %@ with %lld %%".local, lowest.deviceName.displayName, lowest.batteryLevel))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("No Device Found!").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).strokeBorder(.quaternary))
        .accessibilityElement(children: .combine)
    }
}

/// Ring aus Segmenten wie eine Ladeanzeige; zeichnet die Segmente `from` bis `lit`
struct ChargeRing: Shape {
    var segments: Int
    var lit: Int
    var from: Int = 0

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let step = 2 * Double.pi / Double(segments)
        let gap = step * 0.45
        var path = Path()
        for index in from..<min(lit, segments) {
            let start = Double(index) * step - .pi / 2
            path.move(to: CGPoint(x: center.x + cos(start) * radius, y: center.y + sin(start) * radius))
            path.addArc(center: center, radius: radius, startAngle: .radians(start), endAngle: .radians(start + step - gap), clockwise: false)
        }
        return path
    }
}

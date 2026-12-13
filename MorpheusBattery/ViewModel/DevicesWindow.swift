//
//  DevicesWindow.swift
//  MorpheusBattery
//
//  Normales Fenster „Geräte“, das ein Klick aufs Dock-Symbol öffnet.
//  Ersetzt das frühere randlose Fenster auf Menü-Ebene.
//

import AppKit
import SwiftUI

final class DevicesWindowController {
    static let shared = DevicesWindowController()
    private var window: NSWindow?

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: DeviceListView())
            let window = NSWindow(contentViewController: hosting)
            window.title = "MorpheusBattery"
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.setContentSize(NSSize(width: 380, height: 460))
            window.isReleasedWhenClosed = false
            window.setFrameAutosaveName("DevicesWindow")
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func toggle() {
        if let window, window.isVisible, window.isKeyWindow {
            window.orderOut(nil)
        } else {
            show()
        }
    }
}

struct DeviceListView: View {
    @State private var groups = deviceGroups()

    var body: some View {
        Group {
            if groups.isEmpty {
                Text("No Device Found!")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(groups.indices, id: \.self) { index in
                        Section(groups[index].title) {
                            ForEach(groups[index].devices, id: \.deviceID) { device in
                                DeviceRow(device: device, remote: groups[index].isRemote)
                            }
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .frame(minWidth: 320, minHeight: 240)
        .onReceive(dockTimer) { _ in groups = deviceGroups() }
    }
}

struct DeviceRow: View {
    let device: Device
    let remote: Bool
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 10) {
            Image(getDeviceIcon(device))
                .resizable()
                .renderingMode(.template)
                .scaledToFit()
                .frame(width: 20, height: 20)
                .foregroundStyle(.primary)
            VStack(alignment: .leading, spacing: 1) {
                Text(device.deviceName.displayName)
                if let stale = staleText(device) {
                    Text(stale).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if device.hasBattery {
                let tint = batteryTint(device).map { Color(nsColor: $0) }
                Text("\(device.batteryLevel) %")
                    .monospacedDigit()
                    .foregroundStyle(tint ?? .secondary)
                Image(systemName: batterySymbolName(device))
                    .foregroundStyle(tint ?? .primary)
                // Erscheint beim Überfahren und zeigt, dass es einen Verlauf gibt; Platz bleibt reserviert, damit nichts springt
                Button { HistoryWindowController.shared.show(device) } label: {
                    Image(systemName: "chart.xyaxis.line")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help("Battery History…")
                .opacity(hovering ? 1 : 0)
                .disabled(!hovering)
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .onTapGesture(count: 2) { if device.hasBattery { HistoryWindowController.shared.show(device) } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText(device))
        .accessibilityActions {
            if device.hasBattery {
                Button("Battery History…") { HistoryWindowController.shared.show(device) }
            }
        }
        .contextMenu {
            if device.hasBattery {
                Button("Battery Alert…") { DeviceActions.editAlert(device) }
                Button("Battery History…") { HistoryWindowController.shared.show(device) }
            }
            if device.deviceID != "@MacInternalBattery" {
                Button(DeviceActions.isPinned(device) ? "Unpin This Device" : "Pin to Menu Bar") { DeviceActions.togglePin(device) }
            }
            Button("Copy Device Name") { copyToClipboard(device.deviceName) }
            if !remote && device.deviceID != "@MacInternalBattery" {
                Divider()
                Button("Hide From List") { DeviceActions.hide(device) }
            }
        }
    }
}

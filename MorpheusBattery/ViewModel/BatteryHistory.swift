//
//  BatteryHistory.swift
//  MorpheusBattery
//
//  Akku-Verlauf: zeichnet den Ladestand aller Geräte auf (30 Tage), schätzt die
//  Restlaufzeit aus der Entladekurve und zeigt beides in einem Fenster mit Diagramm.
//

import AppKit
import Combine
import Charts
import SwiftUI

// MARK: - Aufzeichnung

struct BatterySample: Codable, Equatable {
    /// Zeitpunkt des Messwerts (Unix-Zeit)
    let t: Double
    /// Ladestand in Prozent
    let l: Int
    /// Lädt gerade
    let c: Bool
}

struct BatteryEstimate {
    /// Verbrauch in Prozentpunkten pro Stunde
    let ratePerHour: Double
    /// Geschätzte Restlaufzeit in Stunden
    let remainingHours: Double
}

final class BatteryHistory {
    static let shared = BatteryHistory()

    static let keepDays = 30.0
    /// Ein unveränderter Wert wird höchstens so oft erneut gespeichert
    private static let repeatInterval = 15.0 * 60
    private static let saveInterval = 10.0 * 60

    private var samples: [String: [BatterySample]] = [:]
    private var dirty = false
    private var lastSave = Date()
    private var url: URL
    /// Nur Testversion: Beispieldaten lesen, nichts aufzeichnen oder speichern (-historyFile <Pfad>)
    private var readOnly = false
    private let saveQueue = DispatchQueue(label: "MorpheusBattery.history", qos: .utility)
    private var timer: Timer?

    static var isEnabled: Bool { ud.object(forKey: "recordHistory") as? Bool ?? true }

    private init() {
        let dir = fd.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent(Bundle.main.bundleIdentifier ?? "MorpheusBattery")
        try? fd.createDirectory(at: dir, withIntermediateDirectories: true)
        url = dir.appendingPathComponent("history.json")
        #if DEBUG
        if let i = CommandLine.arguments.firstIndex(of: "-historyFile"), i + 1 < CommandLine.arguments.count {
            url = URL(fileURLWithPath: CommandLine.arguments[i + 1])
            readOnly = true
        }
        #endif
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([String: [BatterySample]].self, from: data) {
            samples = decoded
        }
    }

    /// Startet die Aufzeichnung einmal pro Minute
    func start() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.record() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in self?.record() }
    }

    func record() {
        guard Self.isEnabled, !readOnly else { return }
        for group in deviceGroups() {
            for d in historyDevices(group.devices) where d.hasBattery { add(d) }
        }
        if dirty && Date().timeIntervalSince(lastSave) > Self.saveInterval { save() }
    }

    private func add(_ d: Device) {
        guard (0...100).contains(d.batteryLevel) else { return }
        // Zeitpunkt des echten Messwerts, damit alte Werte nicht als neu erscheinen
        let t = d.deviceID == "@MacInternalBattery"
            ? Date().timeIntervalSince1970
            : (d.realUpdate != 0 ? d.realUpdate : d.lastUpdate)
        let sample = BatterySample(t: t, l: d.batteryLevel, c: isCharging(d))
        var list = samples[d.deviceName] ?? []
        if let last = list.last {
            guard t > last.t else { return }
            if last.l == sample.l && last.c == sample.c && t - last.t < Self.repeatInterval { return }
        }
        list.append(sample)
        samples[d.deviceName] = list
        dirty = true
        if forecastEligible(d) && !accessories.contains(d.deviceName) {
            accessories.insert(d.deviceName)
            ud.set(Array(accessories), forKey: "historyAccessories")
        }
    }

    /// Zubehör (Maus, Tastatur …), das je aufgezeichnet wurde: für den Hinweis „Lange nicht gesehen“
    private(set) var accessories = Set(ud.stringArray(forKey: "historyAccessories") ?? [])

    /// Letzter aufgezeichneter Wert eines Geräts
    func lastSample(_ name: String) -> BatterySample? { samples[name]?.last }

    func save() {
        guard !readOnly else { return }
        let cutoff = Date().timeIntervalSince1970 - Self.keepDays * 86400
        for (name, list) in samples {
            let kept = list.filter { $0.t >= cutoff }
            samples[name] = kept.isEmpty ? nil : kept
        }
        dirty = false
        lastSave = Date()
        guard let data = try? JSONEncoder().encode(samples) else { return }
        let url = self.url
        saveQueue.async { try? data.write(to: url, options: .atomic) }
    }

    /// Vor dem Beenden: synchron schreiben, sonst geht der Rest verloren
    func flush() {
        if dirty { save() }
        saveQueue.sync {}
    }

    var allNames: [String] { Array(samples.keys) }

    /// Verlauf unter einem neuen Gerätenamen weiterführen (einmalige Umstellung alter Namen)
    func rename(_ old: String, to new: String) {
        guard !readOnly, let list = samples.removeValue(forKey: old) else { return }
        samples[new] = ((samples[new] ?? []) + list).sorted { $0.t < $1.t }
        dirty = true
        save()
    }

    /// Bis 1.8.13 wurden zusammengefasste AirPods als „… 🄻🅁“ aufgezeichnet. Diese Werte einmalig beiden
    /// Einzelkurven zuschlagen (zusammengefasst waren sie nur, solange sich beide kaum unterschieden).
    func splitMergedPods() {
        guard !readOnly, !ud.bool(forKey: "podHistorySplit") else { return }
        for name in samples.keys where name.hasSuffix(podsBoth) {
            guard let list = samples.removeValue(forKey: name) else { continue }
            let base = String(name.dropLast(podsBoth.count))
            for part in [podsLeft, podsRight] {
                var merged = (samples[base + part] ?? []) + list
                merged.sort { $0.t < $1.t }
                var seen = Set<Double>()
                samples[base + part] = merged.filter { seen.insert($0.t).inserted }
            }
            dirty = true
        }
        if dirty { save() }
        ud.set(true, forKey: "podHistorySplit")
    }

    func clear() {
        guard !readOnly else { return }
        samples = [:]
        dirty = false
        let url = self.url
        saveQueue.async { try? fd.removeItem(at: url) }
    }

    func samples(for name: String, since: Double = 0) -> [BatterySample] {
        (samples[name] ?? []).filter { $0.t >= since }
    }

    /// Restlaufzeit aus der jüngsten Entladephase (seit dem letzten Laden, höchstens 7 Tage)
    func estimate(for name: String, level: Int) -> BatteryEstimate? {
        let list = samples(for: name, since: Date().timeIntervalSince1970 - 7 * 86400)
        guard let last = list.last, !last.c else { return nil }
        var segment = [last]
        for s in list.dropLast().reversed() {
            // Laden beendet die Phase, ebenso ein Anstieg über Messschwankungen hinaus
            if s.c || s.l + 1 < segment[0].l { break }
            segment.insert(s, at: 0)
        }
        guard let first = segment.first,
              last.t - first.t >= 3600,
              first.l - last.l >= 3 else { return nil }
        // Lineare Regression: Prozent über Stunden
        let xs = segment.map { ($0.t - first.t) / 3600 }
        let ys = segment.map { Double($0.l) }
        let n = Double(segment.count)
        let mx = xs.reduce(0, +) / n, my = ys.reduce(0, +) / n
        var num = 0.0, den = 0.0
        for (x, y) in zip(xs, ys) { num += (x - mx) * (y - my); den += (x - mx) * (x - mx) }
        guard den > 0 else { return nil }
        let rate = -num / den
        guard rate > 0 else { return nil }
        return BatteryEstimate(ratePerHour: rate, remainingHours: Double(level) / rate)
    }
}

// MARK: - Texte

func remainingText(_ e: BatteryEstimate) -> String {
    let h = e.remainingHours
    if h < 1 { return "Less than an hour left".local }
    if h < 48 { return String(format: "About %lld hours left".local, Int(h.rounded())) }
    return String(format: "About %lld days left".local, Int((h / 24).rounded()))
}

func usageText(_ e: BatteryEstimate) -> String {
    if e.ratePerHour >= 1 {
        return String(format: "Uses %lld %% per hour".local, Int(e.ratePerHour.rounded()))
    }
    return String(format: "Uses %lld %% per day".local, max(1, Int((e.ratePerHour * 24).rounded())))
}

// MARK: - AirPods links und rechts

let podsBoth = " 🄻🅁", podsLeft = " 🄻", podsRight = " 🅁"

/// Im Verlauf haben linker und rechter Ohrhörer je eine eigene Kurve. Zusammengefasst angezeigte AirPods
/// („… 🄻🅁“) durch die beiden Einzelgeräte ersetzen; die App führt sie dabei versteckt mit aktuellem Stand.
func historyDevices(_ list: [Device]) -> [Device] {
    list.flatMap { d -> [Device] in
        guard d.deviceType == "ap_pod_all", d.deviceName.hasSuffix(podsBoth) else { return [d] }
        let base = String(d.deviceName.dropLast(podsBoth.count))
        let parts = [podsLeft, podsRight].compactMap { MorpheusBatteryModel.getByName(base + $0) }
        return parts.isEmpty ? [d] : parts
    }
}

// MARK: - Fenster

/// Welches Gerät das Verlaufsfenster zeigt; ←/→ wechselt zum vorigen/nächsten Gerät mit Akku
final class HistorySelection: ObservableObject {
    @Published var deviceName: String
    @Published var fallback: Device

    init(_ d: Device) {
        let d = historyDevices([d]).first ?? d
        deviceName = d.deviceName
        fallback = d
    }

    /// Geräte mit Akku in der Reihenfolge des Fensters „Geräte“
    static func candidates() -> [Device] {
        var seen = Set<String>()
        return historyDevices(deviceGroups().flatMap(\.devices)).filter { $0.hasBattery && seen.insert($0.deviceName).inserted }
    }

    var canStep: Bool { Self.candidates().count > 1 }

    func step(_ delta: Int) {
        let list = Self.candidates()
        guard list.count > 1 else { return }
        let i = list.firstIndex { $0.deviceName == deviceName } ?? (delta > 0 ? -1 : 0)
        let next = list[((i + delta) % list.count + list.count) % list.count]
        fallback = next
        deviceName = next.deviceName
    }

    /// Direkt ein Gerät wählen (Aufklappmenü im Fenster)
    func select(_ name: String) {
        guard let d = Self.candidates().first(where: { $0.deviceName == name }) else { return }
        fallback = d
        deviceName = name
    }
}

final class HistoryWindowController {
    static let shared = HistoryWindowController()
    private var window: NSWindow?
    private var selection: HistorySelection?
    private var rangeBox = HistoryRangeBox()
    private var keyMonitor: Any?
    private var titleWatch: AnyCancellable?

    /// Aus dem Hauptmenü: offenes Fenster nach vorn holen, sonst mit dem ersten Gerät öffnen
    func showAny() {
        if let window {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            return
        }
        guard let first = HistorySelection.candidates().first else { return }
        show(first)
    }

    func show(_ d: Device, range: HistoryRange? = nil) {
        if let range { rangeBox.range = range }
        let d = historyDevices([d]).first ?? d
        if let window, let selection {
            selection.fallback = d
            selection.deviceName = d.deviceName
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            return
        }
        let selection = HistorySelection(d)
        let hosting = NSHostingController(rootView: BatteryHistoryView(selection: selection, rangeBox: rangeBox))
        let window = NSWindow(contentViewController: hosting)
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.setContentSize(NSSize(width: 660, height: 400))
        window.isReleasedWhenClosed = false
        window.center()
        titleWatch = selection.$deviceName.sink { [weak window] name in
            window?.title = String(format: "Battery History: %@".local, name.displayName)
        }
        // ← / → ohne Zusatztaste: voriges/nächstes Gerät. Lokaler Monitor, damit es auch greift,
        // wenn die Zeitraum-Auswahl den Fokus hat.
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak window, weak selection] event in
            guard let window, event.window === window, let selection,
                  event.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty else { return event }
            switch event.keyCode {
            case 123: selection.step(-1); return nil
            case 124: selection.step(1); return nil
            default: return event
            }
        }
        self.window = window
        self.selection = selection
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}

/// Zeitraum über Gerätewechsel hinweg merken
final class HistoryRangeBox: ObservableObject {
    @Published var range: HistoryRange = .day
}

enum HistoryRange: CaseIterable, Identifiable {
    case day, week, month
    var id: Self { self }
    var seconds: Double {
        switch self {
        case .day: return 86400
        case .week: return 7 * 86400
        case .month: return BatteryHistory.keepDays * 86400
        }
    }
    /// Ab dieser Messpause gilt ein Abschnitt als Ruhezustand (graues Band).
    /// Wächst mit dem Zeitraum, damit Woche/Monat nicht von Nächten zerstückelt werden.
    var gapThreshold: Double {
        switch self {
        case .day: return 2 * 3600
        case .week: return 8 * 3600
        case .month: return 24 * 3600
        }
    }
    var title: LocalizedStringKey {
        switch self {
        case .day: return "24 Hours"
        case .week: return "7 Days"
        case .month: return "30 Days"
        }
    }
}

private struct ChartPoint: Identifiable {
    let id: Int
    let date: Date
    let level: Int
}

/// Zeitraum ohne Messwerte (Mac im Ruhezustand): graues Band hinter der durchgehenden Linie
private struct GapSpan: Identifiable {
    let id: Int
    let start: Date
    let end: Date
    let startLevel: Int
    let endLevel: Int
}

private struct ChargeSpan: Identifiable {
    let id: Int
    let start: Date
    let end: Date
}

struct BatteryHistoryView: View {
    @ObservedObject var selection: HistorySelection
    @ObservedObject var rangeBox: HistoryRangeBox

    private var deviceName: String { selection.deviceName }
    private var fallback: Device { selection.fallback }
    private var range: HistoryRange { rangeBox.range }
    @State private var device: Device?
    @State private var points: [ChartPoint] = []
    @State private var spans: [ChargeSpan] = []
    @State private var gaps: [GapSpan] = []
    @State private var estimate: BatteryEstimate?
    @State private var chartSelection: Date?
    @State private var now = Date()

    private var current: Device { device ?? fallback }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            HStack(spacing: 8) {
                if selection.canStep {
                    // Gerät direkt wählen; ‹ › als normal große Knöpfe statt kleiner Pfeile
                    Picker("Device", selection: Binding(get: { selection.deviceName }, set: { selection.select($0) })) {
                        ForEach(HistorySelection.candidates(), id: \.deviceName) { d in
                            Text(d.deviceName.displayName).tag(d.deviceName)
                        }
                    }
                    .labelsHidden()
                    // Vorrang vor dem Abstand, damit Namen wie „iPhone 15 Pro Max“ nicht gekürzt werden
                    .frame(maxWidth: 280)
                    .layoutPriority(1)
                    ControlGroup {
                        Button { selection.step(-1) } label: { Image(systemName: "chevron.left") }
                            .help("Previous Device (←)")
                            .accessibilityLabel(Text("Previous Device"))
                        Button { selection.step(1) } label: { Image(systemName: "chevron.right") }
                            .help("Next Device (→)")
                            .accessibilityLabel(Text("Next Device"))
                    }
                    .fixedSize()
                    Spacer(minLength: 12)
                }
                Button { exportCSV() } label: { Image(systemName: "square.and.arrow.up") }
                    .help("Export as CSV…")
                    .accessibilityLabel(Text("Export as CSV…"))
                Picker("Period", selection: $rangeBox.range) {
                    ForEach(HistoryRange.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                if !selection.canStep { Spacer() }
            }
            .controlSize(.large)
            if points.isEmpty {
                VStack(spacing: 6) {
                    Text("No history yet").font(.headline)
                    Text("MorpheusBattery records the battery level while it is running. The chart fills up over the next hours.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if points.allSatisfy({ $0.date < domainStart }) {
                // Nur ein Wert vor dem Zeitraum (Gerät war aus): Hinweis statt leerem Diagramm
                VStack(spacing: 6) {
                    Text("No values in this period").font(.headline)
                    Text("The device was off or out of range. Choose a longer period to see older values.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                chart
            }
        }
        .padding(20)
        .frame(minWidth: 560, minHeight: 320)
        .onAppear(perform: reload)
        .onChange(of: range) { reload() }
        .onChange(of: deviceName) { chartSelection = nil; reload() }
        .onReceive(dockTimer) { _ in reload() }
    }

    /// Alle gespeicherten Werte des Geräts (bis 30 Tage) als CSV sichern
    private func exportCSV() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = deviceName.displayName.replacingOccurrences(of: "/", with: "-") + ".csv"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = .current
        var lines = ["time,level,charging"]
        for s in BatteryHistory.shared.samples(for: deviceName) {
            lines.append("\(formatter.string(from: Date(timeIntervalSince1970: s.t))),\(s.l),\(s.c ? 1 : 0)")
        }
        try? (lines.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(getDeviceIcon(current))
                .resizable()
                .renderingMode(.template)
                .scaledToFit()
                .frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(deviceName.displayName).font(.headline)
                Text(statusLine).font(.callout).foregroundStyle(.secondary)
                if let h = BatteryHealthStore.health(for: current) {
                    Text(String(format: "Battery health %lld %%, %lld charge cycles".local, h.capacity, h.cycles))
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
            Spacer()
            let tint = batteryTint(current).map { Color(nsColor: $0) }
            Text("\(current.batteryLevel) %")
                .font(.title2)
                .monospacedDigit()
                .foregroundStyle(tint ?? .primary)
            Image(systemName: batterySymbolName(current))
                .font(.title2)
                .foregroundStyle(tint ?? .primary)
        }
        .accessibilityElement(children: .combine)
    }

    private var statusLine: String {
        if isCharging(current) { return "Charging".local }
        if let e = estimate { return remainingText(e) + " · " + usageText(e) }
        return "Not enough data for an estimate yet".local
    }

    private var chart: some View {
        Chart {
            // Bänder am linken Rand abschneiden: Swift Charts zeichnet sonst über die Achse hinaus
            ForEach(gaps) { gap in
                RectangleMark(xStart: .value("Start", max(gap.start, domainStart)), xEnd: .value("End", gap.end))
                    .foregroundStyle(Color.secondary.opacity(0.12))
            }
            ForEach(spans) { span in
                RectangleMark(xStart: .value("Start", max(span.start, domainStart)), xEnd: .value("End", span.end))
                    .foregroundStyle(Color.green.opacity(0.15))
            }
            ForEach(points) { p in
                LineMark(x: .value("Time", p.date), y: .value("Level", p.level))
                    .foregroundStyle(Color.accentColor)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineJoin: .round))
                if points.count == 1 {
                    PointMark(x: .value("Time", p.date), y: .value("Level", p.level))
                        .foregroundStyle(Color.accentColor)
                        .symbolSize(20)
                }
            }
            if let gap = selectedGap, let chartSelection {
                RuleMark(x: .value("Time", chartSelection))
                    .foregroundStyle(.secondary.opacity(0.5))
                    .annotation(position: .top, alignment: .center, overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                        VStack(spacing: 1) {
                            Text("Sleep – no measurement").font(.callout.bold())
                            Text(gapRangeText(gap)).font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        }
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(.background, in: RoundedRectangle(cornerRadius: 5))
                    }
            } else if let selected = nearestPoint {
                RuleMark(x: .value("Time", selected.date))
                    .foregroundStyle(.secondary.opacity(0.5))
                PointMark(x: .value("Time", selected.date), y: .value("Level", selected.level))
                    .foregroundStyle(Color.accentColor)
                    .annotation(position: .top, alignment: .center, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        VStack(spacing: 1) {
                            Text("\(selected.level) %").font(.callout.bold()).monospacedDigit()
                            Text(selected.date.formatted(range == .day ? .dateTime.hour().minute() : .dateTime.day().month().hour().minute()))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(.background, in: RoundedRectangle(cornerRadius: 5))
                    }
            }
        }
        .chartXScale(domain: domainStart...now)
        .chartYScale(domain: 0...100)
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 25, 50, 75, 100]) { value in
                AxisGridLine()
                AxisValueLabel { Text("\(value.as(Int.self) ?? 0) %") }
            }
        }
        .chartXSelection(value: $chartSelection)
        .accessibilityLabel(Text("Battery History"))
    }

    private var domainStart: Date { now.addingTimeInterval(-range.seconds) }

    /// Maus über einer Lücke: Hinweis statt des nächstgelegenen Messwerts
    private var selectedGap: GapSpan? {
        guard let chartSelection else { return nil }
        return gaps.first { $0.start < chartSelection && chartSelection < $0.end }
    }

    private func gapRangeText(_ gap: GapSpan) -> String {
        let sameDay = Calendar.current.isDate(gap.start, inSameDayAs: gap.end)
        let from = gap.start.formatted(.dateTime.day().month().hour().minute())
        let to = sameDay ? gap.end.formatted(.dateTime.hour().minute()) : gap.end.formatted(.dateTime.day().month().hour().minute())
        return "\(from) – \(to) · \(gap.startLevel) % → \(gap.endLevel) %"
    }

    private var nearestPoint: ChartPoint? {
        guard let chartSelection else { return nil }
        return points.min { abs($0.date.timeIntervalSince(chartSelection)) < abs($1.date.timeIntervalSince(chartSelection)) }
    }

    private func reload() {
        now = Date()
        device = HistorySelection.candidates().first { $0.deviceName == deviceName }
        let since = now.timeIntervalSince1970 - range.seconds
        let history = BatteryHistory.shared
        // Ein Wert vor dem Zeitraum, damit die Linie am linken Rand beginnt
        let all = history.samples(for: deviceName)
        let firstIndex = all.firstIndex { $0.t >= since } ?? all.endIndex
        let list = Array(all[max(0, firstIndex - 1)...])

        var newPoints = [ChartPoint]()
        var newSpans = [ChargeSpan]()
        var newGaps = [GapSpan]()
        var spanStart: Double?
        for (i, s) in list.enumerated() {
            if i > 0 && s.t - list[i - 1].t > range.gapThreshold {
                let prev = list[i - 1]
                newGaps.append(GapSpan(id: newGaps.count, start: Date(timeIntervalSince1970: prev.t), end: Date(timeIntervalSince1970: s.t), startLevel: prev.l, endLevel: s.l))
                if let start = spanStart {
                    newSpans.append(ChargeSpan(id: newSpans.count, start: Date(timeIntervalSince1970: start), end: Date(timeIntervalSince1970: list[i - 1].t)))
                    spanStart = nil
                }
            }
            newPoints.append(ChartPoint(id: i, date: Date(timeIntervalSince1970: s.t), level: s.l))
            if s.c && spanStart == nil { spanStart = s.t }
            if !s.c, let start = spanStart {
                newSpans.append(ChargeSpan(id: newSpans.count, start: Date(timeIntervalSince1970: start), end: Date(timeIntervalSince1970: s.t)))
                spanStart = nil
            }
        }
        if let start = spanStart, let last = list.last {
            newSpans.append(ChargeSpan(id: newSpans.count, start: Date(timeIntervalSince1970: start), end: Date(timeIntervalSince1970: last.t)))
        }
        // Der Wert vor dem Zeitraum kann Tage zurückliegen: die Linie mit dem Zwischenwert am linken Rand
        // beginnen lassen, sonst ragt sie über die Achse hinaus
        if list.count > 1, list[0].t < since {
            let a = list[0], b = list[1]
            let level = Double(a.l) + Double(b.l - a.l) * (since - a.t) / (b.t - a.t)
            newPoints[0] = ChartPoint(id: 0, date: Date(timeIntervalSince1970: since), level: Int(level.rounded()))
        }
        points = newPoints
        spans = newSpans
        gaps = newGaps
        #if DEBUG
        // Debug-Start -selectGap: Auswahl in die Mitte der letzten Lücke setzen (Hinweis prüfen)
        if CommandLine.arguments.contains("-selectGap"), let gap = newGaps.last {
            chartSelection = gap.start.addingTimeInterval(gap.end.timeIntervalSince(gap.start) / 2)
        }
        #endif
        estimate = history.estimate(for: deviceName, level: current.batteryLevel)
    }
}

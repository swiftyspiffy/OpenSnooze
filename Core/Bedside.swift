import Foundation

/// Bedside and Bluetooth reads across all windows share the app's idle timer.
@MainActor struct DisplayHolds {
    private var windows = Set<UUID>()
    private var original = false

    /// Only log Bedside when it changes the timer. A nil result leaves the setting alone.
    mutating func setAwake(_ awake: Bool, for window: UUID, idleTimerDisabled: Bool,
                           bedside: ActivityDetail? = nil, history: ActivityHistory = .shared) -> Bool? {
        if !awake {
            guard windows.remove(window) != nil, windows.isEmpty else { return nil }
            if !original, let bedside { history.log(.bedsideReleased, bedside) }
            return original
        }
        if windows.isEmpty {
            original = idleTimerDisabled
            if !original, bedside != nil { history.log(.bedsideAwake) }
        }
        windows.insert(window)
        return true
    }
}

/// A confirmed start is stable through short radio interruptions and mask breaks.
struct BedsideLaunch {
    static let key = "bedside.openAutomatically"
    private(set) var handled: Date?

    static func session(_ filter: SessionFilter?, connected: Bool, active: Bool?) -> Date? {
        guard connected, active == true, filter?.reported == true else { return nil }
        return filter?.since
    }

    mutating func claim(_ session: Date?, enabled: Bool) -> Bool {
        guard let session, session != handled else { return false }
        handled = session
        return enabled
    }
}

/// Dim only the Bedside view. Half the height of the face covers the full range.
enum BedsideBrightness {
    static let dim = 0.6

    struct Drag {
        private(set) var level: Double?
        private var lastY = 0.0

        mutating func update(from initial: Double, translation: CGSize, height: Double) {
            // Once a vertical swipe starts, keep it through sideways drift over the controls.
            guard level != nil || abs(translation.height) > abs(translation.width) else { return }
            // Use each step so reversing at either limit takes effect immediately.
            level = BedsideBrightness.level(from: level ?? initial, translation: translation.height - lastY, height: height)
            lastY = translation.height
        }
    }

    static func level(from initial: Double, translation: Double, height: Double) -> Double {
        min(1, max(0.08, initial - translation / max(120, height / 2)))
    }
}

/// Keep partial edits visible while the preview uses the last valid sRGB color.
struct BedsideColorInput {
    private(set) var rgb: Int
    private(set) var hex: String
    private(set) var channels: [String]
    private(set) var valid = true

    init(_ rgb: Int) {
        self.rgb = rgb
        hex = Self.code(rgb)
        channels = Self.components(rgb)
    }

    static func code(_ rgb: Int) -> String { String(format: "#%06X", rgb) }

    private static func components(_ rgb: Int) -> [String] {
        [16, 8, 0].map { String((rgb >> $0) & 255) }
    }

    mutating func setHex(_ text: String) {
        hex = text
        var digits = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if digits.first == "#" { digits.removeFirst() }
        guard digits.utf8.count == 6, digits.allSatisfy(\.isHexDigit), let value = Int(digits, radix: 16)
        else { valid = false; return }
        rgb = value
        channels = Self.components(value)
        valid = true
    }

    mutating func setChannel(_ index: Int, to text: String) {
        channels[index] = text
        var value = 0
        for channel in channels {
            guard channel.utf8.count <= 3, channel.utf8.allSatisfy({ (48...57).contains($0) }),
                  let part = UInt8(channel) else { valid = false; return }
            value = value << 8 | Int(part)
        }
        rgb = value
        hex = Self.code(value)
        valid = true
    }

    static func needsLightInk(_ rgb: Int) -> Bool {
        func linear(_ shift: Int) -> Double {
            let v = Double(rgb >> shift & 255) / 255
            return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(16) + 0.7152 * linear(8) + 0.0722 * linear(0) < 0.179
    }
}

/// Local presentation preferences only. No session data or machine settings.
struct BedsideScreens: Equatable, Codable {
    static let key = "bedside.screens.v1"
    private static let defaults = Self()
    var screens: [BedsideScreen]
    var selected: UUID

    init() {
        screens = BedsideScreen.Style.allCases.map { BedsideScreen(style: $0) }
        selected = screens[0].id
    }

    var current: BedsideScreen {
        get { screens.first { $0.id == selected } ?? screens[0] }
        set {
            guard let index = screens.firstIndex(where: { $0.id == selected }) else { return }
            screens[index] = newValue
        }
    }

    static func load(_ data: Data) -> Self {
        guard var value = try? JSONDecoder().decode(Self.self, from: data),
              !value.screens.isEmpty,
              Set(value.screens.map(\.id)).count == value.screens.count,
              value.screens.allSatisfy(\.valid) else { return defaults }
        if !value.screens.contains(where: { $0.id == value.selected }) { value.selected = value.screens[0].id }
        return value
    }

    mutating func add(_ screen: BedsideScreen) {
        var copy = screen
        copy.id = UUID()
        var suffix = 2
        while screens.contains(where: { $0.name.localizedCaseInsensitiveCompare(copy.name) == .orderedSame }) {
            copy.name = "\(screen.name) \(suffix)"
            suffix += 1
        }
        screens.append(copy)
        selected = copy.id
    }

    mutating func step(forward: Bool) {
        guard let index = screens.firstIndex(where: { $0.id == selected }) else { return }
        let next = (index + (forward ? 1 : screens.count - 1)) % screens.count
        selected = screens[next].id
    }

    mutating func removeCurrent() {
        guard screens.count > 1, let index = screens.firstIndex(where: { $0.id == selected }) else { return }
        screens.remove(at: index)
        selected = screens[min(index, screens.count - 1)].id
    }

    mutating func resetCurrent() {
        var replacement = BedsideScreen(style: current.style)
        replacement.id = selected
        replacement.name = current.name
        current = replacement
    }
}

struct BedsideScreen: Codable, Equatable, Identifiable {
    enum Style: String, Codable, CaseIterable {
        case moonrise = "Moonrise", quiet = "Quiet clock", live = "Live readings", orbit = "Orbit"
    }
    enum Sky: String, Codable, CaseIterable {
        case alpine = "Alpine", aurora = "Aurora", dusk = "Dusk", black = "Black"
    }
    enum Dial: String, Codable, CaseIterable {
        case rounded = "Round", light = "Light", mono = "Mono", analog = "Analog"
    }
    enum Position: String, Codable, CaseIterable {
        case top = "Top", middle = "Middle", bottom = "Bottom"
    }
    enum Size: String, Codable, CaseIterable {
        case small = "Small", medium = "Medium", large = "Large"
        var scale: CGFloat {
            switch self { case .small: 0.72; case .medium: 1; case .large: 1.3 }
        }
    }
    enum Side: String, Codable, CaseIterable {
        case leading = "Left", center = "Center", trailing = "Right"
    }
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case moon = "Moon", date = "Date", clock = "Clock", elapsed = "Therapy time"
        case start = "Start time", status = "Session status", readings = "Live readings"
        var id: Self { self }
        var symbol: String {
            switch self {
            case .moon: "moon.stars.fill"
            case .date: "calendar"
            case .clock: "clock.fill"
            case .elapsed: "timer"
            case .start: "bed.double.fill"
            case .status: "antenna.radiowaves.left.and.right"
            case .readings: "waveform.path.ecg"
            }
        }
    }
    struct Item: Equatable, Codable, Identifiable {
        let kind: Kind
        var size: Size
        var side: Side
        var color: Int?
        var id: Kind { kind }
        init(_ kind: Kind, _ size: Size = .medium, _ side: Side = .center) {
            self.kind = kind
            self.size = size
            self.side = side
        }
    }
    enum Metric: String, Codable, CaseIterable, Identifiable {
        case pressure = "Mask pressure", leak = "Leak", rate = "Breathing rate"
        case tidal = "Tidal volume", ventilation = "Minute ventilation"
        var id: Self { self }
        var unit: String {
            switch self {
            case .pressure: "cmH₂O"
            case .leak, .ventilation: "L/min"
            case .rate: "breaths/min"
            case .tidal: "mL"
            }
        }
        func value(in sample: LiveReadings) -> Double? {
            switch self {
            case .pressure: sample.pressure
            case .leak: sample.leak
            case .rate: sample.rate
            case .tidal: sample.tidal
            case .ventilation: sample.ventilation
            }
        }
    }

    var id = UUID()
    var name: String
    let style: Style
    var sky: Sky
    var fadeControls: Bool?
    var livingSky: Bool?
    var tint: Int
    private var customColors: [Int]?
    var dial: Dial = .rounded
    var position: Position = .middle
    var seconds = true
    var motion = true
    var items: [Item]
    var metrics: [Metric] = [.pressure, .leak, .rate]

    init(style: Style) {
        self.style = style
        name = style.localizedTitle
        switch style {
        case .moonrise:
            sky = .alpine
            tint = 0x89F0DC
            items = [Item(.moon), Item(.date), Item(.clock), Item(.elapsed), Item(.status)]
        case .quiet:
            sky = .black
            tint = 0xFFAB76
            dial = .light
            seconds = false
            items = [Item(.clock, .large), Item(.elapsed, .small)]
        case .live:
            sky = .aurora
            tint = 0x92DEFF
            items = [Item(.clock, .small), Item(.elapsed, .large), Item(.start), Item(.readings), Item(.status)]
        case .orbit:
            sky = .dusk
            tint = 0xFFD6A3
            dial = .analog
            items = [Item(.date), Item(.clock, .large), Item(.elapsed), Item(.status)]
        }
    }

    // Older designs only saved the active tint. Keep it in the rotation even
    // if it was one of the editor-only swatches, such as Rose or Honey.
    private static let defaults = [0x89F0DC, 0x92DEFF, 0xC2B3FF, 0xFF837D, 0xFFAB76, 0xFFFFFF]
    var colors: [Int] {
        var choices = customColors ?? Self.defaults
        if !choices.contains(tint) { choices.append(tint) }
        return choices
    }

    mutating func selectColor(_ rgb: Int) {
        let choices = colors
        guard choices.contains(rgb) else { return }
        if customColors == nil && choices != Self.defaults { customColors = choices }
        tint = rgb
    }

    mutating func cycleTint() {
        let choices = colors
        guard let index = choices.firstIndex(of: tint) else { return }
        selectColor(choices[(index + 1) % choices.count])
    }

    mutating func saveColor(_ rgb: Int, adding: Bool) {
        var choices = colors
        guard (0...0xFFFFFF).contains(rgb), !choices.contains(rgb) else { return }
        if adding { choices.append(rgb) }
        else if let index = choices.firstIndex(of: tint) { choices[index] = rgb }
        customColors = choices
        tint = rgb
    }

    mutating func removeColor() {
        var choices = colors
        guard choices.count > 1, let index = choices.firstIndex(of: tint) else { return }
        choices.remove(at: index)
        customColors = choices
        tint = choices[index % choices.count]
    }

    mutating func moveColor(forward: Bool) {
        var choices = colors
        guard let index = choices.firstIndex(of: tint) else { return }
        let next = index + (forward ? 1 : -1)
        guard choices.indices.contains(next) else { return }
        choices.swapAt(index, next)
        customColors = choices
    }

    mutating func resetColors() {
        customColors = nil
        tint = BedsideScreen(style: style).tint
    }

    var valid: Bool {
        let choices = colors
        return choices.allSatisfy { (0...0xFFFFFF).contains($0) } && Set(choices).count == choices.count &&
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        Set(items.map(\.kind)).count == items.count &&
        (contains(.clock) || contains(.elapsed)) &&
        !metrics.isEmpty && Set(metrics).count == metrics.count
    }

    func contains(_ kind: Kind) -> Bool { items.contains { $0.kind == kind } }

    func canHide(_ kind: Kind) -> Bool {
        switch kind {
        case .clock: contains(.elapsed)
        case .elapsed: contains(.clock)
        default: true
        }
    }

    mutating func hide(_ kind: Kind) {
        if canHide(kind) { items.removeAll { $0.kind == kind } }
    }

    mutating func show(_ kind: Kind) {
        if !contains(kind) { items.append(Item(kind)) }
    }

    mutating func move(_ kind: Kind, up: Bool) {
        guard let index = items.firstIndex(where: { $0.kind == kind }) else { return }
        let target = index + (up ? -1 : 1)
        if items.indices.contains(target) { items.swapAt(index, target) }
    }

    mutating func toggleMetric(_ metric: Metric) {
        if metrics.contains(metric) {
            if metrics.count > 1 { metrics.removeAll { $0 == metric } }
        } else {
            metrics.append(metric)
        }
    }

    /// Balance the two panes on a wide screen without changing the saved order.
    var split: Int {
        guard items.count > 1 else { return items.count }
        let weights = items.map { item -> CGFloat in
            let height: CGFloat
            switch item.kind {
            case .moon: height = 128
            case .clock: height = dial == .analog ? 190 : 106
            case .elapsed: height = 82
            case .readings: height = metrics.count > 3 ? 184 : 96
            case .status: height = 44
            case .date, .start: height = 28
            }
            return height * item.size.scale + 16
        }
        let total = weights.reduce(0, +)
        var best = 1, cost = CGFloat.infinity, left: CGFloat = 0
        for i in 1..<items.count {
            left += weights[i-1]
            let separateDate = items[i-1].kind == .date && items[i].kind == .clock
            let score = abs(total - 2 * left) + (separateDate ? 100 : 0)
            if score < cost { cost = score; best = i }
        }
        return best
    }
}

extension LiveReadings {
    func isFresh(at now: Date) -> Bool { (0...20).contains(now.timeIntervalSince(date)) }
}

struct BedsideSnapshot {
    let now: Date
    let clock: SessionClock?
    let status: String
    let warning: Bool
    var help: String?
    var sample: LiveReadings?
    var readingHint: String?

    var elapsed: Duration? {
        clock?.elapsed(at: now).map { .seconds(Int($0)) }
    }

    func therapyTime(seconds: Bool) -> String? {
        elapsed?.formatted(.time(pattern: seconds ? .hourMinuteSecond : .hourMinute(padHourToLength: 1, roundSeconds: .down)))
    }

    var freshReadings: LiveReadings? {
        guard !warning, readingHint == nil, let sample, sample.isFresh(at: now) else { return nil }
        return sample
    }
}

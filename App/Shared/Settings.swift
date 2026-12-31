import GameCore
import SwiftUI

/// A switch of one game, beyond those that all have.
struct Option: Identifiable {
    let id: String
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
}

/// The settings, kept by the system and part of a backup.
enum Settings {
    private static let defaults: [String: Setting] = ["sounds": .flag(true), "animations": .flag(true), "showTimer": .flag(false)].merging(GameOptions.defaults) { $1 }

    static func register(in store: UserDefaults = .standard) {
        store.register(defaults: defaults.compactMapValues { setting -> Any? in
            switch setting {
            case .flag(let flag): flag
            case .text(let text): text
            case .other: nil
            }
        })
    }
    static func current(_ store: UserDefaults = .standard) -> [String: Setting] {
        Dictionary(uniqueKeysWithValues: defaults.map { key, value in
            switch value {
            case .flag: (key, .flag(store.bool(forKey: key)))
            default: (key, store.string(forKey: key).map { .text($0) } ?? value)
            }
        })
    }
    /// Takes over only known settings with usable values.
    static func apply(_ settings: [String: Setting], to store: UserDefaults = .standard) {
        for (key, value) in settings {
            switch (value, defaults[key]) {
            case (.flag(let flag), .flag): store.set(flag, forKey: key)
            case (.text(let text), .text) where key != "table" || TableStyle(rawValue: text) != nil: store.set(text, forKey: key)
            default: break
            }
        }
    }
}

/// As `withAnimation`, unless the player switched animations off. What the system asks for does not count: without them the games are hard to follow.
@MainActor @discardableResult func animate<Result>(_ animation: Animation, _ change: () throws -> Result) rethrows -> Result {
    try withAnimation(UserDefaults.standard.bool(forKey: "animations") ? animation : nil, change)
}

/// The colour of the table. The names are those in backups.
enum TableStyle: String, CaseIterable, Identifiable {
    case mist, linen, sage, felt, slate, navy, oak
    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .mist: "Mist"
        case .linen: "Linen"
        case .sage: "Sage"
        case .felt: "Felt"
        case .slate: "Slate"
        case .navy: "Navy"
        case .oak: "Oak"
        }
    }
    var color: Color {
        switch self {
        case .mist: Color(hex: 0xDFE3EA)
        case .linen: Color(hex: 0xE6DCCB)
        case .sage: Color(hex: 0xC5D2C0)
        case .felt: Color(hex: 0x2B6B4F)
        case .slate: Color(hex: 0x40454D)
        case .navy: Color(hex: 0x1C2B4F)
        case .oak: Color(hex: 0x87613D)
        }
    }
    var isLight: Bool { [.mist, .linen, .sage].contains(self) }
}

extension Color {
    init(hex: UInt32) { self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255) }
}

/// Small circles to choose the background from.
struct TableChoice: View {
    @AppStorage("table") private var table = TableStyle.felt

    var body: some View {
        HStack(spacing: 2) {
            ForEach(TableStyle.allCases) { style in
                Button { table = style } label: {
                    Circle().fill(style.color).strokeBorder(.secondary.opacity(0.6))
                        .frame(width: 32, height: 32).padding(5)
                        .overlay { if table == style { Circle().strokeBorder(.tint, lineWidth: 3) } }
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(style.title))
                .accessibilityAddTraits(table == style ? .isSelected : [])
                .accessibilityIdentifier("table-\(style.rawValue)")
            }
        }
    }
}

/// The switches, on the settings page and in the menu of a game.
struct OptionToggles: View {
    @AppStorage("sounds") private var sounds = true
    @AppStorage("animations") private var animations = true
    @AppStorage("showTimer") private var showsTimer = false

    var body: some View {
        Toggle("Sounds", isOn: $sounds).accessibilityIdentifier("option-sounds")
        Toggle("Animations", isOn: $animations).accessibilityIdentifier("option-animations")
        Toggle("Show Timer", isOn: $showsTimer).accessibilityIdentifier("option-showTimer")
        ForEach(GameOptions.toggles) { OptionToggle(option: $0) }
    }
}
private struct OptionToggle: View {
    let option: Option
    @AppStorage private var isOn: Bool
    init(option: Option) {
        self.option = option
        _isOn = AppStorage(wrappedValue: false, option.id)
    }
    var body: some View {
        Toggle(isOn: $isOn) {
            Text(option.title)
            Text(option.detail)
        }
        .accessibilityIdentifier("option-\(option.id)")
    }
}

enum TimeText {
    /// 4:05 or 1:02:03.
    static func clock(_ seconds: Double) -> String {
        Duration.seconds(Int(seconds)).formatted(.time(pattern: seconds >= 3600 ? .hourMinuteSecond : .minuteSecond))
    }
    static func spent(_ seconds: Double) -> String { Duration.seconds(Int(seconds)).formatted(.units(allowed: [.hours, .minutes], width: .narrow)) }
}
extension Double {
    /// 99 % until really everything is done.
    var percent: String { ((self * 100).rounded(.down) / 100).formatted(.percent.precision(.fractionLength(0))) }
}

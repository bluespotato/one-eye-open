// The app's logic without any UI, so it can be tested.
// The root helper (helper/helper.sh) is what controls sleep. The app only writes small files the helper reads.
import Foundation

/// How long the helper may take to act on a change (it checks every 5 seconds) before we show a warning
let graceSeconds = 15.0

enum AwakeState: CaseIterable {
    case active        // on, plugged in: closing the lid won't sleep
    case batteryAwake  // on, battery, an agent is working: closing the lid won't sleep
    case armed         // on, battery, nothing to stay awake for: closing the lid sleeps
    case paused        // behaves like any other Mac
    case stuckAwake    // paused, but sleep is still blocked
    case stuckAsleep   // on and plugged in, but sleep is not blocked
    case stopped       // the helper is installed but not running
    case needsSetup    // the helper is not installed

    /// Badge at the lower right of the MacBook symbol. The MacBook itself never changes, so the icon doesn't jump
    var badgeName: String? {
        switch self {
        case .active: "bolt.fill"
        case .batteryAwake: "sparkles"
        case .armed: nil
        case .paused: "moon.fill"
        case .stuckAwake, .stuckAsleep, .stopped: "exclamationmark.triangle.fill"
        case .needsSetup: "gearshape.fill"
        }
    }

    var statusText: String {
        switch self {
        case .active: "On: stays awake with the lid closed"
        case .batteryAwake: "On battery: staying awake while an agent works"
        case .armed: "On battery: sleeps normally until an agent works"
        case .paused: "Paused: sleeps normally"
        case .stuckAwake: "Paused, but something is still blocking sleep"
        case .stuckAsleep: "On, but this Mac can still sleep (it may be too hot)"
        case .stopped: "The helper is not running"
        case .needsSetup: "Setup needed"
        }
    }
}

/// Is the Mac doing something other than what it should? `nil` (unreadable) never counts as wrong
func isMismatch(paused: Bool, onAC: Bool, sleepBlocked: Bool?, helperAlive: Bool) -> Bool {
    if !helperAlive { return true }
    guard let sleepBlocked else { return false }
    return paused ? sleepBlocked : (onAC && !sleepBlocked)
}

/// On battery, sleep is only ever blocked because the helper sees an agent working
func awakeState(installed: Bool, paused: Bool, onAC: Bool, sleepBlocked: Bool?, helperAlive: Bool, mismatchSeconds: Double) -> AwakeState {
    guard installed else { return .needsSetup }
    let late = mismatchSeconds > graceSeconds
        && isMismatch(paused: paused, onAC: onAC, sleepBlocked: sleepBlocked, helperAlive: helperAlive)
    if late && !helperAlive { return .stopped }
    if paused { return late ? .stuckAwake : .paused }
    if onAC { return late ? .stuckAsleep : .active }
    return sleepBlocked == true ? .batteryAwake : .armed
}

/// setup.sh prints "installed" or "uninstalled", and after that anything the user should know
func setupNote(_ output: String) -> String? {
    let lines = output.split(whereSeparator: \.isNewline).dropFirst()
    return lines.isEmpty ? nil : lines.joined(separator: "\n")
}

/// The settings file. The helper checks the same keys and ranges again (`load_settings` in helper.sh)
struct Settings: Equatable {
    var batteryMode = true
    var minBattery = 20
    var quietMinutes = 10

    static let minBatteryChoices = [10, 20, 30, 50]
    static let quietMinutesChoices = [5, 10, 20, 30, 60]

    init() {}

    init(text: String) {
        for line in text.split(separator: "\n") {
            let parts = line.split(separator: "=", maxSplits: 1)
            guard parts.count == 2, let value = Int(parts[1]) else { continue }
            switch parts[0] {
            case "battery_mode" where (0...1).contains(value): batteryMode = value == 1
            case "min_battery" where (10...90).contains(value): minBattery = value
            case "quiet_minutes" where (1...120).contains(value): quietMinutes = value
            default: break
            }
        }
    }

    var text: String { "battery_mode=\(batteryMode ? 1 : 0)\nmin_battery=\(minBattery)\nquiet_minutes=\(quietMinutes)\n" }
}

/// Watts going out to devices attached over USB-C, from the battery's "PowerOutDetails" (milliwatts per port).
/// The entry only exists while something is attached. Below 0.2 W is not worth mentioning
func attachedWatts(_ powerOutDetails: Any?) -> Double? {
    guard let ports = powerOutDetails as? [[String: Any]] else { return nil }
    let watts = ports.compactMap { ($0["Watts"] as? NSNumber)?.doubleValue }.filter { $0 > 0 }.reduce(0, +) / 1000
    return watts >= 0.2 && watts < 500 ? watts : nil
}

func attachedText(_ watts: Double) -> String {
    "Attached devices are using \(String(format: "%.1f", locale: Locale(identifier: "en_US"), watts)) W"
}

/// The helper only trusts an app in an Applications folder: elsewhere macOS may run it from a temporary copy
func isInApplications(_ path: String, home: String) -> Bool {
    path.hasPrefix("/Applications/") || path.hasPrefix(home + "/Applications/")
}

/// AppleScript that runs a script as root after macOS asked for the password.
/// Quoted twice: once for the shell (single quotes), once for AppleScript (double quotes)
func adminScript(_ command: [String], prompt: String, asAdmin: Bool = true) -> String {
    func shellQuoted(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }
    func appleQuoted(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }
    let shell = command.map(shellQuoted).joined(separator: " ")
    return "do shell script \(appleQuoted(shell))"
        + (asAdmin ? " with prompt \(appleQuoted(prompt)) with administrator privileges" : "")
}

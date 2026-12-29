// Tests for app/Core.swift and app/Icon.swift. Run with tests/run.sh
import AppKit

@main
struct CoreTests {
    static var passed = 0, failed = 0

    static func check<T: Equatable>(_ name: String, _ want: T, _ got: T) {
        if want == got { passed += 1 } else { failed += 1; print("FAIL \(name)\n  want: \(want)\n  got:  \(got)") }
    }

    static func state(_ installed: Bool = true, paused: Bool = false, ac: Bool, blocked: Bool?, wrongFor: Double = 0, alive: Bool = true) -> AwakeState {
        awakeState(installed: installed, paused: paused, onAC: ac, sleepBlocked: blocked, helperAlive: alive, mismatchSeconds: wrongFor)
    }

    /// Left 60% of the 2x bitmap; the badge never reaches this part
    static func bodyPixels(_ image: NSImage?) -> [UInt8] {
        guard let rep = image?.representations.compactMap({ $0 as? NSBitmapImageRep }).max(by: { $0.pixelsWide < $1.pixelsWide }),
              let data = rep.bitmapData else { return [] }
        let cut = Int(Double(rep.pixelsWide) * 0.6)
        return (0..<rep.pixelsHigh).flatMap { y in (0..<cut * 4).map { data[y * rep.bytesPerRow + $0] } }
    }

    static func runAppleScript(_ source: String) -> String {
        var error: NSDictionary?
        let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
        return result?.stringValue ?? "error: \(error ?? [:])"
    }

    static func main() {
        // What the icon shows
        check("plugged in", .active, state(ac: true, blocked: true))
        check("battery, agent working", .batteryAwake, state(ac: false, blocked: true))
        check("battery, nothing to do", .armed, state(ac: false, blocked: false))
        check("battery, unreadable", .armed, state(ac: false, blocked: nil))
        check("paused, plugged in", .paused, state(paused: true, ac: true, blocked: false))
        check("paused, on battery", .paused, state(paused: true, ac: false, blocked: false))
        check("helper missing wins over everything", .needsSetup, state(false, paused: true, ac: true, blocked: true, wrongFor: 99))

        // Never claim something that isn't true, but give the helper time to react
        check("just paused, still blocked", .paused, state(paused: true, ac: true, blocked: true, wrongFor: 5))
        check("paused, still blocked after 16 s", .stuckAwake, state(paused: true, ac: true, blocked: true, wrongFor: 16))
        check("just plugged in, not blocked yet", .active, state(ac: true, blocked: false, wrongFor: 5))
        check("plugged in, not blocked after 16 s", .stuckAsleep, state(ac: true, blocked: false, wrongFor: 16))
        check("helper silent for 16 s", .stopped, state(ac: true, blocked: true, wrongFor: 16, alive: false))
        check("helper silent on battery", .stopped, state(ac: false, blocked: false, wrongFor: 16, alive: false))
        check("helper silent while paused", .stopped, state(paused: true, ac: true, blocked: false, wrongFor: 16, alive: false))
        check("helper silent for a moment (just woke up)", .active, state(ac: true, blocked: true, wrongFor: 3, alive: false))
        check("helper silent counts as wrong", true, isMismatch(paused: false, onAC: false, sleepBlocked: false, helperAlive: false))
        check("notes: none", nil, setupNote("installed"))
        check("notes: everything after the first line (AppleScript turns line breaks into \\r)", "One.\nTwo.", setupNote("installed\rOne.\rTwo."))
        check("unreadable is not a warning", .active, state(ac: true, blocked: nil, wrongFor: 99))
        check("battery without an agent is not a warning", .armed, state(ac: false, blocked: false, wrongFor: 99))
        check("mismatch: paused but blocked", true, isMismatch(paused: true, onAC: false, sleepBlocked: true, helperAlive: true))
        check("mismatch: on AC but not blocked", true, isMismatch(paused: false, onAC: true, sleepBlocked: false, helperAlive: true))
        check("mismatch: on battery, either is fine", [false, false],
              [true, false].map { isMismatch(paused: false, onAC: false, sleepBlocked: $0, helperAlive: true) })

        // Settings
        check("settings: defaults", "battery_mode=1\nmin_battery=20\nquiet_minutes=10\n", Settings().text)
        var custom = Settings(); custom.batteryMode = false; custom.minBattery = 50; custom.quietMinutes = 60
        check("settings: survive writing and reading", custom, Settings(text: custom.text))
        check("settings: nonsense is ignored", Settings(), Settings(text: "min_battery=5\nquiet_minutes=abc\nbattery_mode=2\nhello\n=\n"))
        check("settings: every choice is allowed by the reader", Settings.minBatteryChoices,
              Settings.minBatteryChoices.map { Settings(text: "min_battery=\($0)").minBattery })
        check("settings: every quiet time too", Settings.quietMinutesChoices,
              Settings.quietMinutesChoices.map { Settings(text: "quiet_minutes=\($0)").quietMinutes })

        // Power going out to attached devices. The first sample is real: an external SSD on a MacBook Pro
        let ssd: [[String: Any]] = [["PortIndex": 2, "Watts": 1697, "Current": 324, "AdapterVoltage": 5236, "PDPowermW": 0]]
        check("watts: one SSD", 1.697, attachedWatts(ssd))
        check("watts: two devices are added up", 2.697, attachedWatts(ssd + [["PortIndex": 1, "Watts": 1000]]))
        check("watts: nothing attached (no entry)", nil, attachedWatts(nil))
        check("watts: empty list", nil, attachedWatts([[String: Any]]()))
        check("watts: too little to mention", nil, attachedWatts([["Watts": 40]]))
        check("watts: no such key", nil, attachedWatts([["Current": 3]]))
        check("watts: nonsense is not shown", nil, attachedWatts([["Watts": 4_294_967_295]]))
        check("watts: text", "Attached devices are using 1.7 W", attachedText(1.697))

        // Where the app may run from
        check("in /Applications", true, isInApplications("/Applications/One Eye Open.app", home: "/Users/a"))
        check("in ~/Applications", true, isInApplications("/Users/a/Applications/One Eye Open.app", home: "/Users/a"))
        check("in Downloads", false, isInApplications("/Users/a/Downloads/One Eye Open.app", home: "/Users/a"))
        check("temporary copy made by macOS", false, isInApplications("/private/var/folders/x/AppTranslocation/y/d/One Eye Open.app", home: "/Users/a"))

        // The admin command really runs here, just without asking for a password
        let nasty = ["/usr/bin/printf", "[%s]", "a b", "it's", "say \"hi\"", "back\\slash", "$(whoami)", "`id`"]
        check("admin command: arguments arrive unchanged", "[a b][it's][say \"hi\"][back\\slash][$(whoami)][`id`]",
              runAppleScript(adminScript(nasty, prompt: "", asAdmin: false)))
        check("admin command: asks for the password", true,
              adminScript(["x"], prompt: "Why \"now\"?").hasSuffix("with prompt \"Why \\\"now\\\"?\" with administrator privileges"))

        // Icons. A misspelled symbol name would make the icon disappear, so every state is really drawn
        let images = AwakeState.allCases.map { statusImage(for: $0) }
        check("icon: all states can be drawn", 0, images.filter { $0 == nil }.count)
        check("icon: all follow light and dark menu bars", true, images.allSatisfy { $0?.isTemplate == true })
        check("icon: all have the same size", 1, Set(images.map { $0?.size.width ?? -1 }).count)
        check("icon: every badge looks different", Set(AwakeState.allCases.map(\.badgeName)).count, Set(images.map { $0?.tiffRepresentation }).count)
        check("icon: the MacBook is there", true, bodyPixels(images[0]).contains { $0 != 0 })
        check("icon: the MacBook never changes", 1, Set(images.map(bodyPixels)).count)
        check("every state has its own text", AwakeState.allCases.count, Set(AwakeState.allCases.map(\.statusText)).count)

        print("\(passed) passed, \(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}

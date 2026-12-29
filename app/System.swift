// Everything that reads from or writes to the Mac.
import AppKit
import IOKit.ps
import ServiceManagement

enum Mac {
    static func isOnAC() -> Bool {
        let info = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        return IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String? == kIOPMACPowerKey
    }

    /// Is sleep blocked right now? Same value as "SleepDisabled" in `pmset -g`. nil if unreadable.
    /// The property does not exist until somebody sets it for the first time: that means no
    static func isSleepBlocked() -> Bool? {
        guard let power = properties(of: "IOPMrootDomain") else { return nil }
        return power["SleepDisabled"] as? Bool ?? false
    }

    static func hasLid() -> Bool { properties(of: "IOPMrootDomain")?["AppleClamshellState"] != nil }

    static func attachedWatts() -> Double? { OneEyeOpen.attachedWatts(properties(of: "AppleSmartBattery")?["PowerOutDetails"]) }

    private static func properties(of service: String) -> [String: Any]? {
        let entry = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(service))
        guard entry != 0 else { return nil }
        defer { IOObjectRelease(entry) }
        var result: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(entry, &result, kCFAllocatorDefault, 0) == KERN_SUCCESS else { return nil }
        return result?.takeRetainedValue() as? [String: Any]
    }
}

/// The files in ~/.one-eye-open that the helper reads
enum UserFiles {
    static let folder = NSHomeDirectory() + "/.one-eye-open"
    static let paused = folder + "/paused"
    static let settings = folder + "/settings"
    static let appPath = folder + "/app-path"

    /// lstat, not stat: anything at that path means paused, a broken link too. Same rule as in the helper
    static var isPaused: Bool { (try? FileManager.default.attributesOfItem(atPath: paused)) != nil }

    static func setPaused(_ on: Bool) throws {
        if on { try write("", to: paused) } else { try FileManager.default.removeItem(atPath: paused) }
    }

    static func loadSettings() -> Settings {
        Settings(text: (try? String(contentsOfFile: settings, encoding: .utf8)) ?? "")
    }

    static func write(_ text: String, to path: String) throws {
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        try text.write(toFile: path, atomically: true, encoding: .utf8)
    }

    static func removeAll() {
        for path in [paused, settings, appPath] { try? FileManager.default.removeItem(atPath: path) }
        rmdir(folder)   // only succeeds when empty
    }
}

/// The root helper: is it installed, and is it the same version as the one inside this app?
enum Helper {
    enum Status { case missing, outdated, current }
    enum Failure: Error { case canceled, failed(String) }

    static let folder = "/Library/Application Support/One Eye Open"
    static let plist = "/Library/LaunchDaemons/io.github.bluespotato.one-eye-open.helper.plist"

    static var status: Status {
        let files = FileManager.default
        guard files.fileExists(atPath: plist), files.fileExists(atPath: folder + "/helper.sh") else { return .missing }
        let same = ["helper.sh", "thermal"].allSatisfy { name in
            guard let bundled = Bundle.main.path(forResource: name == "thermal" ? "thermal" : "helper", ofType: name == "thermal" ? nil : "sh")
            else { return false }
            return files.contentsEqual(atPath: bundled, andPath: folder + "/" + name)
        }
        return same ? .current : .outdated
    }

    /// The helper touches this file every 30 seconds. Older than that means it crashed, hangs or was switched off
    static var isAlive: Bool {
        guard let beat = try? FileManager.default.attributesOfItem(atPath: folder + "/heartbeat")[.modificationDate] as? Date else { return false }
        return abs(beat.timeIntervalSinceNow) < 90
    }

    /// Both return a note for the user, if there is one
    static func install() throws -> String? { try runSetup(["install", NSUserName()], prompt: "One Eye Open wants to install its background helper.") }
    static func uninstall() throws -> String? { try runSetup(["uninstall"], prompt: "One Eye Open wants to remove its background helper.") }

    private static func runSetup(_ arguments: [String], prompt: String) throws -> String? {
        guard let setup = Bundle.main.path(forResource: "setup", ofType: "sh") else { throw Failure.failed("The app is incomplete. Please download it again.") }
        var error: NSDictionary?
        let output = NSAppleScript(source: adminScript(["/bin/bash", setup] + arguments, prompt: prompt))?.executeAndReturnError(&error)
        guard let error else { return setupNote(output?.stringValue ?? "") }
        if error[NSAppleScript.errorNumber] as? Int == -128 { throw Failure.canceled }
        throw Failure.failed(error[NSAppleScript.errorMessage] as? String ?? "Unknown error")
    }
}

enum LoginItem {
    static var isOn: Bool { SMAppService.mainApp.status == .enabled }
    static func set(_ on: Bool) throws {
        if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    }
}

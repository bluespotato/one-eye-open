// Runs the app's own system code (app/System.swift) from the command line, so tests/install.ci.sh can check it
// against the real helper. Built into a copy of the app, because the helper files and the login item belong to a bundle.
import Foundation

@main
struct SystemCheck {
    static func main() throws {
        switch CommandLine.arguments.dropFirst().joined(separator: " ") {
        case "helper": print(Helper.status)
        case "blocked": print(Mac.isSleepBlocked().map { $0 ? "1" : "0" } ?? "unreadable")
        case "ac": print(Mac.isOnAC())
        case "alive": print(Helper.isAlive)
        case "register": try UserFiles.write("/Applications/One Eye Open.app\n", to: UserFiles.appPath)
        case "pause": try UserFiles.setPaused(true); print(UserFiles.isPaused)
        case "resume": try UserFiles.setPaused(false); print(UserFiles.isPaused)
        case "limit 50": var s = UserFiles.loadSettings(); s.minBattery = 50; try UserFiles.write(s.text, to: UserFiles.settings); print(UserFiles.loadSettings().minBattery)
        case "battery on", "battery off":
            var s = UserFiles.loadSettings(); s.batteryMode = CommandLine.arguments.last!.hasSuffix("on"); try UserFiles.write(s.text, to: UserFiles.settings)
        case "login": print(LoginItem.isOn)
        case "login on": try LoginItem.set(true); print(LoginItem.isOn)
        case "login off": try LoginItem.set(false); print(LoginItem.isOn)
        case "clean": UserFiles.removeAll(); print(FileManager.default.fileExists(atPath: UserFiles.folder))
        default: print("?"); exit(1)
        }
    }
}

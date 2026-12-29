// One Eye Open: the menu bar app.
// Left click: pause / resume. Right click (or control-click): status and options.
// All state lives on disk, so quitting or crashing never affects the helper.
import AppKit

let homepage = URL(string: "https://github.com/bluespotato/one-eye-open")!

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var timer: Timer?
    private var mismatchSince: Date?
    private var helperStatus = Helper.Status.missing

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)   // no Dock icon
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])

        let path = Bundle.main.bundlePath
        // --anywhere is for looking at the app during development. The helper ignores apps outside Applications
        if !isInApplications(path, home: NSHomeDirectory()) && !CommandLine.arguments.contains("--anywhere") {
            alert("Move One Eye Open to Applications", "Drag it into your Applications folder, then open it from there.", ["Quit"])
            NSApp.terminate(nil)
            return
        }
        // The helper reads this: if the app is deleted, it lets the Mac sleep normally again
        try? UserFiles.write(path + "\n", to: UserFiles.appPath)

        helperStatus = Helper.status
        refresh()
        timer = Timer.scheduledTimer(timeInterval: 5, target: self, selector: #selector(refresh), userInfo: nil, repeats: true)
        if helperStatus != .current { offerSetup() }
    }

    // MARK: State

    /// Read fresh every time, so the icon shows what the Mac is really doing
    private func currentState() -> AwakeState {
        let paused = UserFiles.isPaused, onAC = Mac.isOnAC(), blocked = Mac.isSleepBlocked(), alive = Helper.isAlive
        if isMismatch(paused: paused, onAC: onAC, sleepBlocked: blocked, helperAlive: alive) {
            mismatchSince = mismatchSince ?? Date()
        } else {
            mismatchSince = nil
        }
        return awakeState(installed: helperStatus != .missing, paused: paused, onAC: onAC, sleepBlocked: blocked,
                          helperAlive: alive, mismatchSeconds: mismatchSince.map { -$0.timeIntervalSinceNow } ?? 0)
    }

    @objc private func refresh() {
        let state = currentState()
        statusItem.button?.image = statusImage(for: state)
        statusItem.button?.toolTip = (["One Eye Open", state.statusText] + [Mac.attachedWatts().map(attachedText)].compactMap { $0 })
            .joined(separator: "\n")
    }

    // MARK: Clicks

    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else if [.needsSetup, .stopped].contains(currentState()) {
            offerSetup()   // pausing would do nothing
        } else {
            togglePause()
        }
    }

    @objc private func togglePause() {
        attempt("Could not change the pause setting") { try UserFiles.setPaused(!UserFiles.isPaused) }
    }

    @objc private func toggleBatteryMode() { change { $0.batteryMode.toggle() } }
    @objc private func pickMinBattery(_ item: NSMenuItem) { change { $0.minBattery = item.tag } }
    @objc private func pickQuietMinutes(_ item: NSMenuItem) { change { $0.quietMinutes = item.tag } }

    private func change(_ edit: (inout Settings) -> Void) {
        var settings = UserFiles.loadSettings()
        edit(&settings)
        attempt("Could not save the settings") { try UserFiles.write(settings.text, to: UserFiles.settings) }
    }

    @objc private func toggleLoginItem() {
        attempt("Could not change the login item") { try LoginItem.set(!LoginItem.isOn) }
    }

    @objc private func openHomepage() { NSWorkspace.shared.open(homepage) }
    @objc private func openDeviceHelp() { NSWorkspace.shared.open(URL(string: homepage.absoluteString + "#attached-devices")!) }

    private func attempt(_ failure: String, _ work: () throws -> Void) {
        do { try work() } catch { alert(failure, error.localizedDescription, ["OK"]) }
        refresh()
    }

    // MARK: Menu

    private func showMenu() {
        helperStatus = Helper.status
        refresh()
        // Attach the menu, open it with a simulated click (returns when it closes), then detach it again,
        // so that a left click keeps working as a switch
        statusItem.menu = makeMenu(currentState())
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    private func makeMenu(_ state: AwakeState) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.addItem(info(state.statusText))
        if let watts = Mac.attachedWatts() {
            menu.addItem(info(attachedText(watts), "They can drain the battery during sleep too.\nUnplug what you don't need.",
                              #selector(openDeviceHelp)))
        }
        menu.addItem(.separator())
        if helperStatus == .missing {
            menu.addItem(action("Set Up…", #selector(offerSetup)))
        } else {
            if helperStatus == .outdated {
                menu.addItem(action("Update Helper…", #selector(offerSetup)))
            } else if [.stopped, .stuckAwake, .stuckAsleep].contains(state) {
                menu.addItem(action("Repair Helper…", #selector(offerSetup)))
            }
            menu.addItem(action(UserFiles.isPaused ? "Resume" : "Pause", #selector(togglePause)))
            let battery = NSMenuItem(title: "On Battery", action: nil, keyEquivalent: "")
            battery.submenu = batteryMenu(UserFiles.loadSettings())
            menu.addItem(battery)
        }
        menu.addItem(action("Open at Login", #selector(toggleLoginItem), on: LoginItem.isOn))
        menu.addItem(.separator())
        menu.addItem(action("One Eye Open Website", #selector(openHomepage)))
        if helperStatus != .missing { menu.addItem(action("Uninstall…", #selector(uninstall))) }
        let helperRuns = ![.needsSetup, .stopped].contains(state)
        let quit = NSMenuItem(title: helperRuns ? "Quit (Keeps Working)" : "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
        return menu
    }

    private func batteryMenu(_ settings: Settings) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.addItem(action("Stay Awake While an Agent Works", #selector(toggleBatteryMode), on: settings.batteryMode))
        menu.addItem(.separator())
        menu.addItem(.sectionHeader(title: "Sleep When the Battery Is Below"))
        for percent in Settings.minBatteryChoices {
            menu.addItem(action("\(percent)%", #selector(pickMinBattery), on: settings.minBattery == percent, tag: percent, enabled: settings.batteryMode))
        }
        menu.addItem(.separator())
        menu.addItem(.sectionHeader(title: "Sleep When the Agent Has Been Quiet For"))
        for minutes in Settings.quietMinutesChoices {
            menu.addItem(action("\(minutes) minutes", #selector(pickQuietMinutes), on: settings.quietMinutes == minutes, tag: minutes, enabled: settings.batteryMode))
        }
        return menu
    }

    /// A line to read. Left enabled even without an action, because macOS dims disabled items until they are hard to read
    private func info(_ title: String, _ detail: String? = nil, _ selector: Selector? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: "")
        item.target = self
        let text = NSMutableAttributedString(string: title, attributes: [.font: NSFont.menuFont(ofSize: 0), .foregroundColor: NSColor.labelColor])
        if let detail {
            text.append(NSAttributedString(string: "\n" + detail, attributes: [
                .font: NSFont.menuFont(ofSize: NSFont.smallSystemFontSize), .foregroundColor: NSColor.secondaryLabelColor]))
        }
        item.attributedTitle = text
        return item
    }

    private func action(_ title: String, _ selector: Selector, on: Bool = false, tag: Int = 0, enabled: Bool = true) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: "")
        item.target = self
        item.state = on ? .on : .off
        item.tag = tag
        item.isEnabled = enabled
        return item
    }

    // MARK: Setup and removal

    @objc private func offerSetup() {
        helperStatus = Helper.status
        let (title, text, button) = switch helperStatus {
        case .missing: ("Set up One Eye Open", """
            One Eye Open installs a small background helper that controls sleep. macOS will ask for your password once.

            Plugged in: your Mac stays awake with the lid closed.
            On battery: it stays awake only while Claude Code or Codex is working.

            You can pause or uninstall it from the menu bar at any time.
            """ + (Mac.hasLid() ? "" : "\n\nThis Mac has no lid. It would never go to sleep while One Eye Open is on."), "Install")
        case .outdated: ("Update the One Eye Open helper",
                         "This version comes with a newer background helper. macOS will ask for your password once.", "Update")
        case .current: ("Repair the One Eye Open helper",
                        "This installs the background helper again. macOS will ask for your password once.", "Repair")
        }
        let isNew = helperStatus == .missing
        guard alert(title, text, [button, "Not Now"]) == .alertFirstButtonReturn, run(Helper.install), isNew else { return }
        try? LoginItem.set(true)
        alert("One Eye Open is ready", "Look for the MacBook in the menu bar. Click it to pause or resume, right-click it for options.", ["OK"])
    }

    @objc private func uninstall() {
        guard alert("Uninstall One Eye Open?", "This removes the background helper. Your Mac will sleep normally again.",
                    ["Uninstall", "Cancel"]) == .alertFirstButtonReturn, run(Helper.uninstall) else { return }
        try? LoginItem.set(false)
        UserFiles.removeAll()
        alert("One Eye Open is uninstalled", "You can now move the app to the Trash.", ["Quit"])
        NSApp.terminate(nil)
    }

    /// true if it worked. Canceling the password prompt is not an error
    private func run(_ work: () throws -> String?) -> Bool {
        defer { helperStatus = Helper.status; mismatchSince = nil; refresh() }
        do {
            if let note = try work() { alert("Please note", note, ["OK"]) }
            return true
        } catch Helper.Failure.failed(let message) {
            alert("That didn't work", message, ["OK"])
        } catch {}
        return false
    }

    @discardableResult
    private func alert(_ title: String, _ text: String, _ buttons: [String]) -> NSApplication.ModalResponse {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        buttons.forEach { alert.addButton(withTitle: $0) }
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal()
    }
}

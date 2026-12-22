import Cocoa

// Proxy node addresses, one per line.
let nodesFile = NSString(string: "~/.config/claudeproxymenubar/nodes").expandingTildeInPath
let nodes = ((try? String(contentsOfFile: nodesFile, encoding: .utf8)) ?? "")
    .split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
    .filter { !$0.isEmpty }
let keyPath = NSString(string: "~/.ssh/claude-gate").expandingTildeInPath

func gate(_ node: String, _ verb: String) -> String {
    let p = Process(), out = Pipe()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
    p.arguments = ["-F", "/dev/null", "-i", keyPath, "-o", "IdentitiesOnly=yes",
                   "-o", "BatchMode=yes", "-o", "ConnectTimeout=5",
                   "-o", "StrictHostKeyChecking=yes", "killswitch@\(node)", verb]
    p.standardOutput = out
    p.standardError = FileHandle.nullDevice
    do { try p.run() } catch { return "error" }
    let data = out.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    let text = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    return text.isEmpty ? "unreachable" : text
}

final class App: NSObject, NSApplicationDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let detail = nodes.map { _ in NSMenuItem() }
    let queue = DispatchQueue(label: "gate")

    func applicationDidFinishLaunching(_ n: Notification) {
        let menu = NSMenu()
        detail.forEach { menu.addItem($0) }
        menu.addItem(.separator())
        for (title, sel) in [("Block Claude", #selector(block)), ("Allow Claude…", #selector(allow)),
                             ("Refresh", #selector(refresh))] {
            let m = NSMenuItem(title: title, action: sel, keyEquivalent: "")
            m.target = self
            menu.addItem(m)
        }
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        item.button?.title = "Claude …"
        Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in self.refresh() }
        refresh()
    }

    func run(_ verb: String) {
        queue.async {
            let states = nodes.map { gate($0, verb) }
            DispatchQueue.main.async { self.show(states) }
        }
    }

    // Shows only what both nodes report; anything else is a warning.
    func show(_ states: [String]) {
        if states.isEmpty { item.button?.title = "Claude ⚠️" }
        else if states.allSatisfy({ $0 == "blocked" }) { item.button?.title = "Claude ⛔" }
        else if states.allSatisfy({ $0 == "allowed" }) { item.button?.title = "Claude ✅" }
        else { item.button?.title = "Claude ⚠️" }
        for (i, s) in states.enumerated() { detail[i].title = "\(nodes[i]): \(s)" }
    }

    @objc func block() { item.button?.title = "Claude …"; run("deny") }
    @objc func refresh() { run("status") }
    @objc func allow() {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = "Allow Claude back through the proxy?"
        a.addButton(withTitle: "Cancel")
        a.addButton(withTitle: "Allow")
        if a.runModal() == .alertSecondButtonReturn { run("allow") }
    }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()

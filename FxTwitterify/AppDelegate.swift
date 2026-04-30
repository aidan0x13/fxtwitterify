import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let pasteboard = NSPasteboard.general
    private var statusItem: NSStatusItem?
    private var timer: Timer?
    private var lastChangeCount = NSPasteboard.general.changeCount
    private var isMonitoring = true

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBarItem()
        startMonitoring()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openStatusMenu()
        return true
    }

    private func setupMenuBarItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "link", accessibilityDescription: "FxTwitterify")
        item.button?.image?.isTemplate = true
        item.button?.toolTip = "FxTwitterify"

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Monitoring Clipboard", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Pause", action: #selector(toggleMonitoring), keyEquivalent: "p"))
        menu.addItem(NSMenuItem(title: "Start at Login", action: #selector(toggleStartAtLogin), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit FxTwitterify", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu

        statusItem = item
        updateMenuState()
    }

    private func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
    }

    private func checkClipboard() {
        guard isMonitoring, pasteboard.changeCount != lastChangeCount else { return }

        lastChangeCount = pasteboard.changeCount

        guard let clipboardText = pasteboard.string(forType: .string),
              let rewrittenText = rewriteTwitterLinks(in: clipboardText),
              rewrittenText != clipboardText else {
            return
        }

        pasteboard.clearContents()
        pasteboard.setString(rewrittenText, forType: .string)
        lastChangeCount = pasteboard.changeCount
    }

    private func rewriteTwitterLinks(in text: String) -> String? {
        let pattern = #"https?://(?:www\.)?(?:twitter\.com|x\.com)(?=/[^\s<>()]+)"#

        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }

        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let rewritten = regex.stringByReplacingMatches(
            in: text,
            options: [],
            range: range,
            withTemplate: "https://fxtwitter.com"
        )

        return rewritten == text ? nil : rewritten
    }

    @objc private func toggleMonitoring() {
        isMonitoring.toggle()
        lastChangeCount = pasteboard.changeCount
        updateMenuState()
    }

    @objc private func toggleStartAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSSound.beep()
        }

        updateMenuState()
    }

    private func updateMenuState() {
        guard let menu = statusItem?.menu else { return }

        menu.item(at: 0)?.title = isMonitoring ? "Monitoring Clipboard" : "Monitoring Paused"
        menu.item(at: 2)?.title = isMonitoring ? "Pause" : "Resume"
        menu.item(at: 3)?.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private func openStatusMenu() {
        statusItem?.button?.performClick(nil)
    }
}

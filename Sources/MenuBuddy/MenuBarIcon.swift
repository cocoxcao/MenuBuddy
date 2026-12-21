import AppKit

/// MenuBuddy's own icon in the menu bar: is it there, and how to put it back.
/// Two things can take it away: dragging it off the menu bar, and macOS's own list
/// (System Settings → Menu Bar → "Allow in the Menu Bar", macOS 26 and later). An app can undo the
/// first, but not the second, so then this opens that page.
final class MenuBarIcon: ObservableObject {
    static let shared = MenuBarIcon()

    @Published private(set) var showing = true
    /// macOS keeps the icon out: only the switch in System Settings brings it back.
    @Published private(set) var blocked = false

    /// Set by the app delegate.
    var item: () -> NSStatusItem? = { nil }
    var showAgain: () -> Void = {}

    private var checks = 0

    func refresh() {
        let now = Self.isShowing(item())
        if now != showing { showing = now }
        if now && blocked { blocked = false }
    }

    /// Shows the icon again near the clock. If macOS still keeps it out, opens the page with its switch.
    func putBack() {
        blocked = false
        showAgain()
        checks += 1
        let check = checks
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            guard let self, check == self.checks else { return }
            self.refresh()
            guard !self.showing else { return }
            self.blocked = true
            Self.openSystemSettings()
        }
    }

    static func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.ControlCenter-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    /// True when the icon has a real place on a screen's menu bar. An icon that macOS keeps out still says
    /// it is visible, but its window is 0 high at the bottom left (seen on macOS 27, 2026-12-20).
    static func isShowing(_ item: NSStatusItem?) -> Bool {
        guard let item, item.isVisible, let window = item.button?.window, window.isVisible,
              window.frame.height > 1 else { return false }
        // The band goes above the screen too: a menu bar that hides by itself waits there.
        return NSScreen.screens.contains { screen in
            let bar = NSRect(x: screen.frame.minX, y: screen.frame.maxY - 60, width: screen.frame.width, height: 120)
            return bar.intersects(window.frame)
        }
    }

    /// One line for the log: what macOS says about the icon.
    static func describe(_ item: NSStatusItem?) -> String {
        let window = item?.button?.window
        return "visible=\(item?.isVisible ?? false) window=\(window?.isVisible ?? false) "
            + "occluded=\(!(window?.occlusionState.contains(.visible) ?? false)) "
            + "frame=\(window.map { NSStringFromRect($0.frame) } ?? "none") screen=\(window?.screen != nil)"
    }
}

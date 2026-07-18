import AppKit

/// Keeps Horology alive as a menu-bar app after its window is closed.
///
/// Closing the main window must NOT quit the app — the menu-bar clock and the
/// one-tap Focus block stay available. When the last window closes we drop the
/// Dock icon and become a `.accessory` (menu-bar-only) app; reopening the
/// window via the dropdown restores the regular presentation.
final class AppDelegate: NSObject, NSApplicationDelegate {

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowWillClose(_:)),
            name: NSWindow.willCloseNotification,
            object: nil
        )
    }

    /// Clicking the Dock icon (while regular) reopens the main window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { showMainWindow() }
        return true
    }

    /// Bring the app back to a normal, Dock-visible window. Called from the
    /// menu-bar "Open Horology" action before it opens the window scene.
    func showMainWindow() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
    }

    @objc private func windowWillClose(_ note: Notification) {
        // Ignore panels/popovers; only react to the real content window.
        guard let window = note.object as? NSWindow, window.isStandardWindow else { return }
        // After this window closes, if none remain, become a menu-bar app.
        DispatchQueue.main.async {
            let hasStandardWindow = NSApp.windows.contains { $0.isStandardWindow && $0.isVisible }
            if !hasStandardWindow {
                NSApp.setActivationPolicy(.accessory)
            }
        }
    }
}

private extension NSWindow {
    /// A "real" app window (has a title bar / close button), as opposed to the
    /// menu-bar `NSStatusBarWindow`, popovers, or tooltip panels.
    var isStandardWindow: Bool {
        styleMask.contains(.titled) && !(self is NSPanel)
    }
}

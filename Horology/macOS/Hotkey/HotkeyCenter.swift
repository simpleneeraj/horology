import AppKit
import Carbon.HIToolbox

/// The global ⌘⇧J "join meeting" hotkey.
///
/// Why the ancient Carbon API? It is still the only sanctioned way to get
/// a true global hotkey that (a) works while other apps are frontmost,
/// (b) needs NO accessibility/input-monitoring permission, and (c) is
/// sandbox-safe. `NSEvent.addGlobalMonitor` fails (b) and can't consume
/// the keystroke; third-party wrappers would break our zero-dependency
/// rule. ~60 lines, wrapped once, never touched again.
@MainActor
final class HotkeyCenter {

    static let shared = HotkeyCenter()

    /// What ⌘⇧J does (set once at app start).
    var onJoinHotkey: (() -> Void)?

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?

    private init() {}

    func register() {
        guard hotKeyRef == nil else { return }

        // 1. Tell Carbon which events we want: hot-key presses.
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        // 2. Install a C-function callback. C callbacks can't capture Swift
        //    state, so we smuggle `self` through the userData pointer.
        InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, _, userData in
                guard let userData else { return noErr }
                let center = Unmanaged<HotkeyCenter>
                    .fromOpaque(userData)
                    .takeUnretainedValue()
                // Carbon delivers on the main thread.
                MainActor.assumeIsolated {
                    center.onJoinHotkey?()
                }
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &handlerRef
        )

        // 3. Register ⌘⇧J. "HORL"/1 identifies it if we add more later.
        let hotKeyID = EventHotKeyID(signature: fourCharCode("HORL"), id: 1)
        RegisterEventHotKey(
            UInt32(kVK_ANSI_J),
            UInt32(cmdKey | shiftKey),
            hotKeyID,
            GetEventDispatcherTarget(),
            0,
            &hotKeyRef
        )
    }

    private func fourCharCode(_ string: String) -> OSType {
        string.utf8.reduce(0) { ($0 << 8) + OSType($1) }
    }
}

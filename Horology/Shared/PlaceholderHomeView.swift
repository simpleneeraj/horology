import SwiftUI
import DesignSystem
import TimeKit
import FocusKit
import StreakKit

/// A temporary home screen shown while the real features are being built.
///
/// This file lives in `Horology/Shared` because BOTH the iPhone app and the
/// Mac app compile everything in that folder — write a view once, run it on
/// both platforms. (It will be replaced by the real design-system screens.)
struct PlaceholderHomeView: View {
    var body: some View {
        // For now the "home screen" is the design-system gallery, which
        // doubles as the Checkpoint 4 demo. Real tabs replace this soon.
        DesignGalleryView()
    }
}

#Preview {
    PlaceholderHomeView()
}

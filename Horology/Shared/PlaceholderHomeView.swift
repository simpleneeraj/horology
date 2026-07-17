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
        VStack(spacing: 12) {
            Image(systemName: "clock")
                .imageScale(.large)
            Text("Horology")
                .font(.largeTitle.weight(.semibold))
            Text("Your whole day, one clock.")
                .foregroundStyle(.secondary)
            // Proves the Core package modules are linked; removed in CP4.
            Text("Core v\(DesignSystem.version).\(TimeKit.version)\(FocusKit.version)\(StreakKit.version)")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding()
    }
}

#Preview {
    PlaceholderHomeView()
}

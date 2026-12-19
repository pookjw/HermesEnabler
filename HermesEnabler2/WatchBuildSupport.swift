import SwiftUI
import Darwin
import Foundation

enum WatchBuildSupport {
    // watchOS 27.0 through 27.3 beta 1. Keep in sync with HermesCompanion.
    static let supportedBuilds: Set<String> = [
        "24R5289n", "24R5305g", "24R5305k", "24R5315i", "24R5325h",
        "24R5347a", "24R5353a", "24R5358a", "24R5360a",
        "24R359", "24R363", "24R364", "24R365",
        "24S5086l", "24S5091f", "24S5101f", "24S5112a",
        "24S116", "24S118", "24S132", "24S5284h"
    ]

    static var currentBuild: String {
        var size = 0
        guard sysctlbyname("kern.osversion", nil, &size, nil, 0) == 0, size > 0 else {
            return "Unknown"
        }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("kern.osversion", &buffer, &size, nil, 0) == 0 else {
            return "Unknown"
        }
        return String(cString: buffer)
    }

    static var isCurrentBuildSupported: Bool {
        supportedBuilds.contains(currentBuild)
    }
}

struct UnsupportedWatchOSView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "applewatch")
                .font(.system(size: 40))
            Text("Unsupported watchOS Build")
                .font(.headline)
            Text("Check HermesEnabler on your paired iPhone for options for this watchOS version.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Text(WatchBuildSupport.currentBuild)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

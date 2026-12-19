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

struct ContinueOnPhoneView: View {
    @ObservedObject private var manager = WatchConnectivityManager.shared

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { timeline in
            ScrollView {
                VStack(spacing: 10) {
                    Image(systemName: "iphone").font(.largeTitle)
                    if let result = manager.faceSyncStatus,
                       abs(timeline.date.timeIntervalSince(result.date)) < 300 {
                        switch result.status {
                        case "ready":
                            Text("Ready to Sync").font(.headline)
                            Text("Open HermesEnabler on your iPhone to add or remove Hermès faces.")
                        case "unavailable":
                            Text("Sync Unavailable").font(.headline)
                            Text("Open HermesEnabler on your iPhone to check the details and try again.")
                        default:
                            Text("Checking Compatibility").font(.headline)
                            Text("Keep HermesEnabler open on your iPhone.")
                        }
                    } else {
                        Text("Continue on iPhone").font(.headline)
                        Text("Open HermesEnabler on your iPhone to see if you can sync Hermès faces.")
                    }
                }
                .font(.footnote)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            }
        }
    }
}

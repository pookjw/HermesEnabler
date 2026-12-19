import Foundation

enum WatchBuildSupport {
    // watchOS 27.0 through 27.3 beta 1. Keep in sync with HermesEnabler2.
    static let supportedBuilds: Set<String> = [
        "24R5289n", "24R5305g", "24R5305k", "24R5315i", "24R5325h",
        "24R5347a", "24R5353a", "24R5358a", "24R5360a",
        "24R359", "24R363", "24R364", "24R365",
        "24S5086l", "24S5091f", "24S5101f", "24S5112a",
        "24S116", "24S118", "24S132", "24S5284h"
    ]

    static func isSupported(_ buildVersion: String) -> Bool {
        supportedBuilds.contains(buildVersion)
    }
}

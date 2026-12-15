import Foundation

// MARK: - API Response Models

struct WatchPingResponse: Codable, Sendable {
    let ok: Bool
    let protocolVersion: Int
    let watchId: String
    let deviceName: String
    let model: String
    let hardwareIdentifier: String
    let systemVersion: String
    let build: String
    let requiresAuth: Bool
}

struct WatchDeviceInfo: Codable, Sendable, Equatable {
    let ok: Bool
    let protocolVersion: Int
    let watchId: String
    let deviceName: String
    let model: String
    let localizedModel: String
    let systemName: String
    let systemVersion: String
    let hardwareIdentifier: String
    let build: String
    let hasInitialBackup: Bool
    let backupCount: Int
    let mobileGestaltPath: String
    let supportsLargerUltraFaceLayout: Bool
    let inPlaceWrite: Bool
    let class2ParentEnabled: Bool
    let appGroupId: String
    let requiresAuth: Bool
    let ipAddresses: [String]
}

struct WatchTweaksValues: Codable, Sendable, Equatable {
    var hermes: Bool = false
    var ultraFaces: Bool = false
    var ultraFaceClass: Int = 0
    var aod: Bool = false
    var aodSeconds: Bool = false
    var aodVibrancy: Bool = false
    var periodicALSUpdates: Bool = false
    var actionButton: Bool = false
    var doubleTap: Bool = false
    var watchKeyboard: Bool = false
    var rotateToWake: Bool = false
    var raiseToSpeak: Bool = false
    var alwaysListening: Bool = false
    var watchSpeakerPlayback: Bool = false
    var depth: Bool = false
    var absoluteAltimeter: Bool = false
    var alwaysOnCompass: Bool = false
    var compassOrienteering: Bool = false
    var continuousHeartRate: Bool = false
    var environmentalDosimetry: Bool = false
    var batteryInformation: Bool = false
    var swimmingWorkouts: Bool = false
    var appleIntelligence: Bool = false
    var onDeviceSiri: Bool = false
    var audioIntelligence: Bool = false
    var regionCode: String = ""
    var salesRegion: String = ""
    var screenWidth: Int = 0
    var screenHeight: Int = 0
    var resolutionOverridden: Bool = false
}

struct WatchTweaksResponse: Codable, Sendable, Equatable {
    let ok: Bool
    let hasInitialBackup: Bool
    let supportsLargerUltraFaceLayout: Bool
    let watchSpeakerPlaybackAvailable: Bool
    let values: WatchTweaksValues
    let applied: [String]?
    let errors: [String: String]?
    let error: String?
}

struct WatchBackupEntry: Codable, Identifiable, Sendable, Equatable, Hashable {
    let id: String
    let kind: String
    let isInitial: Bool
    let date: TimeInterval
    let size: Int64
    let sha256: String

    var createdDate: Date {
        Date(timeIntervalSince1970: date)
    }

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

struct WatchBackupsListResponse: Codable, Sendable {
    let ok: Bool
    let hasInitialBackup: Bool
    let backups: [WatchBackupEntry]
}

struct AccessibleRoot: Codable, Identifiable, Sendable, Equatable, Hashable {
    let id: String
    let name: String
    let path: String
    let category: String
    let accessible: Bool
    let writable: Bool
    let description: String
}

struct AccessibleRootsResponse: Codable, Sendable {
    let ok: Bool
    let roots: [AccessibleRoot]
}

struct RemoteFileEntry: Codable, Identifiable, Sendable, Equatable, Hashable {
    let name: String
    let path: String
    let isDirectory: Bool
    let isSymlink: Bool
    let symlinkTarget: String
    let size: Int64
    let modifiedAt: TimeInterval
    let readable: Bool
    let writable: Bool
    let permissions: String

    var id: String { path }

    var modifiedDate: Date {
        Date(timeIntervalSince1970: modifiedAt)
    }

    var formattedSize: String {
        isDirectory ? "—" : ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

struct DirectoryListResponse: Codable, Sendable {
    let ok: Bool
    let path: String
    let entries: [RemoteFileEntry]
}

struct RemoteFileContent: Sendable {
    let path: String
    let data: Data
    let originalFormat: String
    let sha256: String
    let originalSize: Int64
}

struct WatchLogResponse: Codable, Sendable {
    let ok: Bool
    let path: String
    let content: String
}

struct SimpleOKResponse: Codable, Sendable {
    let ok: Bool
    let message: String?
    let error: String?
    let id: String?
}

// MARK: - Local Multi-Watch & Archive Persistence Models

struct LocalBackupRecord: Codable, Identifiable, Sendable, Equatable, Hashable {
    let id: String
    let watchId: String
    let remoteBackupId: String
    let kind: String
    let fileName: String
    let savedAt: Date
    let originalDate: Date
    let size: Int64
    let sha256: String
    let watchBuild: String
    let hardwareIdentifier: String

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

struct SavedWatchProfile: Codable, Identifiable, Sendable, Equatable {
    let id: String // persistent watchId UUID
    var nickname: String
    var deviceName: String
    var hardwareIdentifier: String
    var systemVersion: String
    var build: String
    var lastHost: String
    var lastPort: UInt16
    var pairingPIN: String
    var isManual: Bool
    var lastSeen: Date

    var displayName: String {
        let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? deviceName : trimmed
    }
}

// MARK: - Preset & Metadata Catalogs

struct TweakPreset: Identifiable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let keys: [String]
}

struct ResolutionOption: Identifiable, Sendable, Hashable {
    let title: String
    let width: Int
    let height: Int
    var id: String { "\(width)x\(height)" }
}

struct RegionOption: Identifiable, Sendable, Hashable {
    let title: String
    let regionCode: String
    let salesSuffix: String
    var id: String { regionCode }
}

enum HermesCatalog {
    static let presets: [TweakPreset] = [
        TweakPreset(
            id: "hermes_edition",
            title: "Hermès Edition",
            subtitle: "Unlock Hermès Watch Faces (DeviceBrand = 1)",
            icon: "crown",
            keys: ["hermes"]
        ),
        TweakPreset(
            id: "ultra_experience",
            title: "Ultra Experience",
            subtitle: "Ultra Faces, Action Button, Depth, Altimeter & Compass",
            icon: "mountain.2",
            keys: ["ultraFaces", "actionButton", "depth", "absoluteAltimeter", "alwaysOnCompass", "compassOrienteering"]
        ),
        TweakPreset(
            id: "full_aod",
            title: "Full Always-On Display",
            subtitle: "Always-On Display, 1 Hz Seconds Flipbook & AOD Vibrancy",
            icon: "sun.max",
            keys: ["aod", "aodSeconds", "aodVibrancy"]
        ),
        TweakPreset(
            id: "smart_controls",
            title: "Smart Controls & Voice",
            subtitle: "Double Tap, On-Screen Keyboard, Raise to Speak & Wake",
            icon: "hand.tap",
            keys: ["doubleTap", "watchKeyboard", "raiseToSpeak", "alwaysListening", "rotateToWake"]
        ),
        TweakPreset(
            id: "intelligence_suite",
            title: "Siri & Intelligence",
            subtitle: "Apple Intelligence / Siri AI & On-Device Siri flags",
            icon: "sparkles",
            keys: ["appleIntelligence", "onDeviceSiri"]
        )
    ]

    static let resolutionPresets: [ResolutionOption] = [
        ResolutionOption(title: "SE · 40 mm", width: 324, height: 394),
        ResolutionOption(title: "SE · 44 mm", width: 368, height: 448),
        ResolutionOption(title: "S7–S9 · 41 mm", width: 352, height: 430),
        ResolutionOption(title: "S7–S9 · 45 mm", width: 396, height: 484),
        ResolutionOption(title: "S10–S12 · 42 mm", width: 374, height: 446),
        ResolutionOption(title: "S10–S12 · 46 mm", width: 416, height: 496)
    ]

    static let regionOptions: [RegionOption] = [
        RegionOption(title: "United States", regionCode: "LL", salesSuffix: "LL/A"),
        RegionOption(title: "Hong Kong", regionCode: "ZA", salesSuffix: "ZA/A"),
        RegionOption(title: "Japan", regionCode: "J", salesSuffix: "J/A"),
        RegionOption(title: "China (Mainland)", regionCode: "CH", salesSuffix: "CH/A"),
        RegionOption(title: "Taiwan", regionCode: "TA", salesSuffix: "TA/A"),
        RegionOption(title: "United Kingdom", regionCode: "B", salesSuffix: "B/A"),
        RegionOption(title: "Canada", regionCode: "C", salesSuffix: "C/A")
    ]

    /// Known MobileGestalt obfuscated key hashes for human-readable annotations in the plist editor.
    static let knownMobileGestaltKeys: [String: String] = [
        "fuKL2rMywRgQF1wowOA/cg": "DeviceBrand (Hermès)",
        "fdh+s6j3VijuyrK7xLjd7g": "main-screen-class (Ultra Faces)",
        "2OOJf1VhaM7NxfRok3HbWQ": "DeviceSupportsAlwaysOnDisplay",
        "j8/Omm6s1lsmTDFsXjsBfA": "DeviceSupportsAlwaysOnTime",
        "aoJSd/MXk7M40NgXTM6x+g": "DeviceSupportsAlwaysOnDisplayFlipbook (1 Hz)",
        "FBw/2WrPE2supEKosxxoTw": "WatchAppButtonCapability (Action Button)",
        "l1CWke97nbaAcWDqA6T5LA": "DeviceSupportsElton (Double Tap)",
        "MQJ1mlVrhOwaUUVJehJSVA": "WatchKeyboardCapability",
        "ykpu7qyhqFweVMKtxNylWA": "DeviceSupportsAODVibrancy",
        "SaW+DA+cbiqDHrex8MTABA": "DeviceSupportsEnvironmentalDosimetry (Noise)",
        "Ijs+pw5tRyxqSy5kfgZNuQ": "DeviceSupportsAbsoluteDepth",
        "PFnuFyqMMnGUQQnTqS5byg": "DeviceSupportsAbsoluteAltimeter",
        "aCQx2Qq/TChnNAq1rr6Egw": "DeviceSupportsAlwaysOnCompass",
        "Leuy56dCZmAMYoVCQGTfPA": "DeviceSupportsPeriodicALSUpdates",
        "4D8XW4YwJI7QvyPhv1TEdw": "DeviceSupportsRaiseToSpeak",
        "W2RPjaqovtsgiRB6ScePGA": "DeviceSupportsContinuousHeartRate",
        "GPIs61LYNpcwZqwlFr7bbg": "DeviceSupportsCompassOrienteering",
        "Kao6GNYdAy5hwXblxeGYJQ": "DeviceSupportsBatteryInformation",
        "U+73bmG4kBGj6kpreQXUTQ": "DeviceSupportsAlwaysListening",
        "nmOy2K5HzAAs2QNAi8wR+Q": "SupportsRotateToWake",
        "cRjPy4Ef+KZwJ+nfPeBV5Q": "DeviceSupportsSwimmingWorkouts",
        "rJl1HTk57uav5OTZZAyc6g": "DeviceSupportsWatchSpeakerPlayback",
        "A62OafQ85EJAiiqKn4agtg": "Apple Intelligence / Siri AI",
        "K/R1GfGfCkXvEhaPS2Vrng": "On-Device Siri",
        "rb2tKZxlj0Gm2tBmUQSLqQ": "Audio Intelligence",
        "h63QSdBCiT/z0WU6rdQv6Q": "RegionCode",
        "zHeENZu+wbg7PUprwNwBWg": "Sales Region Suffix (RegionInfo)",
        "yK+xavymRGZ3xWc1tb8XDg": "Legacy Sales Region Suffix",
        "g7YQ1Djxh4YiKlEeaoGhzg": "Reported Screen Width (px)",
        "OjzOua0LkOegX7pQdgMksw": "Reported Screen Height (px)"
    ]
}

import Foundation
import CryptoKit
import Observation

@Observable
@MainActor
final class ManagedWatch: Identifiable {
    let id: String
    var profile: SavedWatchProfile
    var isOnline: Bool
    var isBonjourDiscovered: Bool
    var host: String
    var port: UInt16
    var requiresAuth: Bool
    var needsAuthentication: Bool = false
    var isLoading: Bool = false
    var statusMessage: String = ""
    var lastError: String?

    var deviceInfo: WatchDeviceInfo?
    var tweaks: WatchTweaksResponse?
    var remoteBackups: [WatchBackupEntry] = []
    var localBackups: [LocalBackupRecord] = []
    var accessibleRoots: [AccessibleRoot] = []

    init(profile: SavedWatchProfile, isOnline: Bool, isBonjourDiscovered: Bool, requiresAuth: Bool) {
        self.id = profile.id
        self.profile = profile
        self.isOnline = isOnline
        self.isBonjourDiscovered = isBonjourDiscovered
        self.host = profile.lastHost
        self.port = profile.lastPort
        self.requiresAuth = requiresAuth
    }

    var displayName: String { profile.displayName }
    var hardwareIdentifier: String { deviceInfo?.hardwareIdentifier ?? profile.hardwareIdentifier }
    var systemVersion: String { deviceInfo?.systemVersion ?? profile.systemVersion }
    var build: String { deviceInfo?.build ?? profile.build }
    var hasInitialBackup: Bool { deviceInfo?.hasInitialBackup ?? tweaks?.hasInitialBackup ?? false }
}

@Observable
@MainActor
final class WatchStore {
    let api = WatchAPIClient()
    private let discovery = WatchDiscoveryService()

    var watches: [ManagedWatch] = []
    var selectedWatchID: String?
    var discoveryStatus = "Initializing…"
    var globalError: String?

    var selectedWatch: ManagedWatch? {
        watches.first(where: { $0.id == selectedWatchID })
    }

    var onlineWatches: [ManagedWatch] {
        watches.filter { $0.isOnline }
            .sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    var offlineWatches: [ManagedWatch] {
        watches.filter { !$0.isOnline }
            .sorted { $0.profile.lastSeen > $1.profile.lastSeen }
    }

    // MARK: - Storage Directories

    private var appSupportDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("HermesMac", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }

    private var profilesURL: URL {
        appSupportDirectory.appendingPathComponent("watches.json")
    }

    private func localBackupsDirectory(for watchID: String) -> URL {
        let safeID = watchID.replacingOccurrences(of: "/", with: "_")
        let dir = appSupportDirectory
            .appendingPathComponent("Backups", isDirectory: true)
            .appendingPathComponent(safeID, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func localBackupsIndexURL(for watchID: String) -> URL {
        localBackupsDirectory(for: watchID).appendingPathComponent("index.json")
    }

    // MARK: - Lifecycle

    init() {
        loadSavedProfiles()
        discovery.onStatusChange = { [weak self] status in
            self?.discoveryStatus = status
        }
        discovery.onUpdate = { [weak self] endpoints in
            self?.handleDiscoveredEndpoints(endpoints)
        }
        discovery.start()
    }

    func restartDiscovery() {
        discovery.restart()
    }

    // MARK: - Discovery & Manual Connection

    private func handleDiscoveredEndpoints(_ endpoints: [DiscoveredWatchEndpoint]) {
        let discoveredIDs = Set(endpoints.map(\.id))

        for endpoint in endpoints {
            if let existing = watches.first(where: { $0.id == endpoint.id }) {
                let becameOnline = !existing.isOnline || existing.host != endpoint.host || existing.port != endpoint.port
                existing.isOnline = true
                existing.isBonjourDiscovered = true
                existing.host = endpoint.host
                existing.port = endpoint.port
                existing.requiresAuth = endpoint.requiresAuth
                existing.profile.deviceName = endpoint.bonjourName
                existing.profile.lastHost = endpoint.host
                existing.profile.lastPort = endpoint.port
                if !endpoint.hardwareIdentifier.isEmpty {
                    existing.profile.hardwareIdentifier = endpoint.hardwareIdentifier
                }
                if !endpoint.systemVersion.isEmpty {
                    existing.profile.systemVersion = endpoint.systemVersion
                }
                if !endpoint.build.isEmpty {
                    existing.profile.build = endpoint.build
                }
                existing.profile.lastSeen = Date()
                if becameOnline {
                    Task { await self.refreshWatch(existing) }
                }
            } else {
                let profile = SavedWatchProfile(
                    id: endpoint.id,
                    nickname: "",
                    deviceName: endpoint.bonjourName,
                    hardwareIdentifier: endpoint.hardwareIdentifier,
                    systemVersion: endpoint.systemVersion,
                    build: endpoint.build,
                    lastHost: endpoint.host,
                    lastPort: endpoint.port,
                    pairingPIN: "",
                    isManual: false,
                    lastSeen: Date()
                )
                let managed = ManagedWatch(
                    profile: profile,
                    isOnline: true,
                    isBonjourDiscovered: true,
                    requiresAuth: endpoint.requiresAuth
                )
                managed.localBackups = loadLocalBackups(for: profile.id)
                watches.append(managed)
                if selectedWatchID == nil {
                    selectedWatchID = managed.id
                }
                Task { await self.refreshWatch(managed) }
            }
        }

        for watch in watches where watch.isBonjourDiscovered && !discoveredIDs.contains(watch.id) {
            watch.isOnline = false
            watch.isBonjourDiscovered = false
        }

        saveProfiles()
    }

    func addManualWatch(host: String, port: UInt16, pin: String) async throws -> ManagedWatch {
        let trimmedHost = host.trimmingCharacters(in: .whitespacesAndNewlines)
        let ping = try await api.ping(host: trimmedHost, port: port)

        if let existing = watches.first(where: { $0.id == ping.watchId }) {
            existing.host = trimmedHost
            existing.port = port
            existing.isOnline = true
            existing.requiresAuth = ping.requiresAuth
            existing.profile.lastHost = trimmedHost
            existing.profile.lastPort = port
            existing.profile.deviceName = ping.deviceName
            existing.profile.hardwareIdentifier = ping.hardwareIdentifier
            existing.profile.systemVersion = ping.systemVersion
            existing.profile.build = ping.build
            existing.profile.isManual = true
            existing.profile.lastSeen = Date()
            if !pin.isEmpty {
                existing.profile.pairingPIN = pin
            }
            saveProfiles()
            selectedWatchID = existing.id
            await refreshWatch(existing)
            return existing
        }

        let profile = SavedWatchProfile(
            id: ping.watchId,
            nickname: "",
            deviceName: ping.deviceName,
            hardwareIdentifier: ping.hardwareIdentifier,
            systemVersion: ping.systemVersion,
            build: ping.build,
            lastHost: trimmedHost,
            lastPort: port,
            pairingPIN: pin,
            isManual: true,
            lastSeen: Date()
        )
        let managed = ManagedWatch(
            profile: profile,
            isOnline: true,
            isBonjourDiscovered: false,
            requiresAuth: ping.requiresAuth
        )
        managed.localBackups = loadLocalBackups(for: profile.id)
        watches.append(managed)
        saveProfiles()
        selectedWatchID = managed.id
        await refreshWatch(managed)
        return managed
    }

    func updateNickname(for watch: ManagedWatch, nickname: String) {
        watch.profile.nickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        saveProfiles()
    }

    func updatePIN(for watch: ManagedWatch, pin: String) async {
        watch.profile.pairingPIN = pin.trimmingCharacters(in: .whitespacesAndNewlines)
        watch.needsAuthentication = false
        saveProfiles()
        await refreshWatch(watch)
    }

    func forgetWatch(_ watch: ManagedWatch) {
        watches.removeAll { $0.id == watch.id }
        if selectedWatchID == watch.id {
            selectedWatchID = watches.first?.id
        }
        saveProfiles()
    }

    // MARK: - Refreshing Watch State

    func refreshWatch(_ watch: ManagedWatch) async {
        guard !watch.host.isEmpty, watch.port > 0 else { return }
        watch.isLoading = true
        watch.lastError = nil
        defer { watch.isLoading = false }

        do {
            let ping = try await api.ping(host: watch.host, port: watch.port)
            watch.isOnline = true
            watch.requiresAuth = ping.requiresAuth
            watch.profile.lastSeen = Date()

            let pin = watch.profile.pairingPIN
            if ping.requiresAuth && pin.isEmpty {
                watch.needsAuthentication = true
                watch.statusMessage = "Enter Pairing PIN shown on Watch"
                return
            }

            async let infoTask = api.fetchInfo(host: watch.host, port: watch.port, pin: pin)
            async let tweaksTask = api.fetchTweaks(host: watch.host, port: watch.port, pin: pin)
            async let backupsTask = api.listBackups(host: watch.host, port: watch.port, pin: pin)
            async let rootsTask = api.fetchAccessibleRoots(host: watch.host, port: watch.port, pin: pin)

            let (info, tweaks, backups, roots) = try await (infoTask, tweaksTask, backupsTask, rootsTask)
            watch.needsAuthentication = false
            watch.deviceInfo = info
            watch.tweaks = tweaks
            watch.remoteBackups = backups.backups
            watch.accessibleRoots = roots
            watch.profile.deviceName = info.deviceName
            watch.profile.hardwareIdentifier = info.hardwareIdentifier
            watch.profile.systemVersion = info.systemVersion
            watch.profile.build = info.build
            watch.profile.lastSeen = Date()
            watch.statusMessage = "Connected"
            watch.localBackups = loadLocalBackups(for: watch.id)
            saveProfiles()
        } catch WatchAPIError.unauthorized {
            watch.isOnline = true
            watch.needsAuthentication = true
            watch.lastError = WatchAPIError.unauthorized.localizedDescription
            watch.statusMessage = "Authentication required"
        } catch {
            watch.lastError = error.localizedDescription
            watch.statusMessage = "Connection failed"
            if !watch.isBonjourDiscovered {
                watch.isOnline = false
            }
        }
    }

    // MARK: - Tweaks & Presets

    func applyTweak(on watch: ManagedWatch, key: String, value: Any) async {
        watch.isLoading = true
        watch.lastError = nil
        defer { watch.isLoading = false }
        do {
            let updated = try await api.applyTweak(
                host: watch.host, port: watch.port, pin: watch.profile.pairingPIN,
                key: key, value: value
            )
            watch.tweaks = updated
            watch.statusMessage = "Updated \(key). Respring or restart Watch to apply."
            if let backups = try? await api.listBackups(host: watch.host, port: watch.port, pin: watch.profile.pairingPIN) {
                watch.remoteBackups = backups.backups
            }
        } catch {
            watch.lastError = error.localizedDescription
        }
    }

    func applyScreenResolution(on watch: ManagedWatch, width: Int, height: Int) async {
        watch.isLoading = true
        watch.lastError = nil
        defer { watch.isLoading = false }
        do {
            let updated = try await api.applyTweaksBatch(
                host: watch.host, port: watch.port, pin: watch.profile.pairingPIN,
                changes: ["screenWidth": width, "screenHeight": height]
            )
            watch.tweaks = updated
            watch.statusMessage = width == 0
                ? "Restored original screen resolution. Restart Watch."
                : "Screen resolution set to \(width) × \(height). Restart Watch."
        } catch {
            watch.lastError = error.localizedDescription
        }
    }

    func applyPreset(on watch: ManagedWatch, preset: TweakPreset) async {
        watch.isLoading = true
        watch.lastError = nil
        defer { watch.isLoading = false }
        do {
            let updated = try await api.applyPreset(
                host: watch.host, port: watch.port, pin: watch.profile.pairingPIN,
                presetId: preset.id
            )
            watch.tweaks = updated
            watch.statusMessage = "Applied preset \"\(preset.title)\". Respring Watch to reload."
            if let backups = try? await api.listBackups(host: watch.host, port: watch.port, pin: watch.profile.pairingPIN) {
                watch.remoteBackups = backups.backups
            }
        } catch {
            watch.lastError = error.localizedDescription
        }
    }

    func respring(_ watch: ManagedWatch) async {
        watch.lastError = nil
        do {
            let resp = try await api.respring(host: watch.host, port: watch.port, pin: watch.profile.pairingPIN)
            watch.statusMessage = resp.message ?? "Respring triggered."
        } catch {
            watch.lastError = error.localizedDescription
        }
    }

    // MARK: - Watch & Local Mac Backups

    func createBackup(on watch: ManagedWatch, initial: Bool) async {
        watch.isLoading = true
        watch.lastError = nil
        defer { watch.isLoading = false }
        do {
            let resp = try await api.createBackup(host: watch.host, port: watch.port, pin: watch.profile.pairingPIN, initial: initial)
            await refreshWatch(watch)
            if let createdID = resp.id,
               let entry = watch.remoteBackups.first(where: { $0.id == createdID }) {
                try? await archiveBackupToMac(entry, from: watch)
            }
            watch.statusMessage = initial ? "Initial backup created & archived to Mac." : "Manual backup created & archived to Mac."
        } catch {
            watch.lastError = error.localizedDescription
        }
    }

    func restoreBackup(_ backup: WatchBackupEntry, on watch: ManagedWatch) async {
        watch.isLoading = true
        watch.lastError = nil
        defer { watch.isLoading = false }
        do {
            let resp = try await api.restoreBackup(host: watch.host, port: watch.port, pin: watch.profile.pairingPIN, id: backup.id)
            await refreshWatch(watch)
            watch.statusMessage = resp.message ?? "Backup restored. Restart the Watch."
        } catch {
            watch.lastError = error.localizedDescription
        }
    }

    func deleteRemoteBackup(_ backup: WatchBackupEntry, on watch: ManagedWatch) async {
        watch.isLoading = true
        watch.lastError = nil
        defer { watch.isLoading = false }
        do {
            _ = try await api.deleteBackup(host: watch.host, port: watch.port, pin: watch.profile.pairingPIN, id: backup.id)
            await refreshWatch(watch)
            watch.statusMessage = "Deleted backup \(backup.id) from Watch."
        } catch {
            watch.lastError = error.localizedDescription
        }
    }

    func archiveBackupToMac(_ backup: WatchBackupEntry, from watch: ManagedWatch) async throws {
        let data = try await api.downloadBackup(host: watch.host, port: watch.port, pin: watch.profile.pairingPIN, id: backup.id)
        try saveLocalBackupData(
            data,
            for: watch,
            remoteBackupId: backup.id,
            kind: backup.kind,
            originalDate: backup.createdDate
        )
    }

    func syncAllBackupsToMac(from watch: ManagedWatch) async {
        watch.isLoading = true
        watch.lastError = nil
        defer { watch.isLoading = false }
        let existingHashes = Set(watch.localBackups.map(\.sha256))
        var pulled = 0
        for backup in watch.remoteBackups {
            if !backup.sha256.isEmpty && existingHashes.contains(backup.sha256) {
                continue
            }
            do {
                try await archiveBackupToMac(backup, from: watch)
                pulled += 1
            } catch {
                watch.lastError = error.localizedDescription
            }
        }
        watch.statusMessage = pulled == 0 ? "Mac backup archive is already up to date." : "Archived \(pulled) backup(s) to Mac."
    }

    func importBackupFileToMacAndWatch(url: URL, watch: ManagedWatch, pushToWatch: Bool) async throws {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)

        // Validate plist has CacheExtra & CacheData
        let plist = try PropertyListSerialization.propertyList(from: data, options: [], format: nil)
        guard let dict = plist as? [String: Any],
              dict["CacheExtra"] is [String: Any],
              dict["CacheData"] is Data else {
            throw WatchAPIError.httpError(422, "Selected file is not a valid MobileGestalt backup plist.")
        }

        try saveLocalBackupData(
            data,
            for: watch,
            remoteBackupId: "imported-\(url.deletingPathExtension().lastPathComponent)",
            kind: "Imported",
            originalDate: Date()
        )

        if pushToWatch && watch.isOnline {
            _ = try await api.importBackup(host: watch.host, port: watch.port, pin: watch.profile.pairingPIN, data: data)
            await refreshWatch(watch)
            watch.statusMessage = "Imported backup to Mac and pushed to Watch."
        } else {
            watch.statusMessage = "Imported backup to local Mac archive."
        }
    }

    func pushLocalBackupToWatch(_ record: LocalBackupRecord, watch: ManagedWatch) async throws {
        let data = try localBackupData(for: record)
        _ = try await api.importBackup(host: watch.host, port: watch.port, pin: watch.profile.pairingPIN, data: data)
        await refreshWatch(watch)
        watch.statusMessage = "Pushed local backup to Watch library."
    }

    func localBackupFileURL(for record: LocalBackupRecord) -> URL {
        localBackupsDirectory(for: record.watchId).appendingPathComponent(record.fileName)
    }

    func localBackupData(for record: LocalBackupRecord) throws -> Data {
        try Data(contentsOf: localBackupFileURL(for: record))
    }

    func deleteLocalBackup(_ record: LocalBackupRecord, from watch: ManagedWatch) {
        try? FileManager.default.removeItem(at: localBackupFileURL(for: record))
        watch.localBackups.removeAll { $0.id == record.id }
        persistLocalBackups(watch.localBackups, for: watch.id)
    }

    private func saveLocalBackupData(
        _ data: Data,
        for watch: ManagedWatch,
        remoteBackupId: String,
        kind: String,
        originalDate: Date
    ) throws {
        let hash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        if watch.localBackups.contains(where: { $0.sha256 == hash }) {
            return
        }
        let id = UUID().uuidString
        let fileName = "\(remoteBackupId)_\(hash.prefix(8)).plist"
        let fileURL = localBackupsDirectory(for: watch.id).appendingPathComponent(fileName)
        try data.write(to: fileURL, options: .atomic)

        let record = LocalBackupRecord(
            id: id,
            watchId: watch.id,
            remoteBackupId: remoteBackupId,
            kind: kind,
            fileName: fileName,
            savedAt: Date(),
            originalDate: originalDate,
            size: Int64(data.count),
            sha256: hash,
            watchBuild: watch.build,
            hardwareIdentifier: watch.hardwareIdentifier
        )
        watch.localBackups.insert(record, at: 0)
        persistLocalBackups(watch.localBackups, for: watch.id)
    }

    // MARK: - Persistence

    private func loadSavedProfiles() {
        guard let data = try? Data(contentsOf: profilesURL),
              let profiles = try? JSONDecoder().decode([SavedWatchProfile].self, from: data) else {
            return
        }
        watches = profiles.map { profile in
            let managed = ManagedWatch(
                profile: profile,
                isOnline: false,
                isBonjourDiscovered: false,
                requiresAuth: !profile.pairingPIN.isEmpty
            )
            managed.localBackups = loadLocalBackups(for: profile.id)
            return managed
        }
        selectedWatchID = watches.first?.id

        // Probe manually saved watches on launch
        for watch in watches where watch.profile.isManual {
            Task { await self.refreshWatch(watch) }
        }
    }

    private func saveProfiles() {
        let profiles = watches.map(\.profile)
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        try? data.write(to: profilesURL, options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: profilesURL.path)
    }

    private func loadLocalBackups(for watchID: String) -> [LocalBackupRecord] {
        let url = localBackupsIndexURL(for: watchID)
        guard let data = try? Data(contentsOf: url),
              let records = try? JSONDecoder().decode([LocalBackupRecord].self, from: data) else {
            return []
        }
        return records.sorted { $0.savedAt > $1.savedAt }
    }

    private func persistLocalBackups(_ records: [LocalBackupRecord], for watchID: String) {
        guard let data = try? JSONEncoder().encode(records) else { return }
        try? data.write(to: localBackupsIndexURL(for: watchID), options: .atomic)
    }
}

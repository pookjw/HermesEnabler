import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct InspectedBackupPayload: Identifiable {
    let id = UUID()
    let title: String
    let xmlText: String
    let diffLines: [String]
}

struct BackupsView: View {
    let store: WatchStore
    let watch: ManagedWatch

    @State private var backupToRestore: WatchBackupEntry?
    @State private var backupToDelete: WatchBackupEntry?
    @State private var inspectedBackup: InspectedBackupPayload?
    @State private var actionError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerActions

                if let actionError {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text(actionError)
                            .font(.callout)
                        Spacer()
                        Button("Dismiss") { self.actionError = nil }
                            .buttonStyle(.borderless)
                    }
                    .padding(10)
                    .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                }

                // On-Watch Backups
                GroupBox("On-Watch Backups (\(watch.remoteBackups.count))") {
                    if !watch.isOnline || watch.needsAuthentication {
                        Text(watch.needsAuthentication ? "Enter Pairing PIN to view watch backups." : "Watch is offline. Connect to view or restore on-watch backups.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .padding(12)
                    } else if watch.remoteBackups.isEmpty {
                        Text("No backups on this Apple Watch yet. Create an initial backup first.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .padding(12)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(watch.remoteBackups) { backup in
                                remoteBackupRow(backup)
                                if backup.id != watch.remoteBackups.last?.id {
                                    Divider()
                                }
                            }
                        }
                        .padding(6)
                    }
                }

                // Local Mac Archive (per Watch — available offline too!)
                GroupBox("Local Mac Archive for \(watch.displayName) (\(watch.localBackups.count))") {
                    if watch.localBackups.isEmpty {
                        Text("No backups archived on this Mac for \(watch.displayName) yet. Click \"Sync All to Mac\" or import a .plist file.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .padding(12)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(watch.localBackups) { record in
                                localBackupRow(record)
                                if record.id != watch.localBackups.last?.id {
                                    Divider()
                                }
                            }
                        }
                        .padding(6)
                    }
                }
            }
            .padding(24)
        }
        .confirmationDialog(
            "Restore \(backupToRestore?.kind ?? "") Backup onto \(watch.displayName)?",
            isPresented: Binding(
                get: { backupToRestore != nil },
                set: { if !$0 { backupToRestore = nil } }
            )
        ) {
            Button("Restore Backup", role: .destructive) {
                if let target = backupToRestore {
                    Task { await store.restoreBackup(target, on: watch) }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The watch will create an automatic snapshot of the current MobileGestalt before restoring. Restart the Apple Watch afterward.")
        }
        .confirmationDialog(
            "Delete Backup \(backupToDelete?.id ?? "") from Watch?",
            isPresented: Binding(
                get: { backupToDelete != nil },
                set: { if !$0 { backupToDelete = nil } }
            )
        ) {
            Button("Delete", role: .destructive) {
                if let target = backupToDelete {
                    Task { await store.deleteRemoteBackup(target, on: watch) }
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(item: $inspectedBackup) { payload in
            inspectSheet(payload)
        }
    }

    // MARK: - Top Bar

    private var headerActions: some View {
        HStack(spacing: 10) {
            if !watch.hasInitialBackup {
                Button {
                    Task { await store.createBackup(on: watch, initial: true) }
                } label: {
                    Label("Create Initial Backup", systemImage: "shield.lefthalf.filled")
                }
                .buttonStyle(.borderedProminent)
                .disabled(!watch.isOnline || watch.needsAuthentication || watch.isLoading)
            } else {
                Button {
                    Task { await store.createBackup(on: watch, initial: false) }
                } label: {
                    Label("Create Manual Backup", systemImage: "plus.circle")
                }
                .buttonStyle(.borderedProminent)
                .disabled(!watch.isOnline || watch.needsAuthentication || watch.isLoading)
            }

            Button {
                Task { await store.syncAllBackupsToMac(from: watch) }
            } label: {
                Label("Sync All to Mac", systemImage: "arrow.down.doc")
            }
            .disabled(!watch.isOnline || watch.needsAuthentication || watch.remoteBackups.isEmpty || watch.isLoading)

            Button {
                importFromFinder()
            } label: {
                Label("Import .plist…", systemImage: "square.and.arrow.down")
            }

            Spacer()
        }
    }

    // MARK: - Rows

    private func remoteBackupRow(_ backup: WatchBackupEntry) -> some View {
        HStack(spacing: 12) {
            Image(systemName: backup.isInitial ? "shield.fill" : "archivebox")
                .font(.title3)
                .foregroundStyle(backup.isInitial ? .green : .accentColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("\(backup.kind) Backup")
                        .font(.headline)
                    if backup.isInitial {
                        Text("ORIGINAL")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.16), in: Capsule())
                            .foregroundStyle(.green)
                    }
                    if watch.localBackups.contains(where: { $0.sha256 == backup.sha256 && !backup.sha256.isEmpty }) {
                        Text("Archived on Mac")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.14), in: Capsule())
                            .foregroundStyle(.blue)
                    }
                }
                HStack(spacing: 8) {
                    Text(backup.createdDate.formatted(date: .abbreviated, time: .shortened))
                    Text("·")
                    Text(backup.formattedSize)
                    if !backup.sha256.isEmpty {
                        Text("·")
                        Text(String(backup.sha256.prefix(12)))
                            .font(.caption.monospaced())
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Inspect / Diff") {
                Task { await inspectRemoteBackup(backup) }
            }
            .controlSize(.small)

            Button("Save to Mac") {
                Task {
                    do {
                        try await store.archiveBackupToMac(backup, from: watch)
                        watch.statusMessage = "Archived \(backup.kind) backup to Mac."
                    } catch {
                        actionError = error.localizedDescription
                    }
                }
            }
            .controlSize(.small)

            Button("Export…") {
                Task { await exportRemoteBackup(backup) }
            }
            .controlSize(.small)

            Button("Restore") {
                backupToRestore = backup
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)

            if !backup.isInitial {
                Button(role: .destructive) {
                    backupToDelete = backup
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .help("Delete backup from Watch")
            }
        }
        .padding(.vertical, 6)
    }

    private func localBackupRow(_ record: LocalBackupRecord) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "internaldrive")
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("\(record.kind) · \(record.fileName)")
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                    if !record.watchBuild.isEmpty {
                        Text(record.watchBuild)
                            .font(.caption2.monospaced())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.15), in: Capsule())
                    }
                }
                HStack(spacing: 8) {
                    Text("Saved \(record.savedAt.formatted(date: .abbreviated, time: .shortened))")
                    Text("·")
                    Text(record.formattedSize)
                    Text("·")
                    Text(String(record.sha256.prefix(12)))
                        .font(.caption.monospaced())
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Inspect") {
                Task { await inspectLocalBackup(record) }
            }
            .controlSize(.small)

            Button("Export…") {
                exportLocalBackup(record)
            }
            .controlSize(.small)

            Button("Push to Watch") {
                Task {
                    do {
                        try await store.pushLocalBackupToWatch(record, watch: watch)
                    } catch {
                        actionError = error.localizedDescription
                    }
                }
            }
            .controlSize(.small)
            .disabled(!watch.isOnline || watch.needsAuthentication)

            Button(role: .destructive) {
                store.deleteLocalBackup(record, from: watch)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help("Remove from local Mac archive")
        }
        .padding(.vertical, 6)
    }

    // MARK: - Import / Export / Inspect

    private func importFromFinder() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.propertyList]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }

        Task {
            actionError = nil
            do {
                try await store.importBackupFileToMacAndWatch(
                    url: url,
                    watch: watch,
                    pushToWatch: watch.isOnline && !watch.needsAuthentication
                )
            } catch {
                actionError = error.localizedDescription
            }
        }
    }

    private func exportRemoteBackup(_ backup: WatchBackupEntry) async {
        do {
            let data = try await store.api.downloadBackup(
                host: watch.host, port: watch.port, pin: watch.profile.pairingPIN, id: backup.id
            )
            saveDataWithPanel(data, suggestedName: "\(watch.displayName)_\(backup.id).plist")
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func exportLocalBackup(_ record: LocalBackupRecord) {
        do {
            let data = try store.localBackupData(for: record)
            saveDataWithPanel(data, suggestedName: record.fileName)
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func saveDataWithPanel(_ data: Data, suggestedName: String) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.propertyList]
        panel.nameFieldStringValue = suggestedName.replacingOccurrences(of: "/", with: "-")
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try data.write(to: url, options: .atomic)
                watch.statusMessage = "Exported \(url.lastPathComponent)."
            } catch {
                actionError = error.localizedDescription
            }
        }
    }

    private func inspectRemoteBackup(_ backup: WatchBackupEntry) async {
        do {
            let backupData = try await store.api.downloadBackup(
                host: watch.host, port: watch.port, pin: watch.profile.pairingPIN, id: backup.id
            )
            let currentData = try? await store.api.downloadCurrentGestalt(
                host: watch.host, port: watch.port, pin: watch.profile.pairingPIN
            )
            presentInspection(title: "\(backup.kind) Backup (\(backup.id))", backupData: backupData, currentData: currentData)
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func inspectLocalBackup(_ record: LocalBackupRecord) async {
        do {
            let backupData = try store.localBackupData(for: record)
            let currentData: Data?
            if watch.isOnline && !watch.needsAuthentication {
                currentData = try? await store.api.downloadCurrentGestalt(
                    host: watch.host, port: watch.port, pin: watch.profile.pairingPIN
                )
            } else {
                currentData = nil
            }
            presentInspection(title: "Mac Archive: \(record.fileName)", backupData: backupData, currentData: currentData)
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func presentInspection(title: String, backupData: Data, currentData: Data?) {
        guard let backupObj = try? PropertyListSerialization.propertyList(from: backupData, options: [], format: nil),
              let xmlData = try? PropertyListSerialization.data(fromPropertyList: backupObj, format: .xml, options: 0),
              let xmlText = String(data: xmlData, encoding: .utf8) else {
            actionError = "Could not decode backup property list."
            return
        }

        var diffLines: [String] = []
        if let currentData,
           let currentDict = (try? PropertyListSerialization.propertyList(from: currentData, options: [], format: nil)) as? [String: Any],
           let backupDict = backupObj as? [String: Any] {
            let curExtra = currentDict["CacheExtra"] as? [String: Any] ?? [:]
            let bakExtra = backupDict["CacheExtra"] as? [String: Any] ?? [:]
            let allKeys = Set(curExtra.keys).union(bakExtra.keys).sorted()
            for key in allKeys {
                let cVal = curExtra[key].map { "\($0)" }
                let bVal = bakExtra[key].map { "\($0)" }
                if cVal != bVal {
                    let label = HermesCatalog.knownMobileGestaltKeys[key].map { " (\($0))" } ?? ""
                    diffLines.append("\(key)\(label): backup=\(bVal ?? "nil") → live=\(cVal ?? "nil")")
                }
            }
            if let curData = currentDict["CacheData"] as? Data,
               let bakData = backupDict["CacheData"] as? Data,
               curData != bakData {
                let changedBytes = zip(curData, bakData).filter { $0 != $1 }.count + abs(curData.count - bakData.count)
                diffLines.insert("CacheData binary buffer differs (\(changedBytes) byte(s) changed)", at: 0)
            }
            if diffLines.isEmpty {
                diffLines.append("Identical to live com.apple.MobileGestalt.plist on watch.")
            }
        }

        inspectedBackup = InspectedBackupPayload(title: title, xmlText: xmlText, diffLines: diffLines)
    }

    private func inspectSheet(_ payload: InspectedBackupPayload) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(payload.title)
                    .font(.headline)
                Spacer()
                Button("Close") { inspectedBackup = nil }
                    .keyboardShortcut(.cancelAction)
            }

            if !payload.diffLines.isEmpty {
                GroupBox("Differences vs Live MobileGestalt") {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(payload.diffLines, id: \.self) { line in
                                Text(line)
                                    .font(.caption.monospaced())
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(6)
                    }
                    .frame(maxHeight: 140)
                }
            }

            GroupBox("XML Property List") {
                ScrollView {
                    Text(payload.xmlText)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(6)
                }
            }
        }
        .padding(18)
        .frame(width: 760, height: 560)
    }
}

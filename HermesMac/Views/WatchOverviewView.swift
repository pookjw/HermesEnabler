import SwiftUI

struct WatchOverviewView: View {
    let store: WatchStore
    let watch: ManagedWatch

    @State private var nicknameDraft = ""
    @State private var pinDraft = ""
    @State private var showingLogSheet = false
    @State private var logContent = ""
    @State private var logError: String?
    @State private var showingForgetConfirm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerCard

                HStack(alignment: .top, spacing: 16) {
                    deviceDetailsCard
                    quickActionsCard
                }

                settingsCard
            }
            .padding(24)
        }
        .onAppear {
            nicknameDraft = watch.profile.nickname
            pinDraft = watch.profile.pairingPIN
        }
        .sheet(isPresented: $showingLogSheet) {
            logSheet
        }
        .confirmationDialog("Forget \(watch.displayName)?", isPresented: $showingForgetConfirm) {
            Button("Forget Watch", role: .destructive) {
                store.forgetWatch(watch)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes this watch from your saved list. Local backup files on disk remain in Application Support/HermesMac/Backups.")
        }
    }

    private var headerCard: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(watch.isOnline ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.12))
                    .frame(width: 60, height: 60)
                Image(systemName: "applewatch")
                    .font(.system(size: 30))
                    .foregroundStyle(watch.isOnline ? Color.accentColor : Color.secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(watch.displayName)
                        .font(.title2.bold())
                    statusPill
                }

                Text("\(watch.hardwareIdentifier) · watchOS \(watch.systemVersion) (\(watch.build))")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                if !watch.statusMessage.isEmpty {
                    Text(watch.statusMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                if watch.hasInitialBackup {
                    Label("Initial Backup Ready", systemImage: "checkmark.shield.fill")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.green)
                } else if watch.isOnline && !watch.needsAuthentication {
                    Label("No Initial Backup", systemImage: "exclamationmark.shield.fill")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.orange)
                }

                Text("Watch Backups: \(watch.remoteBackups.count) · Mac Archive: \(watch.localBackups.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private var statusPill: some View {
        let color: Color = watch.isOnline ? (watch.needsAuthentication ? .orange : .green) : .secondary
        let label = watch.isOnline ? (watch.needsAuthentication ? "PIN Required" : "Online") : "Offline"
        return Text(label)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }

    private var deviceDetailsCard: some View {
        GroupBox("Device & Connection") {
            VStack(alignment: .leading, spacing: 10) {
                detailRow("Watch ID", watch.id, mono: true)
                detailRow("Device Name", watch.deviceInfo?.deviceName ?? watch.profile.deviceName)
                detailRow("Hardware", watch.hardwareIdentifier, mono: true)
                detailRow("watchOS", "\(watch.systemVersion) (\(watch.build))")
                detailRow("Endpoint", watch.port > 0 ? "\(watch.host):\(watch.port)" : "—", mono: true)
                detailRow("Discovery", watch.isBonjourDiscovered ? "Bonjour (_hermesenabler._tcp)" : (watch.profile.isManual ? "Manual IP" : "Saved Profile"))
                if let info = watch.deviceInfo {
                    detailRow("App Group", info.appGroupId.isEmpty ? "(none)" : info.appGroupId, mono: true)
                    detailRow("MobileGestalt", info.mobileGestaltPath, mono: true)
                    detailRow("In-Place Write", info.inPlaceWrite ? "Enabled" : "Atomic Fallback")
                }
                detailRow("Last Seen", watch.profile.lastSeen.formatted(date: .abbreviated, time: .shortened))
            }
            .padding(8)
        }
        .frame(maxWidth: .infinity)
    }

    private var quickActionsCard: some View {
        GroupBox("Quick Actions") {
            VStack(alignment: .leading, spacing: 10) {
                if !watch.hasInitialBackup {
                    Button {
                        Task { await store.createBackup(on: watch, initial: true) }
                    } label: {
                        Label("Create Initial Backup", systemImage: "shield.lefthalf.filled")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!watch.isOnline || watch.needsAuthentication || watch.isLoading)
                }

                Button {
                    Task { await store.createBackup(on: watch, initial: false) }
                } label: {
                    Label("Create Manual Backup", systemImage: "plus.circle")
                        .frame(maxWidth: .infinity)
                }
                .disabled(!watch.isOnline || watch.needsAuthentication || !watch.hasInitialBackup || watch.isLoading)

                Button {
                    Task { await store.syncAllBackupsToMac(from: watch) }
                } label: {
                    Label("Sync All Backups to Mac", systemImage: "arrow.down.doc")
                        .frame(maxWidth: .infinity)
                }
                .disabled(!watch.isOnline || watch.needsAuthentication || watch.isLoading)

                Button {
                    Task { await store.respring(watch) }
                } label: {
                    Label("Restart Carousel (Respring)", systemImage: "arrow.triangle.2.circlepath")
                        .frame(maxWidth: .infinity)
                }
                .disabled(!watch.isOnline || watch.needsAuthentication)

                Button {
                    Task { await loadLogs() }
                } label: {
                    Label("View Watch Log (bqtool.log)", systemImage: "doc.text.magnifyingglass")
                        .frame(maxWidth: .infinity)
                }
                .disabled(!watch.isOnline || watch.needsAuthentication)

                Divider()

                Button(role: .destructive) {
                    showingForgetConfirm = true
                } label: {
                    Label("Forget Watch", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(8)
        }
        .frame(width: 260)
    }

    private var settingsCard: some View {
        GroupBox("Watch Label & Credentials") {
            HStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Custom Nickname (Mac only)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack {
                        TextField("e.g. Series 10 Daily", text: $nicknameDraft)
                            .textFieldStyle(.roundedBorder)
                        Button("Save") {
                            store.updateNickname(for: watch, nickname: nicknameDraft)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Saved Pairing PIN")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack {
                        SecureField("6-digit PIN", text: $pinDraft)
                            .textFieldStyle(.roundedBorder)
                        Button("Update") {
                            Task { await store.updatePIN(for: watch, pin: pinDraft) }
                        }
                    }
                }
            }
            .padding(8)
        }
    }

    private func detailRow(_ label: String, _ value: String, mono: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(width: 115, alignment: .leading)
            Text(value)
                .font(mono ? .callout.monospaced() : .callout)
                .textSelection(.enabled)
                .lineLimit(2)
            Spacer()
        }
    }

    private func loadLogs() async {
        logError = nil
        do {
            let resp = try await store.api.fetchLogs(host: watch.host, port: watch.port, pin: watch.profile.pairingPIN)
            logContent = resp.content.isEmpty ? "(bqtool.log is empty)" : resp.content
            showingLogSheet = true
        } catch {
            logError = error.localizedDescription
            logContent = ""
            showingLogSheet = true
        }
    }

    private var logSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Watch Diagnostic Log (bqtool.log)")
                    .font(.headline)
                Spacer()
                Button("Refresh") {
                    Task { await loadLogs() }
                }
                Button("Close") {
                    showingLogSheet = false
                }
                .keyboardShortcut(.cancelAction)
            }

            if let logError {
                Text(logError).foregroundStyle(.red)
            }

            ScrollView {
                Text(logContent)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
            }
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
        }
        .padding(16)
        .frame(width: 720, height: 480)
    }
}

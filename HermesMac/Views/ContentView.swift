import SwiftUI

enum WatchWorkspaceTab: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case tweaks = "Tweaks & Presets"
    case files = "Accessible Files"
    case backups = "Backups"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .overview: return "applewatch"
        case .tweaks: return "slider.horizontal.3"
        case .files: return "folder"
        case .backups: return "archivebox"
        }
    }
}

struct ContentView: View {
    @Bindable var store: WatchStore

    @State private var selectedTab: WatchWorkspaceTab = .tweaks
    @State private var showingAddWatchSheet = false
    @State private var manualHost = ""
    @State private var manualPort = ""
    @State private var manualPIN = ""
    @State private var manualError: String?
    @State private var isAddingManual = false

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            if let watch = store.selectedWatch {
                WatchWorkspaceView(store: store, watch: watch, selectedTab: $selectedTab)
                    .id(watch.id)
            } else {
                emptySelectionView
            }
        }
        .sheet(isPresented: $showingAddWatchSheet) {
            addManualWatchSheet
        }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        List(selection: $store.selectedWatchID) {
            Section("Online Watches (\(store.onlineWatches.count))") {
                if store.onlineWatches.isEmpty {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Searching via Bonjour…")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                } else {
                    ForEach(store.onlineWatches) { watch in
                        WatchSidebarRow(watch: watch)
                            .tag(watch.id)
                    }
                }
            }

            if !store.offlineWatches.isEmpty {
                Section("Saved / Offline Watches (\(store.offlineWatches.count))") {
                    ForEach(store.offlineWatches) { watch in
                        WatchSidebarRow(watch: watch)
                            .tag(watch.id)
                            .contextMenu {
                                Button("Try Reconnect") {
                                    Task { await store.refreshWatch(watch) }
                                }
                                Divider()
                                Button("Forget Watch", role: .destructive) {
                                    store.forgetWatch(watch)
                                }
                            }
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .navigationSplitViewColumnWidth(min: 230, ideal: 265, max: 340)
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 6) {
                Divider()
                HStack(spacing: 6) {
                    Image(systemName: "bonjour")
                        .foregroundStyle(.secondary)
                    Text(store.discoveryStatus)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }
            .background(.bar)
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    manualHost = ""
                    manualPort = ""
                    manualPIN = ""
                    manualError = nil
                    showingAddWatchSheet = true
                } label: {
                    Label("Add Watch", systemImage: "plus")
                }
                .help("Connect to an Apple Watch manually by IP and port")
            }
            ToolbarItem {
                Button {
                    store.restartDiscovery()
                } label: {
                    Label("Rescan", systemImage: "arrow.clockwise")
                }
                .help("Rescan Bonjour network for Apple Watches")
            }
        }
    }

    private var emptySelectionView: some View {
        ContentUnavailableView {
            Label("No Apple Watch Selected", systemImage: "applewatch.radiowaves.left.and.right")
        } description: {
            Text("Open HermesEnabler2 on your Apple Watch on the same Wi-Fi network. It will appear automatically via Bonjour (_hermesenabler._tcp), or add it manually by IP address.")
        } actions: {
            Button("Add Watch Manually…") {
                showingAddWatchSheet = true
            }
            .buttonStyle(.borderedProminent)

            Button("Rescan Bonjour") {
                store.restartDiscovery()
            }
        }
    }

    // MARK: - Add Manual Watch Sheet

    private var addManualWatchSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Connect to Apple Watch")
                .font(.title2.bold())

            Text("Enter the IP address and port shown in HermesEnabler2 → Mac Remote on your Apple Watch.")
                .font(.callout)
                .foregroundStyle(.secondary)

            Form {
                TextField("Host / IP Address", text: $manualHost, prompt: Text("192.168.1.42"))
                TextField("Port", text: $manualPort, prompt: Text("54321"))
                SecureField("Pairing PIN (optional)", text: $manualPIN, prompt: Text("6-digit PIN"))
            }
            .formStyle(.grouped)

            if let manualError {
                Text(manualError)
                    .font(.callout)
                    .foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button("Cancel") {
                    showingAddWatchSheet = false
                }
                .keyboardShortcut(.cancelAction)

                Button {
                    Task {
                        guard let port = UInt16(manualPort.trimmingCharacters(in: .whitespacesAndNewlines)), port > 0 else {
                            manualError = "Enter a valid port number (1–65535)."
                            return
                        }
                        isAddingManual = true
                        manualError = nil
                        do {
                            _ = try await store.addManualWatch(host: manualHost, port: port, pin: manualPIN)
                            showingAddWatchSheet = false
                        } catch {
                            manualError = error.localizedDescription
                        }
                        isAddingManual = false
                    }
                } label: {
                    if isAddingManual {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("Connect")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(manualHost.trimmingCharacters(in: .whitespaces).isEmpty || manualPort.isEmpty || isAddingManual)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 420)
    }
}

// MARK: - Sidebar Row

private struct WatchSidebarRow: View {
    let watch: ManagedWatch

    var body: some View {
        HStack(spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: "applewatch")
                    .font(.title2)
                    .foregroundStyle(watch.isOnline ? .primary : .secondary)
                    .frame(width: 28)

                Circle()
                    .fill(watch.isOnline ? (watch.needsAuthentication ? Color.orange : Color.green) : Color.secondary.opacity(0.5))
                    .frame(width: 8, height: 8)
                    .overlay(Circle().stroke(.background, lineWidth: 1.5))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(watch.displayName)
                    .font(.headline)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    Text(watch.hardwareIdentifier.isEmpty ? "Apple Watch" : watch.hardwareIdentifier)
                    if !watch.systemVersion.isEmpty {
                        Text("·")
                        Text("watchOS \(watch.systemVersion)")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
        }
        .padding(.vertical, 3)
    }
}

// MARK: - Selected Watch Workspace

private struct WatchWorkspaceView: View {
    let store: WatchStore
    let watch: ManagedWatch
    @Binding var selectedTab: WatchWorkspaceTab

    @State private var pinInput = ""
    @State private var showingRespringConfirm = false

    var body: some View {
        VStack(spacing: 0) {
            if watch.isOnline && watch.needsAuthentication {
                authBanner
                Divider()
            } else if !watch.isOnline {
                offlineBanner
                Divider()
            }

            if let err = watch.lastError, !watch.needsAuthentication {
                errorBanner(err)
                Divider()
            }

            Group {
                switch selectedTab {
                case .overview:
                    WatchOverviewView(store: store, watch: watch)
                case .tweaks:
                    TweaksView(store: store, watch: watch)
                case .files:
                    FileBrowserView(store: store, watch: watch)
                case .backups:
                    BackupsView(store: store, watch: watch)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle(watch.displayName)
        .navigationSubtitle(subtitleText)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Section", selection: $selectedTab) {
                    ForEach(WatchWorkspaceTab.allCases) { tab in
                        Label(tab.rawValue, systemImage: tab.icon).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 440)
            }

            ToolbarItemGroup(placement: .primaryAction) {
                if watch.isLoading {
                    ProgressView()
                        .controlSize(.small)
                }

                Button {
                    Task { await store.refreshWatch(watch) }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .help("Refresh watch state, tweaks, backups, and accessible roots")

                Button {
                    showingRespringConfirm = true
                } label: {
                    Label("Respring", systemImage: "arrow.triangle.2.circlepath")
                }
                .disabled(!watch.isOnline || watch.needsAuthentication)
                .help("Restart Carousel on this Apple Watch")
            }
        }
        .confirmationDialog(
            "Restart Carousel on \(watch.displayName)?",
            isPresented: $showingRespringConfirm
        ) {
            Button("Restart Carousel") {
                Task { await store.respring(watch) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This triggers NeoSpring on the Apple Watch to reload watchOS capability changes.")
        }
    }

    private var subtitleText: String {
        var parts: [String] = []
        if !watch.hardwareIdentifier.isEmpty { parts.append(watch.hardwareIdentifier) }
        if !watch.systemVersion.isEmpty {
            parts.append(watch.build.isEmpty ? "watchOS \(watch.systemVersion)" : "watchOS \(watch.systemVersion) (\(watch.build))")
        }
        if watch.isOnline && watch.port > 0 {
            parts.append("\(watch.host):\(watch.port)")
        } else {
            parts.append("Offline")
        }
        return parts.joined(separator: " · ")
    }

    private var authBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.shield")
                .font(.title3)
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text("Pairing PIN Required")
                    .font(.headline)
                Text("Open HermesEnabler2 → Mac Remote on \(watch.displayName) and enter the 6-digit PIN.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            SecureField("6-digit PIN", text: $pinInput)
                .textFieldStyle(.roundedBorder)
                .frame(width: 130)
                .onSubmit {
                    submitPIN()
                }
            Button("Pair") {
                submitPIN()
            }
            .buttonStyle(.borderedProminent)
            .disabled(pinInput.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.orange.opacity(0.1))
    }

    private var offlineBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "wifi.slash")
                .foregroundStyle(.secondary)
            Text("This Apple Watch is currently offline. You can still browse and export its local Mac backups.")
                .font(.callout)
                .foregroundStyle(.secondary)
            Spacer()
            Button("Reconnect") {
                Task { await store.refreshWatch(watch) }
            }
            .controlSize(.small)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.quaternary.opacity(0.5))
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            Text(message)
                .font(.callout)
                .lineLimit(2)
            Spacer()
            Button("Dismiss") {
                watch.lastError = nil
            }
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.red.opacity(0.1))
    }

    private func submitPIN() {
        let trimmed = pinInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        Task {
            await store.updatePIN(for: watch, pin: trimmed)
            pinInput = ""
        }
    }
}

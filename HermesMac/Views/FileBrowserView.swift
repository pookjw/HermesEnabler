import SwiftUI
import AppKit

struct FileBrowserView: View {
    let store: WatchStore
    let watch: ManagedWatch

    @State private var currentPath = ""
    @State private var pathInput = ""
    @State private var entries: [RemoteFileEntry] = []
    @State private var selectedEntry: RemoteFileEntry?
    @State private var searchText = ""
    @State private var isLoadingDir = false
    @State private var dirError: String?
    @State private var showingNewFolderSheet = false
    @State private var newFolderName = ""
    @State private var entryPendingDelete: RemoteFileEntry?

    private var filteredEntries: [RemoteFileEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return entries }
        return entries.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        if !watch.isOnline || watch.needsAuthentication {
            ContentUnavailableView(
                watch.needsAuthentication ? "Pairing PIN Required" : "Watch Offline",
                systemImage: watch.needsAuthentication ? "lock.shield" : "wifi.slash",
                description: Text("Connect and authenticate \(watch.displayName) to explore and edit accessible files on watchOS.")
            )
        } else {
            HSplitView {
                // Left Pane: Accessible Roots + Directory Listing
                VStack(spacing: 0) {
                    rootsBar
                    Divider()
                    pathToolbar
                    Divider()
                    directoryList
                }
                .frame(minWidth: 330, idealWidth: 380, maxWidth: 500)

                // Right Pane: File Editor / Inspector
                Group {
                    if let selectedEntry, !selectedEntry.isDirectory {
                        FileEditorView(
                            store: store,
                            watch: watch,
                            entry: selectedEntry,
                            onSaved: {
                                Task { await loadDirectory(currentPath) }
                            }
                        )
                        .id(selectedEntry.path)
                    } else {
                        ContentUnavailableView(
                            "Select a File to Inspect or Edit",
                            systemImage: "doc.text.magnifyingglass",
                            description: Text("Binary plists (like com.apple.MobileGestalt.plist), XML plists, logs, JSON, and raw files can be edited directly and written back safely.")
                        )
                    }
                }
                .frame(minWidth: 420, maxWidth: .infinity, maxHeight: .infinity)
            }
            .onAppear {
                if currentPath.isEmpty {
                    let initial = watch.accessibleRoots.first(where: { $0.accessible })?.path
                        ?? watch.deviceInfo?.mobileGestaltPath.deletingLastPathComponent
                        ?? "/private/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches"
                    Task { await loadDirectory(initial) }
                }
            }
            .sheet(isPresented: $showingNewFolderSheet) {
                newFolderSheet
            }
            .confirmationDialog(
                "Delete \(entryPendingDelete?.name ?? "")?",
                isPresented: Binding(
                    get: { entryPendingDelete != nil },
                    set: { if !$0 { entryPendingDelete = nil } }
                )
            ) {
                Button("Delete", role: .destructive) {
                    if let target = entryPendingDelete {
                        Task { await deleteEntry(target) }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Critical files (com.apple.MobileGestalt.plist, OriginalGestalt.plist) are protected on the watch and cannot be deleted.")
            }
        }
    }

    // MARK: - Accessible Roots Picker

    private var rootsBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Accessible Roots")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    Task { await store.refreshWatch(watch) }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                .help("Re-probe accessible roots on Watch")
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(watch.accessibleRoots) { root in
                        Button {
                            Task { await loadDirectory(root.path) }
                        } label: {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(root.accessible ? (root.writable ? Color.green : Color.blue) : Color.secondary.opacity(0.4))
                                    .frame(width: 6, height: 6)
                                Text(root.name)
                                    .font(.caption)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                currentPath == root.path
                                    ? Color.accentColor.opacity(0.22)
                                    : Color.secondary.opacity(0.12),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(.plain)
                        .help("\(root.path)\n\(root.description)\n\(root.accessible ? (root.writable ? "Read / Write" : "Read-Only") : "Not directly accessible — click to retry")")
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.bar)
    }

    // MARK: - Path Bar & Controls

    private var pathToolbar: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Button {
                    let parent = (currentPath as NSString).deletingLastPathComponent
                    if !parent.isEmpty && parent != currentPath {
                        Task { await loadDirectory(parent) }
                    }
                } label: {
                    Image(systemName: "chevron.up")
                }
                .disabled(currentPath.isEmpty || currentPath == "/")
                .help("Parent Directory")

                TextField("/private/var/...", text: $pathInput)
                    .textFieldStyle(.roundedBorder)
                    .font(.caption.monospaced())
                    .onSubmit {
                        Task { await loadDirectory(pathInput) }
                    }

                Button("Go") {
                    Task { await loadDirectory(pathInput) }
                }
                .controlSize(.small)

                Button {
                    newFolderName = ""
                    showingNewFolderSheet = true
                } label: {
                    Image(systemName: "folder.badge.plus")
                }
                .help("Create Folder")

                Button {
                    Task { await loadDirectory(currentPath) }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .help("Reload Directory")
            }

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("Filter files in folder…", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.caption)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                Text("\(filteredEntries.count) item(s)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(8)
    }

    // MARK: - Directory List

    private var directoryList: some View {
        Group {
            if isLoadingDir {
                VStack {
                    Spacer()
                    ProgressView("Reading directory on Watch…")
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else if let dirError {
                ContentUnavailableView {
                    Label("Cannot Open Directory", systemImage: "folder.badge.questionmark")
                } description: {
                    Text(dirError)
                } actions: {
                    Button("Retry") {
                        Task { await loadDirectory(currentPath) }
                    }
                }
            } else if filteredEntries.isEmpty {
                ContentUnavailableView(
                    "Empty Directory",
                    systemImage: "folder",
                    description: Text(searchText.isEmpty ? "No files found at \(currentPath)." : "No items match \"\(searchText)\".")
                )
            } else {
                List(filteredEntries, selection: $selectedEntry) { entry in
                    HStack(spacing: 8) {
                        Image(systemName: iconName(for: entry))
                            .foregroundStyle(entry.isDirectory ? .blue : (entry.name.hasSuffix(".plist") ? .orange : .secondary))
                            .frame(width: 18)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 4) {
                                Text(entry.name)
                                    .font(.body)
                                    .lineLimit(1)
                                if entry.isSymlink {
                                    Text("→ \(entry.symlinkTarget)")
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            HStack(spacing: 8) {
                                Text(entry.permissions)
                                    .font(.caption2.monospaced())
                                Text(entry.formattedSize)
                                    .font(.caption2)
                                if entry.writable {
                                    Text("RW")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.green)
                                } else if entry.readable {
                                    Text("RO")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if entry.isDirectory {
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .tag(entry)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) {
                        if entry.isDirectory {
                            Task { await loadDirectory(entry.path) }
                        } else {
                            selectedEntry = entry
                        }
                    }
                    .onTapGesture {
                        if entry.isDirectory {
                            Task { await loadDirectory(entry.path) }
                        } else {
                            selectedEntry = entry
                        }
                    }
                    .contextMenu {
                        if entry.isDirectory {
                            Button("Open Directory") {
                                Task { await loadDirectory(entry.path) }
                            }
                        } else {
                            Button("Inspect / Edit") {
                                selectedEntry = entry
                            }
                        }
                        Button("Copy Path") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(entry.path, forType: .string)
                        }
                        Divider()
                        Button("Delete…", role: .destructive) {
                            entryPendingDelete = entry
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
    }

    // MARK: - New Folder Sheet

    private var newFolderSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Create Folder")
                .font(.headline)
            Text("Inside \(currentPath)")
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
            TextField("Folder name", text: $newFolderName)
                .textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button("Cancel") { showingNewFolderSheet = false }
                Button("Create") {
                    let trimmed = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    let target = (currentPath as NSString).appendingPathComponent(trimmed)
                    showingNewFolderSheet = false
                    Task {
                        do {
                            _ = try await store.api.createDirectory(
                                host: watch.host, port: watch.port, pin: watch.profile.pairingPIN, path: target
                            )
                            await loadDirectory(currentPath)
                        } catch {
                            dirError = error.localizedDescription
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(newFolderName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(18)
        .frame(width: 380)
    }

    // MARK: - Actions

    private func loadDirectory(_ path: String) async {
        let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        currentPath = trimmed
        pathInput = trimmed
        isLoadingDir = true
        dirError = nil
        defer { isLoadingDir = false }
        do {
            let response = try await store.api.listDirectory(
                host: watch.host, port: watch.port, pin: watch.profile.pairingPIN, path: trimmed
            )
            currentPath = response.path
            pathInput = response.path
            entries = response.entries
            if let sel = selectedEntry, !entries.contains(sel) {
                selectedEntry = nil
            }
        } catch {
            entries = []
            dirError = error.localizedDescription
        }
    }

    private func deleteEntry(_ entry: RemoteFileEntry) async {
        do {
            _ = try await store.api.deleteFile(
                host: watch.host, port: watch.port, pin: watch.profile.pairingPIN, path: entry.path
            )
            if selectedEntry?.path == entry.path {
                selectedEntry = nil
            }
            await loadDirectory(currentPath)
        } catch {
            dirError = error.localizedDescription
        }
    }

    private func iconName(for entry: RemoteFileEntry) -> String {
        if entry.isSymlink { return "link" }
        if entry.isDirectory { return "folder.fill" }
        let ext = (entry.name as NSString).pathExtension.lowercased()
        switch ext {
        case "plist": return "list.bullet.rectangle"
        case "json": return "curlybraces"
        case "log", "txt": return "doc.text"
        case "db", "sqlite", "sqlite3": return "cylinder"
        default: return "doc"
        }
    }
}

private extension String {
    var deletingLastPathComponent: String {
        (self as NSString).deletingLastPathComponent
    }
}

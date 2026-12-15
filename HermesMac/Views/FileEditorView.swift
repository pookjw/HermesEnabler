import SwiftUI
import AppKit
import CoreFoundation
import UniformTypeIdentifiers

enum FileEditorMode: String, CaseIterable, Identifiable {
    case structured = "Plist Keys"
    case source = "Source"
    case hex = "Hex"

    var id: String { rawValue }
}

struct PlistKeyRow: Identifiable, Hashable {
    let id: String // key name
    let key: String
    let annotation: String
    let valueType: String
    let valueSummary: String
    let boolValue: Bool?
    let stringValue: String?
    let intValue: Int?
}

struct FileEditorView: View {
    let store: WatchStore
    let watch: ManagedWatch
    let entry: RemoteFileEntry
    let onSaved: () -> Void

    @State private var isLoading = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var statusBanner: String?

    @State private var originalFormat = "binary"
    @State private var sha256 = ""
    @State private var rawData = Data()
    @State private var textContent = ""
    @State private var originalTextContent = ""
    @State private var editorMode: FileEditorMode = .source

    // Structured plist editing state
    @State private var plistDictSection: String = "CacheExtra"
    @State private var plistRows: [PlistKeyRow] = []
    @State private var plistSearch = ""
    @State private var showingAddKeySheet = false
    @State private var newKeyName = ""
    @State private var newKeyType = "Bool"
    @State private var newKeyBool = true
    @State private var newKeyString = ""
    @State private var newKeyInt = "0"
    @State private var editingRow: PlistKeyRow?
    @State private var editValueDraft = ""

    private var isPlist: Bool {
        originalFormat == "binary-plist" || originalFormat == "xml-plist"
    }

    private var isTextEditable: Bool {
        isPlist || originalFormat == "text" || originalFormat == "json"
    }

    private var hasUnsavedChanges: Bool {
        isTextEditable && textContent != originalTextContent
    }

    var body: some View {
        VStack(spacing: 0) {
            editorToolbar
            Divider()

            if let errorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                    Text(errorMessage)
                        .font(.callout)
                    Spacer()
                    Button("Dismiss") { self.errorMessage = nil }
                        .buttonStyle(.borderless)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.red.opacity(0.1))
                Divider()
            }

            if let statusBanner {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(statusBanner)
                        .font(.callout)
                    Spacer()
                    Button("Dismiss") { self.statusBanner = nil }
                        .buttonStyle(.borderless)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.green.opacity(0.1))
                Divider()
            }

            if entry.path.hasSuffix("com.apple.MobileGestalt.plist") {
                HStack(spacing: 8) {
                    Image(systemName: "shield.checkered")
                        .foregroundStyle(.blue)
                    Text("MobileGestalt safety active: saving validates CacheExtra & CacheData, creates an automatic watch backup, and verifies bytes after writing.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.blue.opacity(0.08))
                Divider()
            }

            if isLoading {
                VStack {
                    Spacer()
                    ProgressView("Loading \(entry.name)…")
                    Spacer()
                }
            } else {
                editorBody
            }
        }
        .task(id: entry.path) {
            await loadFile()
        }
        .sheet(isPresented: $showingAddKeySheet) {
            addPlistKeySheet
        }
        .sheet(item: $editingRow) { row in
            editPlistValueSheet(row: row)
        }
    }

    // MARK: - Toolbar

    private var editorToolbar: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(entry.name)
                        .font(.headline)
                    formatBadge
                    if hasUnsavedChanges {
                        Text("Modified")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.2), in: Capsule())
                            .foregroundStyle(.orange)
                    }
                }
                Text(entry.path)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            if isPlist {
                Picker("", selection: $editorMode) {
                    Text("Plist Keys").tag(FileEditorMode.structured)
                    Text("XML Source").tag(FileEditorMode.source)
                    Text("Hex").tag(FileEditorMode.hex)
                }
                .pickerStyle(.segmented)
                .frame(width: 220)
            } else if isTextEditable {
                Picker("", selection: $editorMode) {
                    Text("Text").tag(FileEditorMode.source)
                    Text("Hex").tag(FileEditorMode.hex)
                }
                .pickerStyle(.segmented)
                .frame(width: 140)
            }

            Button {
                downloadToMac()
            } label: {
                Label("Export", systemImage: "square.and.arrow.up")
            }
            .controlSize(.small)
            .help("Save a copy of this file to your Mac")

            Button {
                replaceFromFileOnMac()
            } label: {
                Label("Replace…", systemImage: "square.and.arrow.down")
            }
            .controlSize(.small)
            .disabled(isSaving)
            .help("Upload a local file from your Mac to overwrite this path on the Watch")

            if isTextEditable {
                Button("Revert") {
                    textContent = originalTextContent
                    rebuildPlistRows()
                }
                .controlSize(.small)
                .disabled(!hasUnsavedChanges || isSaving)

                Button {
                    Task { await saveTextContent() }
                } label: {
                    if isSaving {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("Save to Watch")
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(!hasUnsavedChanges || isSaving)
                .keyboardShortcut("s", modifiers: .command)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private var formatBadge: some View {
        Text(originalFormat)
            .font(.caption2.monospaced())
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.secondary.opacity(0.15), in: Capsule())
            .foregroundStyle(.secondary)
    }

    // MARK: - Body Modes

    @ViewBuilder
    private var editorBody: some View {
        switch editorMode {
        case .structured where isPlist:
            structuredPlistEditor
        case .source where isTextEditable:
            TextEditor(text: $textContent)
                .font(.system(.body, design: .monospaced))
                .onChange(of: textContent) { _, _ in
                    if isPlist { rebuildPlistRows() }
                }
        default:
            hexViewer
        }
    }

    // MARK: - Structured Plist Editor

    private var filteredPlistRows: [PlistKeyRow] {
        let q = plistSearch.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return plistRows }
        return plistRows.filter {
            $0.key.localizedCaseInsensitiveContains(q) ||
            $0.annotation.localizedCaseInsensitiveContains(q) ||
            $0.valueSummary.localizedCaseInsensitiveContains(q)
        }
    }

    private var structuredPlistEditor: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search plist keys, MobileGestalt names, or values…", text: $plistSearch)
                    .textFieldStyle(.plain)

                if hasCacheExtraDictionary() {
                    Picker("Scope", selection: $plistDictSection) {
                        Text("CacheExtra").tag("CacheExtra")
                        Text("Top Level").tag("TopLevel")
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 180)
                    .onChange(of: plistDictSection) { _, _ in
                        rebuildPlistRows()
                    }
                }

                Button {
                    newKeyName = ""
                    newKeyType = "Bool"
                    newKeyBool = true
                    newKeyString = ""
                    newKeyInt = "0"
                    showingAddKeySheet = true
                } label: {
                    Label("Add Key", systemImage: "plus")
                }
                .controlSize(.small)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.quaternary.opacity(0.3))

            Divider()

            List {
                ForEach(filteredPlistRows) { row in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.key)
                                .font(.body.monospaced())
                                .textSelection(.enabled)
                            if !row.annotation.isEmpty {
                                Text(row.annotation)
                                    .font(.caption)
                                    .foregroundStyle(.blue)
                            }
                        }

                        Spacer()

                        Text(row.valueType)
                            .font(.caption2.monospaced())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.14), in: Capsule())
                            .foregroundStyle(.secondary)

                        if let boolVal = row.boolValue {
                            Toggle("", isOn: Binding(
                                get: { boolVal },
                                set: { newVal in
                                    setPlistValue(key: row.key, value: newVal)
                                }
                            ))
                            .labelsHidden()
                            .toggleStyle(.switch)
                        } else if row.stringValue != nil || row.intValue != nil {
                            Button(row.valueSummary) {
                                editValueDraft = row.stringValue ?? row.intValue.map(String.init) ?? ""
                                editingRow = row
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .font(.caption.monospaced())
                        } else {
                            Text(row.valueSummary)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        Button(role: .destructive) {
                            deletePlistKey(row.key)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                        }
                        .buttonStyle(.borderless)
                        .help("Remove key \(row.key)")
                    }
                    .padding(.vertical, 2)
                }
            }
            .listStyle(.inset)
        }
    }

    // MARK: - Hex Viewer

    private var hexViewer: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 16) {
                    Text("Size: \(ByteCountFormatter.string(fromByteCount: Int64(rawData.count), countStyle: .file)) (\(rawData.count) bytes)")
                    if !sha256.isEmpty {
                        Text("SHA-256: \(sha256.prefix(16))…")
                    }
                }
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)

                Text(formatHexDump(rawData, limit: 16_384))
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
        }
        .background(Color(nsColor: .textBackgroundColor))
    }

    // MARK: - Plist Key Add / Edit Sheets

    private var addPlistKeySheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Add Key to \(plistDictSection == "CacheExtra" && hasCacheExtraDictionary() ? "CacheExtra" : "Plist")")
                .font(.headline)

            Form {
                TextField("Key", text: $newKeyName, prompt: Text("MobileGestalt hash or plist key"))
                Picker("Type", selection: $newKeyType) {
                    Text("Boolean").tag("Bool")
                    Text("String").tag("String")
                    Text("Integer").tag("Int")
                }
                if newKeyType == "Bool" {
                    Toggle("Value", isOn: $newKeyBool)
                } else if newKeyType == "String" {
                    TextField("String value", text: $newKeyString)
                } else {
                    TextField("Integer value", text: $newKeyInt)
                }
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("Cancel") { showingAddKeySheet = false }
                Button("Add") {
                    let key = newKeyName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !key.isEmpty else { return }
                    switch newKeyType {
                    case "Bool": setPlistValue(key: key, value: newKeyBool)
                    case "String": setPlistValue(key: key, value: newKeyString)
                    case "Int": setPlistValue(key: key, value: Int(newKeyInt) ?? 0)
                    default: break
                    }
                    showingAddKeySheet = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(newKeyName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(18)
        .frame(width: 420)
    }

    private func editPlistValueSheet(row: PlistKeyRow) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Edit \(row.key)")
                .font(.headline.monospaced())
            if !row.annotation.isEmpty {
                Text(row.annotation)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            TextField("Value (\(row.valueType))", text: $editValueDraft)
                .textFieldStyle(.roundedBorder)
                .font(.body.monospaced())

            HStack {
                Spacer()
                Button("Cancel") { editingRow = nil }
                Button("Apply") {
                    if row.intValue != nil, let parsed = Int(editValueDraft.trimmingCharacters(in: .whitespaces)) {
                        setPlistValue(key: row.key, value: parsed)
                    } else {
                        setPlistValue(key: row.key, value: editValueDraft)
                    }
                    editingRow = nil
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(18)
        .frame(width: 420)
    }

    // MARK: - Networking & Serialization

    private func loadFile() async {
        isLoading = true
        errorMessage = nil
        statusBanner = nil
        defer { isLoading = false }

        do {
            let content = try await store.api.readFile(
                host: watch.host, port: watch.port, pin: watch.profile.pairingPIN,
                path: entry.path, asXML: true
            )
            originalFormat = content.originalFormat
            sha256 = content.sha256
            rawData = content.data

            if isTextEditable, let str = String(data: content.data, encoding: .utf8) {
                textContent = str
                originalTextContent = str
                if isPlist {
                    plistDictSection = hasCacheExtraDictionary() ? "CacheExtra" : "TopLevel"
                    rebuildPlistRows()
                    editorMode = .structured
                } else {
                    editorMode = .source
                }
            } else {
                textContent = ""
                originalTextContent = ""
                plistRows = []
                editorMode = .hex
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func saveTextContent() async {
        isSaving = true
        errorMessage = nil
        statusBanner = nil
        defer { isSaving = false }

        let data = Data(textContent.utf8)
        do {
            _ = try await store.api.writeFile(
                host: watch.host,
                port: watch.port,
                pin: watch.profile.pairingPIN,
                path: entry.path,
                data: data,
                asXML: isPlist,
                targetFormat: isPlist ? originalFormat : ""
            )
            originalTextContent = textContent
            rawData = data
            statusBanner = "Saved \(entry.name) to \(watch.displayName)."
            onSaved()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func downloadToMac() {
        Task {
            do {
                let raw = try await store.api.readFile(
                    host: watch.host, port: watch.port, pin: watch.profile.pairingPIN,
                    path: entry.path, asXML: false
                )
                let panel = NSSavePanel()
                panel.nameFieldStringValue = entry.name
                if panel.runModal() == .OK, let url = panel.url {
                    try raw.data.write(to: url, options: .atomic)
                    statusBanner = "Exported to \(url.lastPathComponent)."
                }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func replaceFromFileOnMac() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }

        Task {
            isSaving = true
            errorMessage = nil
            statusBanner = nil
            defer { isSaving = false }
            do {
                let data = try Data(contentsOf: url)
                _ = try await store.api.writeFile(
                    host: watch.host, port: watch.port, pin: watch.profile.pairingPIN,
                    path: entry.path, data: data, asXML: false, targetFormat: ""
                )
                statusBanner = "Replaced \(entry.name) with \(url.lastPathComponent)."
                await loadFile()
                onSaved()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Plist Helpers

    private func parsedTopLevelDictionary() -> [String: Any]? {
        guard let data = textContent.data(using: .utf8),
              let obj = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let dict = obj as? [String: Any] else {
            return nil
        }
        return dict
    }

    private func hasCacheExtraDictionary() -> Bool {
        parsedTopLevelDictionary()?["CacheExtra"] is [String: Any]
    }

    private func rebuildPlistRows() {
        guard let top = parsedTopLevelDictionary() else {
            plistRows = []
            return
        }
        let target: [String: Any]
        if plistDictSection == "CacheExtra", let extra = top["CacheExtra"] as? [String: Any] {
            target = extra
        } else {
            target = top
        }

        plistRows = target.keys.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }.map { key in
            let value = target[key]!
            let annotation = HermesCatalog.knownMobileGestaltKeys[key] ?? ""
            return makeRow(key: key, value: value, annotation: annotation)
        }
    }

    private func makeRow(key: String, value: Any, annotation: String) -> PlistKeyRow {
        if let num = value as? NSNumber {
            if CFGetTypeID(num) == CFBooleanGetTypeID() {
                let b = num.boolValue
                return PlistKeyRow(id: key, key: key, annotation: annotation, valueType: "Bool", valueSummary: b ? "true" : "false", boolValue: b, stringValue: nil, intValue: nil)
            }
            return PlistKeyRow(id: key, key: key, annotation: annotation, valueType: "Number", valueSummary: "\(num)", boolValue: nil, stringValue: nil, intValue: num.intValue)
        }
        if let str = value as? String {
            return PlistKeyRow(id: key, key: key, annotation: annotation, valueType: "String", valueSummary: str, boolValue: nil, stringValue: str, intValue: nil)
        }
        if let data = value as? Data {
            return PlistKeyRow(id: key, key: key, annotation: annotation, valueType: "Data", valueSummary: "\(data.count) bytes", boolValue: nil, stringValue: nil, intValue: nil)
        }
        if let arr = value as? [Any] {
            return PlistKeyRow(id: key, key: key, annotation: annotation, valueType: "Array", valueSummary: "\(arr.count) items", boolValue: nil, stringValue: nil, intValue: nil)
        }
        if let dict = value as? [String: Any] {
            return PlistKeyRow(id: key, key: key, annotation: annotation, valueType: "Dict", valueSummary: "\(dict.count) keys", boolValue: nil, stringValue: nil, intValue: nil)
        }
        return PlistKeyRow(id: key, key: key, annotation: annotation, valueType: "Value", valueSummary: "\(value)", boolValue: nil, stringValue: nil, intValue: nil)
    }

    private func setPlistValue(key: String, value: Any) {
        guard var top = parsedTopLevelDictionary() else { return }
        if plistDictSection == "CacheExtra", var extra = top["CacheExtra"] as? [String: Any] {
            extra[key] = value
            top["CacheExtra"] = extra
        } else {
            top[key] = value
        }
        commitPlistDictionary(top)
    }

    private func deletePlistKey(_ key: String) {
        guard var top = parsedTopLevelDictionary() else { return }
        if plistDictSection == "CacheExtra", var extra = top["CacheExtra"] as? [String: Any] {
            extra.removeValue(forKey: key)
            top["CacheExtra"] = extra
        } else {
            top.removeValue(forKey: key)
        }
        commitPlistDictionary(top)
    }

    private func commitPlistDictionary(_ dict: [String: Any]) {
        guard let xmlData = try? PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0),
              let xmlString = String(data: xmlData, encoding: .utf8) else {
            errorMessage = "Could not serialize updated property list."
            return
        }
        textContent = xmlString
        rebuildPlistRows()
    }

    private func formatHexDump(_ data: Data, limit: Int) -> String {
        let count = min(data.count, limit)
        var lines: [String] = []
        let bytes = [UInt8](data.prefix(count))
        for offset in stride(from: 0, to: count, by: 16) {
            let chunk = bytes[offset..<min(offset + 16, count)]
            let hexPart = chunk.map { String(format: "%02x", $0) }.joined(separator: " ")
            let paddedHex = hexPart.padding(toLength: 16 * 3 - 1, withPad: " ", startingAt: 0)
            let asciiPart = chunk.map { (32...126).contains($0) ? String(UnicodeScalar($0)) : "." }.joined()
            lines.append(String(format: "%08x  %@  |%@|", offset, paddedHex, asciiPart))
        }
        if data.count > limit {
            lines.append("… truncated (\(data.count - limit) more bytes; use Export to inspect full file)")
        }
        return lines.joined(separator: "\n")
    }
}

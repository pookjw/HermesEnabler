import SwiftUI
import Darwin

@_silgen_name("HFSEnableAllHermesFacesUTF8")
private func HFSEnableAllHermesFacesUTF8() -> UnsafeMutablePointer<CChar>!

@_silgen_name("HFSDisableAllHermesFacesUTF8")
private func HFSDisableAllHermesFacesUTF8() -> UnsafeMutablePointer<CChar>!

@_silgen_name("HFSHotd0gProbe")
private func HFSHotd0gProbe() -> Int32

@_silgen_name("HFSHotd0gProbeReport")
private func HFSHotd0gProbeReport() -> UnsafePointer<CChar>!

struct WaitingForWatchView: View {
    @ObservedObject var watchManager: WatchConnectivityManager

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Image(systemName: "applewatch")
                    .font(.system(size: 40))
                Text("Waiting for Your Apple Watch")
                    .font(.headline)
                Text("Open HermesEnabler2 on your Apple Watch. This screen will update automatically.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .navigationTitle("HermesEnabler")
        }
    }
}

struct FaceSyncView: View {
    @ObservedObject var watchManager: WatchConnectivityManager

    private enum ProbeState: Equatable {
        case testing
        case available(String)
        case unavailable(String)
    }

    @State private var probeState: ProbeState = .testing
    @State private var isEnablingFaces = false
    @State private var isDisablingFaces = false
    @State private var alertMessage = ""
    @State private var showingAlert = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    WatchDeviceCard(watchManager: watchManager)
                    probeSection
                    if case .available = probeState {
                        actionButtons
                    }
                }
                .padding()
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Hermès Faces")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        runProbe()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Check compatibility again")
                    .disabled(probeState == .testing)
                }
            }
        }
        .task {
            runProbe()
        }
        .alert("Hermès Watch Faces", isPresented: $showingAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }

    @ViewBuilder
    private var probeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            switch probeState {
            case .testing:
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Checking if this iPhone can sync watch faces…")
                }
            case .available(let report):
                Label("Ready to Sync", systemImage: "checkmark.circle")
                    .font(.headline)
                Text("You can add or remove Hermès faces from this iPhone. Adding them keeps your current watch face selected.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("Syncing is experimental. Selecting an added Hermès face on a non-Hermès watch can repeatedly restart ClockFace; if the watch reloads or a face shows black, choose another face in the Watch app on your iPhone.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                diagnostics(report)
            case .unavailable(let report):
                Label("Sync Unavailable", systemImage: "exclamationmark.circle")
                    .font(.headline)
                Text("This iPhone can’t sync Hermès faces right now. Check that iCloud Drive is on, then tap the refresh button to try again.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                diagnostics(report)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    private func diagnostics(_ report: String) -> some View {
        DisclosureGroup("Technical Details") {
            Text(verbatim: report)
                .textSelection(.enabled)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                enableAllHermesFaces()
            } label: {
                HStack(spacing: 8) {
                    if isEnablingFaces {
                        ProgressView()
                            .tint(.white)
                    }
                    Label("Add Hermès Faces", systemImage: "sparkles")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .disabled(isEnablingFaces || isDisablingFaces)

            Button {
                disableAllHermesFaces()
            } label: {
                HStack(spacing: 8) {
                    if isDisablingFaces {
                        ProgressView()
                            .tint(.white)
                    }
                    Label("Remove Hermès Faces", systemImage: "xmark.circle")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(isEnablingFaces || isDisablingFaces)
        }
    }

    private func runProbe() {
        probeState = .testing
        watchManager.reportFaceSyncAvailability(nil)
        DispatchQueue.global(qos: .userInitiated).async {
            let available = HFSHotd0gProbe() == 1
            var report = "No probe report."
            if let pointer = HFSHotd0gProbeReport() {
                report = String(cString: pointer)
            }
            if report.isEmpty {
                report = available ? "hotd0g test succeeded." : "hotd0g test failed."
            }
            DispatchQueue.main.async {
                probeState = available ? .available(report) : .unavailable(report)
                watchManager.reportFaceSyncAvailability(available)
            }
        }
    }

    private func enableAllHermesFaces() {
        guard !isEnablingFaces && !isDisablingFaces else { return }
        isEnablingFaces = true
        DispatchQueue.global(qos: .userInitiated).async {
            var message = "We couldn’t confirm whether the faces were added. Check My Faces in the Watch app."
            if let ptr = HFSEnableAllHermesFacesUTF8() {
                message = String(cString: ptr)
                free(ptr)
            }
            DispatchQueue.main.async {
                isEnablingFaces = false
                showMessage(message)
            }
        }
    }

    private func disableAllHermesFaces() {
        guard !isEnablingFaces && !isDisablingFaces else { return }
        isDisablingFaces = true
        DispatchQueue.global(qos: .userInitiated).async {
            var message = "We couldn’t confirm whether the faces were removed. Check My Faces in the Watch app."
            if let ptr = HFSDisableAllHermesFacesUTF8() {
                message = String(cString: ptr)
                free(ptr)
            }
            DispatchQueue.main.async {
                isDisablingFaces = false
                showMessage(message)
            }
        }
    }

    private func showMessage(_ message: String) {
        alertMessage = message
        showingAlert = true
    }
}

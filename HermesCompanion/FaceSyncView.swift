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
                Text("Waiting for Apple Watch Information")
                    .font(.headline)
                Text("Open HermesEnabler on your Apple Watch once so the phone app can read its watchOS build.")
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
                    .accessibilityLabel("Retest hotd0g")
                    .disabled(probeState == .testing)
                }
            }
        }
        .task {
            runProbe()
        }
        .alert("HermesEnabler", isPresented: $showingAlert) {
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
                    Text("Testing hotd0g availability on this iPhone…")
                }
            case .available(let report):
                Label("hotd0g is available", systemImage: "checkmark.shield")
                    .font(.headline)
                Text(report)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("This watchOS build cannot use the MobileGestalt path. Use the face-sync controls below instead. Afterward, restart nanotimekitcompaniond or reboot the iPhone, then keep the watch near and unlocked.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            case .unavailable(let report):
                Label("hotd0g is not available", systemImage: "xmark.shield")
                    .font(.headline)
                Text(report)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("This watchOS build is not supported by MobileGestalt, and this iPhone cannot use the face-sync fallback.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 20)
        )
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
                    Label("Enable All Hermès Faces", systemImage: "sparkles")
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
                    Label("Disable Hermès Faces", systemImage: "xmark.circle")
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
            }
        }
    }

    private func enableAllHermesFaces() {
        guard !isEnablingFaces && !isDisablingFaces else { return }
        isEnablingFaces = true
        DispatchQueue.global(qos: .userInitiated).async {
            var message = "Unknown error."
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
            var message = "Unknown error."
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

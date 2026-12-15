import SwiftUI

struct TweaksView: View {
    let store: WatchStore
    let watch: ManagedWatch

    @State private var searchText = ""

    private var values: WatchTweaksValues {
        watch.tweaks?.values ?? WatchTweaksValues()
    }

    private var controlsDisabled: Bool {
        !watch.isOnline || watch.needsAuthentication || !watch.hasInitialBackup || watch.isLoading
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if !watch.isOnline {
                    ContentUnavailableView(
                        "Watch Offline",
                        systemImage: "wifi.slash",
                        description: Text("Connect \(watch.displayName) to inspect and apply MobileGestalt tweaks.")
                    )
                    .padding(.top, 40)
                } else {
                    if !watch.hasInitialBackup && !watch.needsAuthentication {
                        initialBackupCallout
                    }

                    // Search bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)
                        TextField("Filter tweaks & presets…", text: $searchText)
                            .textFieldStyle(.plain)
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(8)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))

                    // Presets section
                    presetsSection

                    // Individual Tweak Categories
                    watchFacesSection
                    displaySection
                    controlsAndVoiceSection
                    sensorsAndWorkoutsSection
                    intelligenceAndRegionSection
                }
            }
            .padding(24)
        }
    }

    // MARK: - Initial Backup Guard

    private var initialBackupCallout: some View {
        HStack(spacing: 14) {
            Image(systemName: "exclamationmark.shield.fill")
                .font(.title2)
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text("Initial MobileGestalt Backup Required")
                    .font(.headline)
                Text("Create an immutable original backup on the watch (also archived automatically to your Mac) before applying any tweaks or presets.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Create Initial Backup") {
                Task { await store.createBackup(on: watch, initial: true) }
            }
            .buttonStyle(.borderedProminent)
            .disabled(watch.isLoading)
        }
        .padding(14)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Presets

    private var presetsSection: some View {
        let filtered = HermesCatalog.presets.filter { matches($0.title) || matches($0.subtitle) }
        return Group {
            if !filtered.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("One-Click Presets")
                        .font(.title3.bold())

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 12)], spacing: 12) {
                        ForEach(filtered) { preset in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: preset.icon)
                                        .font(.title3)
                                        .foregroundStyle(Color.accentColor)
                                    Text(preset.title)
                                        .font(.headline)
                                    Spacer()
                                }
                                Text(preset.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 4)
                                Button("Apply Preset") {
                                    Task { await store.applyPreset(on: watch, preset: preset) }
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                                .disabled(controlsDisabled)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }
        }
    }

    // MARK: - Watch Faces

    private var watchFacesSection: some View {
        GroupBox("Watch Faces") {
            VStack(alignment: .leading, spacing: 10) {
                tweakToggle("Hermès Watch Faces", subtitle: "DeviceBrand = 1 (fuKL2rMywRgQF1wowOA/cg)", key: "hermes", isOn: values.hermes)
                Divider()
                tweakToggle("Ultra Watch Faces", subtitle: "main-screen-class (fdh+s6j3VijuyrK7xLjd7g)", key: "ultraFaces", isOn: values.ultraFaces)

                if watch.tweaks?.supportsLargerUltraFaceLayout == true && values.ultraFaces {
                    Divider()
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Ultra Face Layout Class")
                                .font(.body)
                            Text("Class 29 (standard Ultra) or Class 38 (larger Ultra layout)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Picker("", selection: Binding(
                            get: { values.ultraFaceClass },
                            set: { newClass in
                                guard newClass != values.ultraFaceClass else { return }
                                Task { await store.applyTweak(on: watch, key: "ultraFaceClass", value: newClass) }
                            }
                        )) {
                            Text("Class 29").tag(29)
                            Text("Class 38").tag(38)
                        }
                        .labelsHidden()
                        .frame(width: 140)
                        .disabled(controlsDisabled)
                    }
                }
            }
            .padding(8)
        }
    }

    // MARK: - Display & Resolution

    private var displaySection: some View {
        GroupBox("Display & Screen Resolution") {
            VStack(alignment: .leading, spacing: 10) {
                tweakToggle("Always-On Display", subtitle: "DeviceSupportsAlwaysOnDisplay & AlwaysOnTime", key: "aod", isOn: values.aod)
                Divider()
                tweakToggle("AOD 1 Hz Seconds", subtitle: "DeviceSupportsAlwaysOnDisplayFlipbook", key: "aodSeconds", isOn: values.aodSeconds)
                Divider()
                tweakToggle("AOD Vibrancy", subtitle: "DeviceSupportsAODVibrancy", key: "aodVibrancy", isOn: values.aodVibrancy)
                Divider()
                tweakToggle("Periodic Ambient Light Updates", subtitle: "DeviceSupportsPeriodicALSUpdates", key: "periodicALSUpdates", isOn: values.periodicALSUpdates)
                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Reported Screen Resolution")
                            .font(.body)
                        Text(values.screenWidth > 0 ? "Current: \(values.screenWidth) × \(values.screenHeight) px\(values.resolutionOverridden ? " (Overridden)" : "")" : "Unavailable")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Menu {
                        ForEach(HermesCatalog.resolutionPresets) { preset in
                            Button("\(preset.title) (\(preset.width) × \(preset.height))") {
                                Task { await store.applyScreenResolution(on: watch, width: preset.width, height: preset.height) }
                            }
                        }
                        Divider()
                        Button("Restore Original Resolution") {
                            Task { await store.applyScreenResolution(on: watch, width: 0, height: 0) }
                        }
                    } label: {
                        Text(values.screenWidth > 0 ? "\(values.screenWidth) × \(values.screenHeight)" : "Choose Preset")
                    }
                    .frame(width: 160)
                    .disabled(controlsDisabled)
                }
            }
            .padding(8)
        }
    }

    // MARK: - Controls & Voice

    private var controlsAndVoiceSection: some View {
        GroupBox("Controls & Voice") {
            VStack(alignment: .leading, spacing: 10) {
                tweakToggle("Action Button", subtitle: "WatchAppButtonCapability", key: "actionButton", isOn: values.actionButton)
                Divider()
                tweakToggle("Double Tap", subtitle: "DeviceSupportsElton", key: "doubleTap", isOn: values.doubleTap)
                Divider()
                tweakToggle("On-Screen Keyboard", subtitle: "WatchKeyboardCapability", key: "watchKeyboard", isOn: values.watchKeyboard)
                Divider()
                tweakToggle("Raise Wrist to Wake", subtitle: "SupportsRotateToWake", key: "rotateToWake", isOn: values.rotateToWake)
                Divider()
                tweakToggle("Raise to Speak", subtitle: "DeviceSupportsRaiseToSpeak", key: "raiseToSpeak", isOn: values.raiseToSpeak)
                Divider()
                tweakToggle("Siri Listening Capability", subtitle: "DeviceSupportsAlwaysListening", key: "alwaysListening", isOn: values.alwaysListening)
                Divider()
                tweakToggle(
                    "Watch Speaker Playback Override",
                    subtitle: "DeviceSupportsWatchSpeakerPlayback",
                    key: "watchSpeakerPlayback",
                    isOn: values.watchSpeakerPlayback,
                    extraDisabled: watch.tweaks?.watchSpeakerPlaybackAvailable == false
                )
            }
            .padding(8)
        }
    }

    // MARK: - Sensors & Workouts

    private var sensorsAndWorkoutsSection: some View {
        GroupBox("Sensors, Health & Workouts") {
            VStack(alignment: .leading, spacing: 10) {
                tweakToggle("Depth Sensor", subtitle: "DeviceSupportsAbsoluteDepth", key: "depth", isOn: values.depth)
                Divider()
                tweakToggle("Absolute Altimeter", subtitle: "DeviceSupportsAbsoluteAltimeter", key: "absoluteAltimeter", isOn: values.absoluteAltimeter)
                Divider()
                tweakToggle("Always-On Compass", subtitle: "DeviceSupportsAlwaysOnCompass", key: "alwaysOnCompass", isOn: values.alwaysOnCompass)
                Divider()
                tweakToggle("Compass Orienteering", subtitle: "DeviceSupportsCompassOrienteering", key: "compassOrienteering", isOn: values.compassOrienteering)
                Divider()
                tweakToggle("Continuous Heart Rate", subtitle: "DeviceSupportsContinuousHeartRate", key: "continuousHeartRate", isOn: values.continuousHeartRate)
                Divider()
                tweakToggle("Noise Exposure", subtitle: "DeviceSupportsEnvironmentalDosimetry", key: "environmentalDosimetry", isOn: values.environmentalDosimetry)
                Divider()
                tweakToggle("Battery Information", subtitle: "DeviceSupportsBatteryInformation", key: "batteryInformation", isOn: values.batteryInformation)
                Divider()
                tweakToggle("Swimming Workouts", subtitle: "DeviceSupportsSwimmingWorkouts", key: "swimmingWorkouts", isOn: values.swimmingWorkouts)
            }
            .padding(8)
        }
    }

    // MARK: - Intelligence & Region

    private var intelligenceAndRegionSection: some View {
        GroupBox("Siri, Intelligence & Region") {
            VStack(alignment: .leading, spacing: 10) {
                tweakToggle("Apple Intelligence / Siri AI", subtitle: "A62OafQ85EJAiiqKn4agtg", key: "appleIntelligence", isOn: values.appleIntelligence)
                Divider()
                tweakToggle("On-Device Siri", subtitle: "K/R1GfGfCkXvEhaPS2Vrng", key: "onDeviceSiri", isOn: values.onDeviceSiri)
                Divider()
                tweakToggle("Audio Intelligence", subtitle: "rb2tKZxlj0Gm2tBmUQSLqQ", key: "audioIntelligence", isOn: values.audioIntelligence)
                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Region Code")
                        Text("h63QSdBCiT/z0WU6rdQv6Q (current: \(values.regionCode.isEmpty ? "Unchanged" : values.regionCode))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker("", selection: Binding(
                        get: { values.regionCode },
                        set: { code in
                            guard !code.isEmpty, code != values.regionCode else { return }
                            Task { await store.applyTweak(on: watch, key: "regionCode", value: code) }
                        }
                    )) {
                        Text("Unchanged").tag("")
                        ForEach(HermesCatalog.regionOptions) { opt in
                            Text("\(opt.title) (\(opt.regionCode))").tag(opt.regionCode)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 210)
                    .disabled(controlsDisabled)
                }

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sales Region Suffix")
                        Text("zHeENZu+wbg7PUprwNwBWg (current: \(values.salesRegion.isEmpty ? "Unchanged" : values.salesRegion))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker("", selection: Binding(
                        get: { values.salesRegion },
                        set: { suffix in
                            guard !suffix.isEmpty, suffix != values.salesRegion else { return }
                            Task { await store.applyTweak(on: watch, key: "salesRegion", value: suffix) }
                        }
                    )) {
                        Text("Unchanged").tag("")
                        ForEach(HermesCatalog.regionOptions) { opt in
                            Text("\(opt.title) (\(opt.salesSuffix))").tag(opt.salesSuffix)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 210)
                    .disabled(controlsDisabled)
                }
            }
            .padding(8)
        }
    }

    // MARK: - Helpers

    private func matches(_ text: String) -> Bool {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return q.isEmpty || text.localizedCaseInsensitiveContains(q)
    }

    @ViewBuilder
    private func tweakToggle(
        _ title: String,
        subtitle: String,
        key: String,
        isOn: Bool,
        extraDisabled: Bool = false
    ) -> some View {
        if matches(title) || matches(subtitle) || matches(key) {
            Toggle(isOn: Binding(
                get: { isOn },
                set: { newValue in
                    Task { await store.applyTweak(on: watch, key: key, value: newValue) }
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)
            .disabled(controlsDisabled || extraDisabled)
        }
    }
}

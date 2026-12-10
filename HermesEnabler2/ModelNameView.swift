import SwiftUI

struct ModelNameView: View {
    let model: ContentModel

    @State private var marketingProductName = ""
    @State private var status = ""
    @State private var osProductName = ""
    @State private var osProductNameStatus = ""
    @State private var artworkScaleFactor = 2
    @State private var artworkScaleStatus = ""

    var body: some View {
        List {
            Section("Model Name") {
                TextField("Custom model name", text: $marketingProductName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()

                Button("Apply Model Name") {
                    var error: NSString?
                    if BQSetMarketingProductNameOverride(marketingProductName, &error) {
                        marketingProductName = (BQGetMarketingProductNameOverride(nil) as String?) ?? ""
                        status = "Name saved. Restart the watch to reload Settings."
                    } else {
                        status = (error as String?) ?? "Could not update the model name."
                    }
                }
                .disabled(marketingProductName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button("Restore Original Model Name", role: .destructive) {
                    var error: NSString?
                    if BQRestoreMarketingProductNameOverride(&error) {
                        marketingProductName = (BQGetMarketingProductNameOverride(nil) as String?) ?? ""
                        status = "Original model name override restored. Restart the watch to reload Settings."
                    } else {
                        status = (error as String?) ?? "Could not restore the original model name."
                    }
                }
            }

            Section("OS Product Name (Experimental)") {
                TextField("Custom OS product name", text: $osProductName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()

                Button("Apply OS Product Name") {
                    var error: NSString?
                    if BQSetOSProductName(osProductName, &error) {
                        osProductName = (BQGetOSProductName(nil) as String?) ?? ""
                        osProductNameStatus = "OS product name saved. Restart the watch to reload it."
                    } else {
                        osProductNameStatus = (error as String?) ?? "Could not update the OS product name."
                    }
                }
                .disabled(osProductName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button("Restore Original OS Product Name", role: .destructive) {
                    var error: NSString?
                    if BQRestoreOSProductName(&error) {
                        osProductName = (BQGetOSProductName(nil) as String?) ?? ""
                        osProductNameStatus = "Original OS product name restored. Restart the watch to reload it."
                    } else {
                        osProductNameStatus = (error as String?) ?? "Could not restore the original OS product name."
                    }
                }


            }

            Section("Artwork Scale Factor") {
                Picker("Scale Factor", selection: $artworkScaleFactor) {
                    ForEach(1...3, id: \.self) { value in
                        Text("\(value)×").tag(value)
                    }
                }

                Button("Apply Artwork Scale Factor") {
                    var error: NSString?
                    if BQSetArtworkDeviceScaleFactor(artworkScaleFactor, &error) {
                        artworkScaleStatus = "Scale factor saved. Restart the watch to reload it."
                    } else {
                        artworkScaleStatus = (error as String?) ?? "Could not update the artwork scale factor."
                    }
                }

                Button("Restore Original Scale Factor", role: .destructive) {
                    var error: NSString?
                    if BQRestoreArtworkDeviceScaleFactor(&error) {
                        var originalScale = 2
                        if BQGetArtworkDeviceScaleFactor(&originalScale, nil) {
                            artworkScaleFactor = originalScale
                        }
                        artworkScaleStatus = "Original scale factor restored. Restart the watch to reload it."
                    } else {
                        artworkScaleStatus = (error as String?) ?? "Could not restore the original scale factor."
                    }
                }

                Text("Your backup has a scale factor of 2. Changing it may affect artwork sizing or clarity; it does not change the physical display resolution.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if !artworkScaleStatus.isEmpty {
                    Text(artworkScaleStatus)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

        }
        .navigationTitle("Model Name")
        .disabled(!model.hasBackup)
        .onAppear {
            marketingProductName = (BQGetMarketingProductNameOverride(nil) as String?) ?? ""
            osProductName = (BQGetOSProductName(nil) as String?) ?? ""
            var currentScale = 2
            if BQGetArtworkDeviceScaleFactor(&currentScale, nil) {
                artworkScaleFactor = currentScale
            }
        }
    }
}

import SwiftUI

struct BackupView: View {
    let model: ContentModel
    @State private var server = WatchHTTPServer.shared

    var body: some View {
        List {
            if !model.hasBackup {
                Section("First Launch") {
                    Text("An initial MobileGestalt backup is required before using any feature. It will be kept as the original and cannot be overwritten here.")
                        .font(.footnote)

                    Button("Create Initial Backup") {
                        model.perform(.backup)
                    }
                }

                Section("Mac Remote") {
                    NavigationLink { RemoteServerView() } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Label("Mac Server", systemImage: "laptopcomputer")
                                Spacer()
                                Circle()
                                    .fill(server.isRunning ? Color.green : Color.secondary)
                                    .frame(width: 8, height: 8)
                            }
                            if server.isRunning && server.requireAuth {
                                Text("PIN: \(server.pairingPIN)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            } else {
                Section("Create Backup") {
                    Button("Back Up Current MG") {
                        model.perform(.manualBackup)
                    }

                    Text("Every MG write and restore also creates an automatic backup first.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Backup Library") {
                if model.backups.isEmpty {
                    Text("No backups available.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(model.backups) { backup in
                        Button {
                            model.selectedBackupID = backup.id
                            model.showRestoreConfirmation = true
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(LocalizedStringKey(backup.kind + " Backup"))
                                        .font(.body)
                                    Spacer()
                                    if backup.kind == "External" {
                                        Text("IMPORTED")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(.blue)
                                    }
                                }

                                Text(backup.date.formatted(
                                    date: .abbreviated,
                                    time: .shortened
                                ))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }

            Section("Status") {
                Text(LocalizedStringKey(model.message))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("MG Backups")
        .onAppear {
            model.refreshBackups()
        }
    }
}

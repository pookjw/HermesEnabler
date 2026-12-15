import SwiftUI

struct RemoteServerView: View {
    @State private var server = WatchHTTPServer.shared

    var body: some View {
        List {
            Section("Server") {
                Toggle("Mac Remote Server", isOn: Binding(
                    get: { server.isRunning },
                    set: { on in
                        if on { server.start() } else { server.stop() }
                    }
                ))
                LabeledContent("Status", value: server.isRunning ? "Online" : "Stopped")
                if server.port > 0 {
                    LabeledContent("Port", value: "\(server.port)")
                }
                if !server.serviceName.isEmpty {
                    LabeledContent("Bonjour", value: server.serviceName)
                }
                if let primaryIP = server.ipAddresses.first {
                    LabeledContent("IP", value: primaryIP)
                }
            }

            Section("Pairing Security") {
                Toggle("Require PIN", isOn: Binding(
                    get: { server.requireAuth },
                    set: { server.requireAuth = $0 }
                ))
                if server.requireAuth {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Pairing PIN")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(server.pairingPIN)
                            .font(.title3.monospacedDigit().bold())
                    }
                    Button("New PIN") {
                        server.regeneratePIN()
                    }
                }
            }

            Section("Activity") {
                LabeledContent("Requests", value: "\(server.requestCount)")
                Text(server.lastRequestSummary)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button("Refresh Network") {
                    server.refreshNetworkAddresses()
                }
            }
        }
        .navigationTitle("Mac Remote")
        .onAppear {
            server.refreshNetworkAddresses()
        }
    }
}

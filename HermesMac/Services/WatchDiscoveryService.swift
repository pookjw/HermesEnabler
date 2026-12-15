import Foundation
import Network

struct DiscoveredWatchEndpoint: Identifiable, Equatable, Sendable {
    let id: String // watchId from TXT record, falling back to Bonjour service name
    let bonjourName: String
    let host: String
    let port: UInt16
    let hardwareIdentifier: String
    let systemVersion: String
    let build: String
    let requiresAuth: Bool
}

@MainActor
final class WatchDiscoveryService {
    static let bonjourType = "_hermesenabler._tcp"

    var onUpdate: (([DiscoveredWatchEndpoint]) -> Void)?
    var onStatusChange: ((String) -> Void)?

    private var browser: NWBrowser?
    private let queue = DispatchQueue(label: "com.hermesenabler.mac.bonjour", qos: .userInitiated)
    private var resolvedByKey: [String: DiscoveredWatchEndpoint] = [:]
    private var activeResolutions: [String: NWConnection] = [:]

    func start() {
        stop()
        let descriptor = NWBrowser.Descriptor.bonjourWithTXTRecord(type: Self.bonjourType, domain: nil)
        let params = NWParameters()
        params.includePeerToPeer = true

        let newBrowser = NWBrowser(for: descriptor, using: params)
        newBrowser.stateUpdateHandler = { [weak self] state in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch state {
                case .ready:
                    self.onStatusChange?("Scanning for Apple Watches via Bonjour…")
                case .failed(let error):
                    self.onStatusChange?("Bonjour error: \(error.localizedDescription)")
                case .waiting(let error):
                    self.onStatusChange?("Waiting for network: \(error.localizedDescription)")
                case .cancelled:
                    self.onStatusChange?("Discovery stopped")
                default:
                    break
                }
            }
        }

        newBrowser.browseResultsChangedHandler = { [weak self] results, _ in
            Task { @MainActor [weak self] in
                self?.processResults(results)
            }
        }

        self.browser = newBrowser
        onStatusChange?("Starting Bonjour discovery…")
        newBrowser.start(queue: queue)
    }

    func stop() {
        browser?.cancel()
        browser = nil
        for conn in activeResolutions.values {
            conn.cancel()
        }
        activeResolutions.removeAll()
        resolvedByKey.removeAll()
        onUpdate?([])
    }

    func restart() {
        start()
    }

    private func processResults(_ results: Set<NWBrowser.Result>) {
        var currentKeys = Set<String>()

        for result in results {
            guard case let .service(name, type, domain, _) = result.endpoint else { continue }
            let serviceKey = "\(name).\(type).\(domain)"
            currentKeys.insert(serviceKey)

            let txt = extractTXT(from: result.metadata)
            let watchID = txt["id"] ?? name
            let model = txt["model"] ?? "Watch"
            let os = txt["os"] ?? ""
            let build = txt["build"] ?? ""
            let requiresAuth = (txt["auth"] ?? "1") != "0"

            if let existing = resolvedByKey[serviceKey] {
                let updated = DiscoveredWatchEndpoint(
                    id: watchID,
                    bonjourName: name,
                    host: existing.host,
                    port: existing.port,
                    hardwareIdentifier: model,
                    systemVersion: os,
                    build: build,
                    requiresAuth: requiresAuth
                )
                if updated != existing {
                    resolvedByKey[serviceKey] = updated
                    emitList()
                }
            } else {
                resolveEndpoint(
                    result.endpoint,
                    serviceKey: serviceKey,
                    watchID: watchID,
                    bonjourName: name,
                    model: model,
                    os: os,
                    build: build,
                    requiresAuth: requiresAuth
                )
            }
        }

        let staleKeys = Set(resolvedByKey.keys).subtracting(currentKeys)
        if !staleKeys.isEmpty {
            for key in staleKeys {
                resolvedByKey.removeValue(forKey: key)
                activeResolutions[key]?.cancel()
                activeResolutions.removeValue(forKey: key)
            }
            emitList()
        }
    }

    private func resolveEndpoint(
        _ endpoint: NWEndpoint,
        serviceKey: String,
        watchID: String,
        bonjourName: String,
        model: String,
        os: String,
        build: String,
        requiresAuth: Bool
    ) {
        activeResolutions[serviceKey]?.cancel()
        let params = NWParameters.tcp
        params.includePeerToPeer = true
        let connection = NWConnection(to: endpoint, using: params)
        activeResolutions[serviceKey] = connection

        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                let resolved = connection.currentPath?.remoteEndpoint
                connection.cancel()
                guard case let .hostPort(host, port) = resolved else { return }
                let hostString = Self.formatHost(host)
                let portValue = port.rawValue
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.activeResolutions.removeValue(forKey: serviceKey)
                    self.resolvedByKey[serviceKey] = DiscoveredWatchEndpoint(
                        id: watchID,
                        bonjourName: bonjourName,
                        host: hostString,
                        port: portValue,
                        hardwareIdentifier: model,
                        systemVersion: os,
                        build: build,
                        requiresAuth: requiresAuth
                    )
                    self.emitList()
                }
            case .failed, .cancelled:
                Task { @MainActor [weak self] in
                    self?.activeResolutions.removeValue(forKey: serviceKey)
                }
            default:
                break
            }
        }
        connection.start(queue: queue)
    }

    private func emitList() {
        let sorted = resolvedByKey.values.sorted {
            $0.bonjourName.localizedCaseInsensitiveCompare($1.bonjourName) == .orderedAscending
        }
        onUpdate?(sorted)
    }

    private func extractTXT(from metadata: NWBrowser.Result.Metadata) -> [String: String] {
        guard case let .bonjour(record) = metadata else { return [:] }
        var dict: [String: String] = [:]
        for key in ["id", "model", "os", "build", "proto", "auth"] {
            if let val = record[key] {
                dict[key] = val
            }
        }
        return dict
    }

    private nonisolated static func formatHost(_ host: NWEndpoint.Host) -> String {
        switch host {
        case .ipv4(let addr):
            return "\(addr)"
        case .ipv6(let addr):
            let raw = "\(addr)"
            if let percent = raw.firstIndex(of: "%") {
                return String(raw[..<percent])
            }
            return raw
        case .name(let hostname, _):
            return hostname
        @unknown default:
            return "\(host)"
        }
    }
}

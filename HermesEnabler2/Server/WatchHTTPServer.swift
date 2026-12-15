import Foundation
import Network
import Observation
import WatchKit

@Observable
final class WatchHTTPServer {
    static let shared = WatchHTTPServer()
    static let bonjourServiceType = "_hermesenabler._tcp"

    private static let pinStorageKey = "HermesRemotePairingPIN"
    private static let requireAuthStorageKey = "HermesRemoteRequireAuth"
    private static let autoStartStorageKey = "HermesRemoteAutoStart"

    var isRunning = false
    var port: UInt16 = 0
    var serviceName = ""
    var ipAddresses: [String] = []
    var pairingPIN: String
    var requireAuth: Bool {
        didSet {
            UserDefaults.standard.set(requireAuth, forKey: Self.requireAuthStorageKey)
            if isRunning { restart() }
        }
    }
    var statusMessage = "Stopped"
    var lastRequestSummary = "No requests yet"
    var requestCount = 0

    var onRemoteMutation: (() -> Void)?

    private var listener: NWListener?
    private nonisolated let networkQueue = DispatchQueue(label: "com.hermesenabler.watch.http", qos: .userInitiated)
    private var apiHandler: WatchAPIHandler?

    private init() {
        let defaults = UserDefaults.standard
        if let saved = defaults.string(forKey: Self.pinStorageKey), saved.count == 6 {
            self.pairingPIN = saved
        } else {
            let generated = Self.generatePIN()
            defaults.set(generated, forKey: Self.pinStorageKey)
            self.pairingPIN = generated
        }
        if defaults.object(forKey: Self.requireAuthStorageKey) == nil {
            defaults.set(true, forKey: Self.requireAuthStorageKey)
        }
        self.requireAuth = defaults.bool(forKey: Self.requireAuthStorageKey)
        self.ipAddresses = WatchDeviceIdentity.localIPAddresses()
    }

    static func generatePIN() -> String {
        String(format: "%06d", Int.random(in: 0...999_999))
    }

    func regeneratePIN() {
        let next = Self.generatePIN()
        pairingPIN = next
        UserDefaults.standard.set(next, forKey: Self.pinStorageKey)
        UserDefaults.standard.synchronize()
        syncAuthBox()
    }

    func refreshNetworkAddresses() {
        ipAddresses = WatchDeviceIdentity.localIPAddresses()
    }

    func start(preferredPort: UInt16 = 0) {
        guard listener == nil else { return }
        refreshNetworkAddresses()

        let watchName = WKInterfaceDevice.current().name
        let deviceSnapshot = WatchAPIHandler.DeviceSnapshot(
            watchID: WatchDeviceIdentity.persistentWatchID,
            deviceName: watchName,
            model: WKInterfaceDevice.current().model,
            localizedModel: WKInterfaceDevice.current().localizedModel,
            systemName: WKInterfaceDevice.current().systemName,
            systemVersion: WKInterfaceDevice.current().systemVersion,
            hardwareIdentifier: WatchDeviceIdentity.hardwareIdentifier(),
            build: WatchDeviceIdentity.systemBuild()
        )

        let authBox = AuthBox(required: requireAuth, pin: pairingPIN)
        let handler = WatchAPIHandler(
            authProvider: { authBox.snapshot() },
            deviceSnapshotProvider: { deviceSnapshot },
            onMutation: { [weak self] in
                Task { @MainActor [weak self] in
                    self?.onRemoteMutation?()
                }
            }
        )
        self.apiHandler = handler
        self.authBox = authBox

        do {
            let params = NWParameters.tcp
            params.allowLocalEndpointReuse = true
            let newListener: NWListener
            if preferredPort > 0, let nwPort = NWEndpoint.Port(rawValue: preferredPort) {
                newListener = try NWListener(using: params, on: nwPort)
            } else {
                newListener = try NWListener(using: params)
            }

            let txt = makeTXTRecord(snapshot: deviceSnapshot, requiresAuth: requireAuth)
            let advertisedName = watchName.isEmpty ? "Apple Watch" : watchName
            newListener.service = NWListener.Service(
                name: advertisedName,
                type: Self.bonjourServiceType,
                domain: nil,
                txtRecord: txt
            )
            self.serviceName = advertisedName

            newListener.stateUpdateHandler = { [weak self] state in
                let boundPort = newListener.port?.rawValue ?? 0
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    switch state {
                    case .ready:
                        self.port = boundPort
                        self.isRunning = true
                        self.ipAddresses = WatchDeviceIdentity.localIPAddresses()
                        self.statusMessage = "Advertising via Bonjour on port \(self.port)"
                        BQLog("Watch HTTP server ready on port %u (Bonjour: %@)", UInt32(self.port), Self.bonjourServiceType)
                    case .failed(let error):
                        self.isRunning = false
                        self.port = 0
                        self.statusMessage = "Server error: \(error.localizedDescription)"
                        BQLog("Watch HTTP server failed: %@", error.localizedDescription)
                        self.listener?.cancel()
                        self.listener = nil
                    case .cancelled:
                        self.isRunning = false
                        self.port = 0
                        self.statusMessage = "Stopped"
                    case .waiting(let error):
                        self.statusMessage = "Waiting: \(error.localizedDescription)"
                    default:
                        break
                    }
                }
            }

            newListener.newConnectionHandler = { [weak self] connection in
                self?.handleIncomingConnection(connection, handler: handler)
            }

            self.listener = newListener
            self.statusMessage = "Starting server…"
            newListener.start(queue: networkQueue)
        } catch {
            statusMessage = "Could not start server: \(error.localizedDescription)"
            isRunning = false
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
        isRunning = false
        port = 0
        statusMessage = "Stopped"
    }

    func restart() {
        stop()
        start()
    }

    private var authBox: AuthBox?

    func syncAuthBox() {
        authBox?.update(required: requireAuth, pin: pairingPIN)
    }

    private func makeTXTRecord(snapshot: WatchAPIHandler.DeviceSnapshot, requiresAuth: Bool) -> NWTXTRecord {
        var txt = NWTXTRecord()
        txt["id"] = snapshot.watchID
        txt["model"] = snapshot.hardwareIdentifier
        txt["os"] = snapshot.systemVersion
        txt["build"] = snapshot.build
        txt["proto"] = "1"
        txt["auth"] = requiresAuth ? "1" : "0"
        return txt
    }

    // MARK: - Connection Handling

    private nonisolated func handleIncomingConnection(_ connection: NWConnection, handler: WatchAPIHandler) {
        connection.start(queue: networkQueue)
        let buffer = ConnectionBuffer()
        receiveNextChunk(connection: connection, buffer: buffer, handler: handler)
    }

    private nonisolated func receiveNextChunk(
        connection: NWConnection,
        buffer: ConnectionBuffer,
        handler: WatchAPIHandler
    ) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [weak self] data, _, isComplete, error in
            guard let self else {
                connection.cancel()
                return
            }
            if let data, !data.isEmpty {
                buffer.append(data)
            }

            if buffer.data.count > 33 * 1024 * 1024 {
                self.sendAndClose(connection, response: .error("Payload too large.", status: 413))
                return
            }

            switch WatchHTTPParser.tryParse(buffer.data) {
            case .complete(let request):
                let workQueue = BQWorkQueue()
                workQueue.async {
                    let response = handler.handle(request)
                    let summary = "\(request.method) \(request.path) → \(response.statusCode)"
                    Task { @MainActor [weak self] in
                        self?.requestCount += 1
                        self?.lastRequestSummary = summary
                    }
                    self.sendAndClose(connection, response: response)
                }
            case .invalid(let reason):
                self.sendAndClose(connection, response: .error(reason, status: 400))
            case .incomplete:
                if let error {
                    BQLog("HTTP receive error: %@", error.localizedDescription)
                    connection.cancel()
                } else if isComplete {
                    connection.cancel()
                } else {
                    self.receiveNextChunk(connection: connection, buffer: buffer, handler: handler)
                }
            }
        }
    }

    private nonisolated func sendAndClose(_ connection: NWConnection, response: WatchHTTPResponse) {
        let payload = response.serialize()
        connection.send(content: payload, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}

// MARK: - Thread-Safe Helpers

private nonisolated final class AuthBox: @unchecked Sendable {
    private let lock = NSLock()
    private var required: Bool
    private var pin: String

    init(required: Bool, pin: String) {
        self.required = required
        self.pin = pin
    }

    func update(required: Bool, pin: String) {
        lock.lock()
        self.required = required
        self.pin = pin
        lock.unlock()
    }

    func snapshot() -> (required: Bool, pin: String) {
        lock.lock()
        let pair = (required, pin)
        lock.unlock()
        return pair
    }
}

private nonisolated final class ConnectionBuffer: @unchecked Sendable {
    var data = Data()
    func append(_ chunk: Data) {
        data.append(chunk)
    }
}

// MARK: - HTTP/1.1 Parser

nonisolated enum WatchHTTPParseResult {
    case incomplete
    case invalid(String)
    case complete(WatchHTTPRequest)
}

nonisolated enum WatchHTTPParser {
    private static let separator = Data([0x0D, 0x0A, 0x0D, 0x0A]) // \r\n\r\n

    static func tryParse(_ buffer: Data) -> WatchHTTPParseResult {
        guard let headerRange = buffer.range(of: separator) else {
            return buffer.count > 65_536 ? .invalid("Header section too large.") : .incomplete
        }

        let headerData = buffer.subdata(in: buffer.startIndex..<headerRange.lowerBound)
        guard let headerText = String(data: headerData, encoding: .utf8) else {
            return .invalid("Malformed HTTP headers.")
        }

        let lines = headerText.components(separatedBy: "\r\n")
        guard let requestLine = lines.first else {
            return .invalid("Missing request line.")
        }

        let parts = requestLine.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
        guard parts.count >= 2 else {
            return .invalid("Malformed request line.")
        }

        let method = String(parts[0]).uppercased()
        let rawTarget = String(parts[1])

        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
            let val = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            headers[key] = val
        }

        let contentLength = Int(headers["content-length"] ?? "0") ?? 0
        guard contentLength >= 0 else {
            return .invalid("Invalid Content-Length.")
        }

        let bodyStart = headerRange.upperBound
        let availableBody = buffer.count - buffer.distance(from: buffer.startIndex, to: bodyStart)
        guard availableBody >= contentLength else {
            return .incomplete
        }

        let bodyEnd = buffer.index(bodyStart, offsetBy: contentLength)
        let body = buffer.subdata(in: bodyStart..<bodyEnd)

        let (path, queryItems) = parseTarget(rawTarget)
        return .complete(WatchHTTPRequest(
            method: method,
            rawTarget: rawTarget,
            path: path,
            queryItems: queryItems,
            headers: headers,
            body: body
        ))
    }

    private static func parseTarget(_ rawTarget: String) -> (String, [String: String]) {
        guard let components = URLComponents(string: "http://localhost" + rawTarget) else {
            let split = rawTarget.split(separator: "?", maxSplits: 1)
            let path = String(split.first ?? "/").removingPercentEncoding ?? "/"
            return (path, [:])
        }
        let path = components.path.isEmpty ? "/" : components.path
        var query: [String: String] = [:]
        for item in components.queryItems ?? [] {
            query[item.name] = item.value ?? ""
        }
        return (path, query)
    }
}

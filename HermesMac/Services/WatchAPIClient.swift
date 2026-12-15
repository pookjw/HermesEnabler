import Foundation

enum WatchAPIError: LocalizedError {
    case invalidURL
    case unauthorized
    case httpError(Int, String)
    case decodingFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Could not build request URL for this Apple Watch."
        case .unauthorized:
            return "Pairing PIN required or incorrect. Check the PIN shown on your Apple Watch."
        case .httpError(_, let message):
            return message
        case .decodingFailed(let detail):
            return "Invalid response from Apple Watch: \(detail)"
        }
    }
}

final class WatchAPIClient: Sendable {
    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 60
        config.waitsForConnectivity = false
        self.session = URLSession(configuration: config)
    }

    private func makeURL(host: String, port: UInt16, path: String, query: [URLQueryItem] = []) throws -> URL {
        let formattedHost = host.contains(":") && !host.hasPrefix("[") ? "[\(host)]" : host
        var components = URLComponents()
        components.scheme = "http"
        components.host = formattedHost
        components.port = Int(port)
        components.path = path
        if !query.isEmpty {
            components.queryItems = query
        }
        guard let url = components.url else { throw WatchAPIError.invalidURL }
        return url
    }

    private func makeRequest(
        host: String,
        port: UInt16,
        method: String,
        path: String,
        query: [URLQueryItem] = [],
        pin: String? = nil,
        body: Data? = nil,
        contentType: String? = nil,
        extraHeaders: [String: String] = [:]
    ) throws -> URLRequest {
        let url = try makeURL(host: host, port: port, path: path, query: query)
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.httpBody = body
        if let pin, !pin.isEmpty {
            req.setValue("Bearer \(pin)", forHTTPHeaderField: "Authorization")
        }
        if let contentType {
            req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        for (k, v) in extraHeaders {
            req.setValue(v, forHTTPHeaderField: k)
        }
        return req
    }

    private func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw WatchAPIError.httpError(0, "Non-HTTP response received.")
        }
        if http.statusCode == 401 {
            throw WatchAPIError.unauthorized
        }
        guard (200...299).contains(http.statusCode) else {
            if let decoded = try? JSONDecoder().decode(SimpleOKResponse.self, from: data),
               let errMsg = decoded.error, !errMsg.isEmpty {
                throw WatchAPIError.httpError(http.statusCode, errMsg)
            }
            let raw = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw WatchAPIError.httpError(http.statusCode, raw)
        }
        return (data, http)
    }

    private func performJSON<T: Decodable>(_ request: URLRequest, as type: T.Type) async throws -> T {
        let (data, _) = try await perform(request)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw WatchAPIError.decodingFailed(error.localizedDescription)
        }
    }

    // MARK: - Endpoints

    func ping(host: String, port: UInt16) async throws -> WatchPingResponse {
        let req = try makeRequest(host: host, port: port, method: "GET", path: "/api/ping")
        return try await performJSON(req, as: WatchPingResponse.self)
    }

    func fetchInfo(host: String, port: UInt16, pin: String?) async throws -> WatchDeviceInfo {
        let req = try makeRequest(host: host, port: port, method: "GET", path: "/api/info", pin: pin)
        return try await performJSON(req, as: WatchDeviceInfo.self)
    }

    func fetchTweaks(host: String, port: UInt16, pin: String?) async throws -> WatchTweaksResponse {
        let req = try makeRequest(host: host, port: port, method: "GET", path: "/api/tweaks", pin: pin)
        return try await performJSON(req, as: WatchTweaksResponse.self)
    }

    func applyTweak(host: String, port: UInt16, pin: String?, key: String, value: Any) async throws -> WatchTweaksResponse {
        let body = try JSONSerialization.data(withJSONObject: ["key": key, "value": value])
        let req = try makeRequest(
            host: host, port: port, method: "POST", path: "/api/tweaks",
            pin: pin, body: body, contentType: "application/json"
        )
        return try await performJSON(req, as: WatchTweaksResponse.self)
    }

    func applyTweaksBatch(host: String, port: UInt16, pin: String?, changes: [String: Any]) async throws -> WatchTweaksResponse {
        let body = try JSONSerialization.data(withJSONObject: ["changes": changes])
        let req = try makeRequest(
            host: host, port: port, method: "POST", path: "/api/tweaks",
            pin: pin, body: body, contentType: "application/json"
        )
        return try await performJSON(req, as: WatchTweaksResponse.self)
    }

    func applyPreset(host: String, port: UInt16, pin: String?, presetId: String) async throws -> WatchTweaksResponse {
        let body = try JSONSerialization.data(withJSONObject: ["preset": presetId])
        let req = try makeRequest(
            host: host, port: port, method: "POST", path: "/api/tweaks",
            pin: pin, body: body, contentType: "application/json"
        )
        return try await performJSON(req, as: WatchTweaksResponse.self)
    }

    func respring(host: String, port: UInt16, pin: String?) async throws -> SimpleOKResponse {
        let req = try makeRequest(host: host, port: port, method: "POST", path: "/api/respring", pin: pin)
        return try await performJSON(req, as: SimpleOKResponse.self)
    }

    // MARK: - Backups

    func listBackups(host: String, port: UInt16, pin: String?) async throws -> WatchBackupsListResponse {
        let req = try makeRequest(host: host, port: port, method: "GET", path: "/api/backups", pin: pin)
        return try await performJSON(req, as: WatchBackupsListResponse.self)
    }

    func createBackup(host: String, port: UInt16, pin: String?, initial: Bool) async throws -> SimpleOKResponse {
        let body = try JSONSerialization.data(withJSONObject: ["initial": initial])
        let req = try makeRequest(
            host: host, port: port, method: "POST", path: "/api/backups",
            pin: pin, body: body, contentType: "application/json"
        )
        return try await performJSON(req, as: SimpleOKResponse.self)
    }

    func downloadBackup(host: String, port: UInt16, pin: String?, id: String) async throws -> Data {
        let req = try makeRequest(host: host, port: port, method: "GET", path: "/api/backups/\(id)", pin: pin)
        let (data, _) = try await perform(req)
        return data
    }

    func importBackup(host: String, port: UInt16, pin: String?, data: Data) async throws -> SimpleOKResponse {
        let req = try makeRequest(
            host: host, port: port, method: "POST", path: "/api/backups/import",
            pin: pin, body: data, contentType: "application/x-plist"
        )
        return try await performJSON(req, as: SimpleOKResponse.self)
    }

    func restoreBackup(host: String, port: UInt16, pin: String?, id: String) async throws -> SimpleOKResponse {
        let req = try makeRequest(host: host, port: port, method: "POST", path: "/api/backups/\(id)/restore", pin: pin)
        return try await performJSON(req, as: SimpleOKResponse.self)
    }

    func deleteBackup(host: String, port: UInt16, pin: String?, id: String) async throws -> SimpleOKResponse {
        let req = try makeRequest(host: host, port: port, method: "DELETE", path: "/api/backups/\(id)", pin: pin)
        return try await performJSON(req, as: SimpleOKResponse.self)
    }

    func downloadCurrentGestalt(host: String, port: UInt16, pin: String?) async throws -> Data {
        let req = try makeRequest(host: host, port: port, method: "GET", path: "/api/gestalt", pin: pin)
        let (data, _) = try await perform(req)
        return data
    }

    // MARK: - Filesystem Explorer & Editor

    func fetchAccessibleRoots(host: String, port: UInt16, pin: String?) async throws -> [AccessibleRoot] {
        let req = try makeRequest(host: host, port: port, method: "GET", path: "/api/fs/roots", pin: pin)
        return try await performJSON(req, as: AccessibleRootsResponse.self).roots
    }

    func listDirectory(host: String, port: UInt16, pin: String?, path: String) async throws -> DirectoryListResponse {
        let req = try makeRequest(
            host: host, port: port, method: "GET", path: "/api/fs/list",
            query: [URLQueryItem(name: "path", value: path)],
            pin: pin
        )
        return try await performJSON(req, as: DirectoryListResponse.self)
    }

    func readFile(host: String, port: UInt16, pin: String?, path: String, asXML: Bool = true) async throws -> RemoteFileContent {
        let req = try makeRequest(
            host: host, port: port, method: "GET", path: "/api/fs/file",
            query: [
                URLQueryItem(name: "path", value: path),
                URLQueryItem(name: "format", value: asXML ? "xml" : "raw")
            ],
            pin: pin
        )
        let (data, http) = try await perform(req)
        let originalFormat = http.value(forHTTPHeaderField: "X-Hermes-Original-Format") ?? "binary"
        let sha = http.value(forHTTPHeaderField: "X-Hermes-SHA256") ?? ""
        let size = Int64(http.value(forHTTPHeaderField: "X-Hermes-Original-Size") ?? "") ?? Int64(data.count)
        return RemoteFileContent(path: path, data: data, originalFormat: originalFormat, sha256: sha, originalSize: size)
    }

    func writeFile(
        host: String,
        port: UInt16,
        pin: String?,
        path: String,
        data: Data,
        asXML: Bool,
        targetFormat: String
    ) async throws -> SimpleOKResponse {
        let req = try makeRequest(
            host: host, port: port, method: "PUT", path: "/api/fs/file",
            query: [
                URLQueryItem(name: "path", value: path),
                URLQueryItem(name: "format", value: asXML ? "xml" : "raw")
            ],
            pin: pin,
            body: data,
            contentType: asXML ? "application/xml" : "application/octet-stream",
            extraHeaders: targetFormat.isEmpty ? [:] : ["X-Hermes-Target-Format": targetFormat]
        )
        return try await performJSON(req, as: SimpleOKResponse.self)
    }

    func deleteFile(host: String, port: UInt16, pin: String?, path: String) async throws -> SimpleOKResponse {
        let req = try makeRequest(
            host: host, port: port, method: "DELETE", path: "/api/fs/file",
            query: [URLQueryItem(name: "path", value: path)],
            pin: pin
        )
        return try await performJSON(req, as: SimpleOKResponse.self)
    }

    func createDirectory(host: String, port: UInt16, pin: String?, path: String) async throws -> SimpleOKResponse {
        let req = try makeRequest(
            host: host, port: port, method: "POST", path: "/api/fs/mkdir",
            query: [URLQueryItem(name: "path", value: path)],
            pin: pin
        )
        return try await performJSON(req, as: SimpleOKResponse.self)
    }

    func fetchLogs(host: String, port: UInt16, pin: String?) async throws -> WatchLogResponse {
        let req = try makeRequest(host: host, port: port, method: "GET", path: "/api/logs", pin: pin)
        return try await performJSON(req, as: WatchLogResponse.self)
    }
}

import Foundation
import CryptoKit
import WatchKit
import Darwin

// MARK: - HTTP Request / Response Primitives

nonisolated struct WatchHTTPRequest: Sendable {
    let method: String
    let rawTarget: String
    let path: String
    let queryItems: [String: String]
    let headers: [String: String]
    let body: Data

    func header(_ name: String) -> String? {
        headers[name.lowercased()]
    }
}

nonisolated struct WatchHTTPResponse: Sendable {
    let statusCode: Int
    let statusText: String
    let headers: [String: String]
    let body: Data

    static func json(_ object: Any, status: Int = 200) -> WatchHTTPResponse {
        let data = (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])) ?? Data("{}".utf8)
        return WatchHTTPResponse(
            statusCode: status,
            statusText: reasonPhrase(status),
            headers: [
                "Content-Type": "application/json; charset=utf-8",
                "Cache-Control": "no-store"
            ],
            body: data
        )
    }

    static func error(_ message: String, status: Int = 400) -> WatchHTTPResponse {
        json(["ok": false, "error": message], status: status)
    }

    static func html(_ html: String, status: Int = 200) -> WatchHTTPResponse {
        WatchHTTPResponse(
            statusCode: status,
            statusText: reasonPhrase(status),
            headers: [
                "Content-Type": "text/html; charset=utf-8",
                "Cache-Control": "no-store"
            ],
            body: Data(html.utf8)
        )
    }

    static func binary(_ data: Data, contentType: String = "application/octet-stream", extraHeaders: [String: String] = [:]) -> WatchHTTPResponse {
        var hdrs = extraHeaders
        hdrs["Content-Type"] = contentType
        hdrs["Cache-Control"] = "no-store"
        return WatchHTTPResponse(
            statusCode: 200,
            statusText: "OK",
            headers: hdrs,
            body: data
        )
    }

    func serialize() -> Data {
        var lines = ["HTTP/1.1 \(statusCode) \(statusText)"]
        var allHeaders = headers
        allHeaders["Content-Length"] = "\(body.count)"
        allHeaders["Connection"] = "close"
        allHeaders["Access-Control-Allow-Origin"] = "*"
        allHeaders["Access-Control-Allow-Headers"] = "Authorization, Content-Type, X-Hermes-Token, X-Hermes-Target-Format"
        allHeaders["Access-Control-Allow-Methods"] = "GET, POST, PUT, DELETE, OPTIONS"
        for (k, v) in allHeaders.sorted(by: { $0.key < $1.key }) {
            lines.append("\(k): \(v)")
        }
        var output = Data((lines.joined(separator: "\r\n") + "\r\n\r\n").utf8)
        output.append(body)
        return output
    }

    private static func reasonPhrase(_ code: Int) -> String {
        switch code {
        case 200: return "OK"
        case 201: return "Created"
        case 204: return "No Content"
        case 400: return "Bad Request"
        case 401: return "Unauthorized"
        case 403: return "Forbidden"
        case 404: return "Not Found"
        case 405: return "Method Not Allowed"
        case 413: return "Payload Too Large"
        case 422: return "Unprocessable Entity"
        case 500: return "Internal Server Error"
        default: return "HTTP"
        }
    }
}

// MARK: - Device Identity & Sysctl Helpers

nonisolated enum WatchDeviceIdentity {
    private static let watchIDKey = "HermesWatchPersistentUUID"

    static var persistentWatchID: String {
        let defaults = UserDefaults.standard
        if let existing = defaults.string(forKey: watchIDKey), !existing.isEmpty {
            return existing
        }
        let created = UUID().uuidString
        defaults.set(created, forKey: watchIDKey)
        defaults.synchronize()
        return created
    }

    static func sysctlString(_ key: String) -> String? {
        var size = 0
        guard sysctlbyname(key, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(key, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }

    static func hardwareIdentifier() -> String {
        sysctlString("hw.machine") ?? "Watch"
    }

    static func systemBuild() -> String {
        sysctlString("kern.osversion") ?? "Unknown"
    }

    static func localIPAddresses() -> [String] {
        var addresses: [String] = []
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return [] }
        defer { freeifaddrs(ifaddr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let flags = Int32(current.pointee.ifa_flags)
            let isUp = (flags & IFF_UP) != 0
            let isRunning = (flags & IFF_RUNNING) != 0
            let isLoopback = (flags & IFF_LOOPBACK) != 0
            if isUp && isRunning && !isLoopback, let addr = current.pointee.ifa_addr {
                let family = addr.pointee.sa_family
                if family == UInt8(AF_INET) {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    if getnameinfo(addr, socklen_t(addr.pointee.sa_len), &hostname, socklen_t(hostname.count), nil, 0, NI_NUMERICHOST) == 0 {
                        let ip = String(cString: hostname)
                        if !ip.isEmpty && !addresses.contains(ip) {
                            addresses.append(ip)
                        }
                    }
                }
            }
            ptr = current.pointee.ifa_next
        }
        return addresses
    }

    static func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Watch API Router & Handler

nonisolated final class WatchAPIHandler: @unchecked Sendable {
    struct DeviceSnapshot: Sendable {
        let watchID: String
        let deviceName: String
        let model: String
        let localizedModel: String
        let systemName: String
        let systemVersion: String
        let hardwareIdentifier: String
        let build: String
    }

    private let authProvider: @Sendable () -> (required: Bool, pin: String)
    private let deviceSnapshotProvider: @Sendable () -> DeviceSnapshot
    private let onMutation: @Sendable () -> Void

    init(
        authProvider: @escaping @Sendable () -> (required: Bool, pin: String),
        deviceSnapshotProvider: @escaping @Sendable () -> DeviceSnapshot,
        onMutation: @escaping @Sendable () -> Void
    ) {
        self.authProvider = authProvider
        self.deviceSnapshotProvider = deviceSnapshotProvider
        self.onMutation = onMutation
    }

    func handle(_ request: WatchHTTPRequest) -> WatchHTTPResponse {
        if request.method == "OPTIONS" {
            return WatchHTTPResponse(statusCode: 204, statusText: "No Content", headers: [:], body: Data())
        }

        // Public endpoints (status HTML & discovery ping)
        if request.method == "GET" && (request.path == "/" || request.path == "/index.html") {
            return handleWebDashboard()
        }
        if request.method == "GET" && request.path == "/api/ping" {
            return handlePing()
        }

        // Authenticate all other API endpoints when PIN protection is enabled
        let auth = authProvider()
        if auth.required {
            let provided = extractToken(from: request)
            guard let provided, provided == auth.pin else {
                return WatchHTTPResponse.error("Authentication required. Enter the Pairing PIN shown on your Apple Watch.", status: 401)
            }
        }

        // Initialize BQCore before handling privileged endpoints
        _ = BQCoreInit()

        // Route table
        switch (request.method, request.path) {
        case ("GET", "/api/info"):
            return handleInfo()
        case ("GET", "/api/tweaks"):
            return handleGetTweaks()
        case ("POST", "/api/tweaks"), ("POST", "/api/webhook"):
            return handleApplyTweaks(request)
        case ("POST", "/api/respring"):
            BQRespring()
            return WatchHTTPResponse.json(["ok": true, "message": "Respring triggered on Apple Watch."])
        case ("GET", "/api/backups"):
            return handleListBackups()
        case ("POST", "/api/backups"):
            return handleCreateBackup(request)
        case ("POST", "/api/backups/import"):
            return handleImportBackup(request)
        case ("GET", "/api/gestalt"):
            return handleGetGestalt(request)
        case ("GET", "/api/fs/roots"):
            return handleFSRoots()
        case ("GET", "/api/fs/list"):
            return handleFSList(request)
        case ("GET", "/api/fs/file"):
            return handleFSRead(request)
        case ("PUT", "/api/fs/file"), ("POST", "/api/fs/file"):
            return handleFSWrite(request)
        case ("DELETE", "/api/fs/file"):
            return handleFSDelete(request)
        case ("POST", "/api/fs/mkdir"):
            return handleFSMkdir(request)
        case ("GET", "/api/logs"):
            return handleGetLogs()
        default:
            break
        }

        // Parameterized backup routes: /api/backups/:id and /api/backups/:id/restore
        if request.path.hasPrefix("/api/backups/") {
            let rest = String(request.path.dropFirst("/api/backups/".count))
            let parts = rest.split(separator: "/").map(String.init)
            if parts.count == 1 {
                let backupID = parts[0]
                if request.method == "GET" {
                    return handleDownloadBackup(id: backupID)
                } else if request.method == "DELETE" {
                    return handleDeleteBackup(id: backupID)
                }
            } else if parts.count == 2 && parts[1] == "restore" && request.method == "POST" {
                return handleRestoreBackup(id: parts[0])
            }
        }

        return WatchHTTPResponse.error("Unknown endpoint: \(request.method) \(request.path)", status: 404)
    }

    // MARK: - Auth

    private func extractToken(from request: WatchHTTPRequest) -> String? {
        if let token = request.header("x-hermes-token"), !token.isEmpty {
            return token.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let auth = request.header("authorization") {
            let trimmed = auth.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.lowercased().hasPrefix("bearer ") {
                return String(trimmed.dropFirst(7)).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        if let queryToken = request.queryItems["token"], !queryToken.isEmpty {
            return queryToken
        }
        return nil
    }

    // MARK: - Public Endpoints

    private func handleWebDashboard() -> WatchHTTPResponse {
        let info = deviceSnapshotProvider()
        let auth = authProvider()
        let html = """
        <!DOCTYPE html>
        <html>
        <head>
          <meta charset="utf-8">
          <title>HermesEnabler Watch Server</title>
          <style>
            body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; max-width: 680px; margin: 40px auto; padding: 0 20px; background: #111; color: #eee; }
            h1 { margin-bottom: 4px; }
            .sub { color: #999; margin-bottom: 24px; }
            .card { background: #1c1c1e; border-radius: 12px; padding: 16px 20px; margin-bottom: 16px; }
            code { background: #2c2c2e; padding: 2px 6px; border-radius: 5px; font-size: 13px; }
            li { margin: 6px 0; }
          </style>
        </head>
        <body>
          <h1>HermesEnabler Watch Server</h1>
          <div class="sub">\(escapeHTML(info.deviceName)) · \(escapeHTML(info.hardwareIdentifier)) · watchOS \(escapeHTML(info.systemVersion)) (\(escapeHTML(info.build)))</div>
          <div class="card">
            <strong>Status:</strong> Online<br>
            <strong>Watch ID:</strong> <code>\(escapeHTML(info.watchID))</code><br>
            <strong>Authentication:</strong> \(auth.required ? "Pairing PIN required (<code>Authorization: Bearer &lt;PIN&gt;</code>)" : "Open on local network")
          </div>
          <div class="card">
            <strong>REST &amp; Webhook Endpoints</strong>
            <ul>
              <li><code>GET /api/ping</code> — Identity &amp; health check</li>
              <li><code>GET /api/info</code> — Detailed Watch &amp; MobileGestalt status</li>
              <li><code>GET /api/tweaks</code> — Current tweak states &amp; presets</li>
              <li><code>POST /api/tweaks</code> or <code>POST /api/webhook</code> — Apply tweak(s) or preset</li>
              <li><code>POST /api/respring</code> — Restart Carousel</li>
              <li><code>GET /api/backups</code>, <code>POST /api/backups</code>, <code>GET /api/backups/:id</code>, <code>POST /api/backups/:id/restore</code></li>
              <li><code>GET /api/fs/roots</code>, <code>GET /api/fs/list?path=...</code>, <code>GET/PUT/DELETE /api/fs/file?path=...</code></li>
            </ul>
          </div>
          <p class="sub">Control this watch with the accompanying <strong>HermesMac</strong> macOS app via Bonjour (<code>_hermesenabler._tcp</code>).</p>
        </body>
        </html>
        """
        return WatchHTTPResponse.html(html)
    }

    private func handlePing() -> WatchHTTPResponse {
        let info = deviceSnapshotProvider()
        let auth = authProvider()
        return WatchHTTPResponse.json([
            "ok": true,
            "protocolVersion": 1,
            "watchId": info.watchID,
            "deviceName": info.deviceName,
            "model": info.model,
            "hardwareIdentifier": info.hardwareIdentifier,
            "systemVersion": info.systemVersion,
            "build": info.build,
            "requiresAuth": auth.required
        ])
    }

    // MARK: - Device Info

    private func handleInfo() -> WatchHTTPResponse {
        let info = deviceSnapshotProvider()
        let auth = authProvider()
        let backups = BQListGestaltBackups() ?? []
        return WatchHTTPResponse.json([
            "ok": true,
            "protocolVersion": 1,
            "watchId": info.watchID,
            "deviceName": info.deviceName,
            "model": info.model,
            "localizedModel": info.localizedModel,
            "systemName": info.systemName,
            "systemVersion": info.systemVersion,
            "hardwareIdentifier": info.hardwareIdentifier,
            "build": info.build,
            "hasInitialBackup": BQBackupExists(),
            "backupCount": backups.count,
            "mobileGestaltPath": BQMobileGestaltPath() ?? "",
            "supportsLargerUltraFaceLayout": BQSupportsLargerUltraFaceLayout(),
            "inPlaceWrite": BQInPlaceWrite(),
            "class2ParentEnabled": BQClass2ParentEnabled(),
            "appGroupId": BQGroupID() ?? "",
            "requiresAuth": auth.required,
            "ipAddresses": WatchDeviceIdentity.localIPAddresses()
        ])
    }

    // MARK: - Tweaks & Presets

    private func readCurrentTweaksPayload() -> [String: Any] {
        var error: NSString?
        var b = ObjCBool(false)

        let hermes = BQGetHermesEnabled(&b, &error) && b.boolValue
        var screenClass: Int = 0
        let ultraReadable = BQGetUltraFaceClass(&screenClass, &error)
        let ultraFaceClass = ultraReadable ? screenClass : 0
        let ultraFaces = ultraFaceClass != 0

        func readBool(_ call: (inout ObjCBool, inout NSString?) -> Bool) -> Bool {
            var flag = ObjCBool(false)
            var err: NSString?
            return call(&flag, &err) && flag.boolValue
        }

        let aod = readBool { BQGetAODSupport(&$0, &$1) }
        let aodSeconds = readBool { BQGetAODSecondsSupport(&$0, &$1) }
        let actionButton = readBool { BQGetActionButton(&$0, &$1) }
        let doubleTap = readBool { BQGetDoubleTap(&$0, &$1) }
        let depth = readBool { BQGetDepthCapability(&$0, &$1) }
        let absoluteAltimeter = readBool { BQGetAbsoluteAltimeter(&$0, &$1) }
        let alwaysOnCompass = readBool { BQGetAlwaysOnCompass(&$0, &$1) }
        let aodVibrancy = readBool { BQGetAODVibrancy(&$0, &$1) }
        let watchKeyboard = readBool { BQGetWatchKeyboard(&$0, &$1) }
        let periodicALSUpdates = readBool { BQGetPeriodicALSUpdates(&$0, &$1) }
        let raiseToSpeak = readBool { BQGetRaiseToSpeak(&$0, &$1) }
        let continuousHeartRate = readBool { BQGetContinuousHeartRate(&$0, &$1) }
        let compassOrienteering = readBool { BQGetCompassOrienteering(&$0, &$1) }
        let environmentalDosimetry = readBool { BQGetEnvironmentalDosimetry(&$0, &$1) }
        let batteryInformation = readBool { BQGetBatteryInformation(&$0, &$1) }
        let alwaysListening = readBool { BQGetAlwaysListening(&$0, &$1) }
        let rotateToWake = readBool { BQGetRotateToWake(&$0, &$1) }
        let swimmingWorkouts = readBool { BQGetSwimmingWorkouts(&$0, &$1) }

        var speakerFlag = ObjCBool(false)
        var speakerErr: NSString?
        let watchSpeakerPlaybackAvailable = BQGetWatchSpeakerPlayback(&speakerFlag, &speakerErr)
        let watchSpeakerPlayback = watchSpeakerPlaybackAvailable && speakerFlag.boolValue

        let appleIntelligence = readBool { BQGetAppleIntelligence(&$0, &$1) }
        let onDeviceSiri = readBool { BQGetOnDeviceSiri(&$0, &$1) }
        let audioIntelligence = readBool { BQGetAudioIntelligence(&$0, &$1) }

        var regionErr: NSString?
        let regionCode = (BQGetRegionCode(&regionErr) as String?) ?? ""
        regionErr = nil
        let salesRegion = (BQGetSalesRegion(&regionErr) as String?) ?? ""

        var width: Int = 0
        var height: Int = 0
        var overridden = ObjCBool(false)
        var resErr: NSString?
        let resOK = BQGetScreenResolution(&width, &height, &overridden, &resErr)

        return [
            "ok": true,
            "hasInitialBackup": BQBackupExists(),
            "supportsLargerUltraFaceLayout": BQSupportsLargerUltraFaceLayout(),
            "watchSpeakerPlaybackAvailable": watchSpeakerPlaybackAvailable,
            "values": [
                "hermes": hermes,
                "ultraFaces": ultraFaces,
                "ultraFaceClass": ultraFaceClass,
                "aod": aod,
                "aodSeconds": aodSeconds,
                "aodVibrancy": aodVibrancy,
                "periodicALSUpdates": periodicALSUpdates,
                "actionButton": actionButton,
                "doubleTap": doubleTap,
                "watchKeyboard": watchKeyboard,
                "rotateToWake": rotateToWake,
                "raiseToSpeak": raiseToSpeak,
                "alwaysListening": alwaysListening,
                "watchSpeakerPlayback": watchSpeakerPlayback,
                "depth": depth,
                "absoluteAltimeter": absoluteAltimeter,
                "alwaysOnCompass": alwaysOnCompass,
                "compassOrienteering": compassOrienteering,
                "continuousHeartRate": continuousHeartRate,
                "environmentalDosimetry": environmentalDosimetry,
                "batteryInformation": batteryInformation,
                "swimmingWorkouts": swimmingWorkouts,
                "appleIntelligence": appleIntelligence,
                "onDeviceSiri": onDeviceSiri,
                "audioIntelligence": audioIntelligence,
                "regionCode": regionCode,
                "salesRegion": salesRegion,
                "screenWidth": resOK ? width : 0,
                "screenHeight": resOK ? height : 0,
                "resolutionOverridden": resOK ? overridden.boolValue : false
            ]
        ]
    }

    private func handleGetTweaks() -> WatchHTTPResponse {
        WatchHTTPResponse.json(readCurrentTweaksPayload())
    }

    private func handleApplyTweaks(_ request: WatchHTTPRequest) -> WatchHTTPResponse {
        guard let json = (try? JSONSerialization.jsonObject(with: request.body)) as? [String: Any] else {
            return WatchHTTPResponse.error("Request body must be a JSON object.", status: 400)
        }

        // Webhook convenience: allow {"action": "respring"} or {"action": "backup", "initial": true}
        if let action = json["action"] as? String {
            switch action {
            case "respring":
                BQRespring()
                return WatchHTTPResponse.json(["ok": true, "message": "Respring triggered."])
            case "backup":
                let initial = (json["initial"] as? Bool) ?? false
                var err: NSString?
                if let backupID = BQCreateGestaltBackup(initial, &err) {
                    onMutation()
                    return WatchHTTPResponse.json(["ok": true, "backupId": backupID, "message": "Backup created."])
                }
                return WatchHTTPResponse.error((err as String?) ?? "Backup failed.", status: 422)
            default:
                break
            }
        }

        var changes: [String: Any] = [:]
        if let preset = json["preset"] as? String {
            guard let presetChanges = presetMap(preset) else {
                return WatchHTTPResponse.error("Unknown preset: \(preset)", status: 400)
            }
            changes = presetChanges
        } else if let batch = json["changes"] as? [String: Any] {
            changes = batch
        } else if let key = json["key"] as? String, let value = json["value"] {
            changes = [key: value]
        } else {
            return WatchHTTPResponse.error("Expected 'key'+'value', 'changes', or 'preset'.", status: 400)
        }

        var applied: [String] = []
        var errors: [String: String] = [:]

        // Process resolution pair if provided together
        if let w = changes["screenWidth"] as? Int, let h = changes["screenHeight"] as? Int {
            var err: NSString?
            if BQSetScreenResolution(w, h, &err) {
                applied.append("screenResolution")
            } else {
                errors["screenResolution"] = (err as String?) ?? "Could not update screen resolution."
            }
        }

        // Apply deterministic key order
        for key in changes.keys.sorted() {
            if key == "screenWidth" || key == "screenHeight" { continue }
            let val = changes[key]!
            var err: NSString?
            let ok = applySingleTweak(key: key, value: val, error: &err)
            if ok {
                applied.append(key)
            } else {
                errors[key] = (err as String?) ?? "Could not update \(key)."
            }
        }

        if !applied.isEmpty {
            onMutation()
        }

        let shouldRespring = (json["respring"] as? Bool) ?? false
        if shouldRespring && errors.isEmpty {
            BQRespring()
        }

        var payload = readCurrentTweaksPayload()
        payload["applied"] = applied
        payload["errors"] = errors
        payload["ok"] = errors.isEmpty
        if !errors.isEmpty {
            payload["error"] = errors.values.first ?? "One or more tweaks failed."
        }
        return WatchHTTPResponse.json(payload, status: errors.isEmpty ? 200 : 422)
    }

    private func presetMap(_ preset: String) -> [String: Any]? {
        switch preset {
        case "hermes_edition":
            return ["hermes": true]
        case "ultra_experience":
            return [
                "ultraFaces": true,
                "actionButton": true,
                "depth": true,
                "absoluteAltimeter": true,
                "alwaysOnCompass": true,
                "compassOrienteering": true
            ]
        case "full_aod":
            return [
                "aod": true,
                "aodSeconds": true,
                "aodVibrancy": true
            ]
        case "smart_controls":
            return [
                "doubleTap": true,
                "watchKeyboard": true,
                "raiseToSpeak": true,
                "alwaysListening": true,
                "rotateToWake": true
            ]
        case "intelligence_suite":
            return [
                "appleIntelligence": true,
                "onDeviceSiri": true
            ]
        default:
            return nil
        }
    }

    private func applySingleTweak(key: String, value: Any, error: inout NSString?) -> Bool {
        if key == "ultraFaceClass", let cls = value as? Int {
            return BQSetUltraFaceClass(cls, &error)
        }
        if key == "regionCode", let code = value as? String {
            return BQSetRegionCode(code, &error)
        }
        if key == "salesRegion", let suffix = value as? String {
            return BQSetSalesRegion(suffix, &error)
        }
        if key == "screenResolution", let dict = value as? [String: Any],
           let w = dict["width"] as? Int, let h = dict["height"] as? Int {
            return BQSetScreenResolution(w, h, &error)
        }
        if key == "inPlaceWrite", let on = value as? Bool {
            BQSetInPlaceWrite(on)
            return true
        }
        if key == "class2ParentEnabled", let on = value as? Bool {
            BQSetClass2ParentEnabled(on)
            return true
        }
        guard let flag = value as? Bool else {
            error = "Invalid value type for \(key)." as NSString
            return false
        }
        switch key {
        case "hermes": return BQSetHermesEnabled(flag, &error)
        case "ultraFaces": return BQSetUltraFacesEnabled(flag, &error)
        case "aod": return BQSetAODSupport(flag, &error)
        case "aodSeconds": return BQSetAODSecondsSupport(flag, &error)
        case "aodVibrancy": return BQSetAODVibrancy(flag, &error)
        case "periodicALSUpdates": return BQSetPeriodicALSUpdates(flag, &error)
        case "actionButton": return BQSetActionButton(flag, &error)
        case "doubleTap": return BQSetDoubleTap(flag, &error)
        case "watchKeyboard": return BQSetWatchKeyboard(flag, &error)
        case "rotateToWake": return BQSetRotateToWake(flag, &error)
        case "raiseToSpeak": return BQSetRaiseToSpeak(flag, &error)
        case "alwaysListening": return BQSetAlwaysListening(flag, &error)
        case "watchSpeakerPlayback": return BQSetWatchSpeakerPlayback(flag, &error)
        case "depth": return BQSetDepthCapability(flag, &error)
        case "absoluteAltimeter": return BQSetAbsoluteAltimeter(flag, &error)
        case "alwaysOnCompass": return BQSetAlwaysOnCompass(flag, &error)
        case "compassOrienteering": return BQSetCompassOrienteering(flag, &error)
        case "continuousHeartRate": return BQSetContinuousHeartRate(flag, &error)
        case "environmentalDosimetry": return BQSetEnvironmentalDosimetry(flag, &error)
        case "batteryInformation": return BQSetBatteryInformation(flag, &error)
        case "swimmingWorkouts": return BQSetSwimmingWorkouts(flag, &error)
        case "appleIntelligence": return BQSetAppleIntelligence(flag, &error)
        case "onDeviceSiri": return BQSetOnDeviceSiri(flag, &error)
        case "audioIntelligence": return BQSetAudioIntelligence(flag, &error)
        default:
            error = "Unknown tweak key: \(key)" as NSString
            return false
        }
    }

    // MARK: - Backups

    private func handleListBackups() -> WatchHTTPResponse {
        let records = BQListGestaltBackups() ?? []
        var items: [[String: Any]] = []
        for record in records {
            guard let id = record["id"] as? String else { continue }
            let date = (record["date"] as? Date) ?? .distantPast
            let isInitial = (record["initial"] as? Bool) ?? false
            let kind = (record["kind"] as? String) ?? (isInitial ? "Initial" : "Manual")
            let size = (record["size"] as? NSNumber)?.int64Value ?? 0
            var err: NSString?
            let sha = BQReadGestaltBackupData(id, &err).map { WatchDeviceIdentity.sha256Hex($0) } ?? ""
            items.append([
                "id": id,
                "kind": kind,
                "isInitial": isInitial,
                "date": date.timeIntervalSince1970,
                "size": size,
                "sha256": sha
            ])
        }
        return WatchHTTPResponse.json([
            "ok": true,
            "hasInitialBackup": BQBackupExists(),
            "backups": items
        ])
    }

    private func handleCreateBackup(_ request: WatchHTTPRequest) -> WatchHTTPResponse {
        let json = (try? JSONSerialization.jsonObject(with: request.body)) as? [String: Any] ?? [:]
        let initial = (json["initial"] as? Bool) ?? !BQBackupExists()
        var err: NSString?
        guard let backupID = BQCreateGestaltBackup(initial, &err) else {
            return WatchHTTPResponse.error((err as String?) ?? "Could not create backup.", status: 422)
        }
        onMutation()
        return WatchHTTPResponse.json([
            "ok": true,
            "id": backupID,
            "isInitial": initial,
            "hasInitialBackup": BQBackupExists()
        ], status: 201)
    }

    private func handleDownloadBackup(id: String) -> WatchHTTPResponse {
        var err: NSString?
        guard let data = BQReadGestaltBackupData(id, &err) else {
            return WatchHTTPResponse.error((err as String?) ?? "Backup not found.", status: 404)
        }
        return WatchHTTPResponse.binary(
            data,
            contentType: "application/x-plist",
            extraHeaders: [
                "X-Hermes-Backup-ID": id,
                "X-Hermes-SHA256": WatchDeviceIdentity.sha256Hex(data),
                "Content-Disposition": "attachment; filename=\"\(id).plist\""
            ]
        )
    }

    private func handleImportBackup(_ request: WatchHTTPRequest) -> WatchHTTPResponse {
        guard !request.body.isEmpty else {
            return WatchHTTPResponse.error("Empty backup payload.", status: 400)
        }
        var identifier: NSString?
        var err: NSString?
        guard BQImportGestaltBackup(request.body, &identifier, &err) else {
            return WatchHTTPResponse.error((err as String?) ?? "Could not import backup.", status: 422)
        }
        onMutation()
        return WatchHTTPResponse.json([
            "ok": true,
            "id": (identifier as String?) ?? "",
            "size": request.body.count,
            "sha256": WatchDeviceIdentity.sha256Hex(request.body)
        ], status: 201)
    }

    private func handleRestoreBackup(id: String) -> WatchHTTPResponse {
        var err: NSString?
        guard BQRestoreGestaltBackup(id, &err) else {
            return WatchHTTPResponse.error((err as String?) ?? "Could not restore backup.", status: 422)
        }
        onMutation()
        return WatchHTTPResponse.json([
            "ok": true,
            "restoredId": id,
            "message": "Backup restored. Restart the watch to apply."
        ])
    }

    private func handleDeleteBackup(id: String) -> WatchHTTPResponse {
        var err: NSString?
        guard BQDeleteGestaltBackup(id, &err) else {
            return WatchHTTPResponse.error((err as String?) ?? "Could not delete backup.", status: 422)
        }
        onMutation()
        return WatchHTTPResponse.json(["ok": true, "deletedId": id])
    }

    // MARK: - Raw MobileGestalt Endpoint

    private func handleGetGestalt(_ request: WatchHTTPRequest) -> WatchHTTPResponse {
        var err: NSString?
        guard let raw = BQReadGestaltRawData(&err) else {
            return WatchHTTPResponse.error((err as String?) ?? "Could not read MobileGestalt.", status: 500)
        }
        let format = request.queryItems["format"] ?? "raw"
        if format == "xml" {
            var plistFormat = PropertyListSerialization.PropertyListFormat.binary
            guard let obj = try? PropertyListSerialization.propertyList(from: raw, options: [], format: &plistFormat),
                  let xmlData = try? PropertyListSerialization.data(fromPropertyList: obj, format: .xml, options: 0) else {
                return WatchHTTPResponse.error("Could not convert MobileGestalt to XML plist.", status: 500)
            }
            return WatchHTTPResponse.binary(
                xmlData,
                contentType: "application/xml; charset=utf-8",
                extraHeaders: ["X-Hermes-Original-Format": plistFormat == .binary ? "binary-plist" : "xml-plist"]
            )
        }
        return WatchHTTPResponse.binary(
            raw,
            contentType: "application/x-plist",
            extraHeaders: ["X-Hermes-SHA256": WatchDeviceIdentity.sha256Hex(raw)]
        )
    }

    // MARK: - Accessible Filesystem Endpoints

    private func handleFSRoots() -> WatchHTTPResponse {
        let roots = BQAccessibleRoots() ?? []
        return WatchHTTPResponse.json([
            "ok": true,
            "roots": roots
        ])
    }

    private func handleFSList(_ request: WatchHTTPRequest) -> WatchHTTPResponse {
        guard let path = request.queryItems["path"], !path.isEmpty else {
            return WatchHTTPResponse.error("Missing 'path' query parameter.", status: 400)
        }
        var err: NSString?
        guard let entries = BQListDirectory(path, &err) else {
            return WatchHTTPResponse.error((err as String?) ?? "Could not list directory.", status: 422)
        }
        return WatchHTTPResponse.json([
            "ok": true,
            "path": (path as NSString).standardizingPath,
            "entries": entries
        ])
    }

    private func handleFSRead(_ request: WatchHTTPRequest) -> WatchHTTPResponse {
        guard let path = request.queryItems["path"], !path.isEmpty else {
            return WatchHTTPResponse.error("Missing 'path' query parameter.", status: 400)
        }
        var err: NSString?
        guard let raw = BQReadFileAtPath(path, &err) else {
            return WatchHTTPResponse.error((err as String?) ?? "Could not read file.", status: 404)
        }

        let requestedFormat = request.queryItems["format"] ?? "raw"
        let detected = detectFormat(data: raw, path: path)

        if requestedFormat == "xml" && (detected == "binary-plist" || detected == "xml-plist") {
            var plistFormat = PropertyListSerialization.PropertyListFormat.binary
            if let obj = try? PropertyListSerialization.propertyList(from: raw, options: [], format: &plistFormat),
               let xmlData = try? PropertyListSerialization.data(fromPropertyList: obj, format: .xml, options: 0) {
                return WatchHTTPResponse.binary(
                    xmlData,
                    contentType: "application/xml; charset=utf-8",
                    extraHeaders: [
                        "X-Hermes-Original-Format": plistFormat == .binary ? "binary-plist" : "xml-plist",
                        "X-Hermes-SHA256": WatchDeviceIdentity.sha256Hex(raw),
                        "X-Hermes-Original-Size": "\(raw.count)"
                    ]
                )
            }
        }

        let contentType: String = switch detected {
        case "xml-plist": "application/xml; charset=utf-8"
        case "binary-plist": "application/x-plist"
        case "json": "application/json; charset=utf-8"
        case "text": "text/plain; charset=utf-8"
        default: "application/octet-stream"
        }

        return WatchHTTPResponse.binary(
            raw,
            contentType: contentType,
            extraHeaders: [
                "X-Hermes-Original-Format": detected,
                "X-Hermes-SHA256": WatchDeviceIdentity.sha256Hex(raw),
                "X-Hermes-Original-Size": "\(raw.count)"
            ]
        )
    }

    private func handleFSWrite(_ request: WatchHTTPRequest) -> WatchHTTPResponse {
        guard let path = request.queryItems["path"], !path.isEmpty else {
            return WatchHTTPResponse.error("Missing 'path' query parameter.", status: 400)
        }

        var dataToWrite = request.body
        let format = request.queryItems["format"] ?? "raw"
        let targetFormat = request.header("x-hermes-target-format") ?? ""

        if format == "xml" && targetFormat == "binary-plist" {
            var parsedFormat = PropertyListSerialization.PropertyListFormat.xml
            guard let obj = try? PropertyListSerialization.propertyList(from: request.body, options: [], format: &parsedFormat),
                  let binData = try? PropertyListSerialization.data(fromPropertyList: obj, format: .binary, options: 0) else {
                return WatchHTTPResponse.error("Invalid XML property list; could not convert back to binary plist.", status: 400)
            }
            dataToWrite = binData
        } else if format == "xml" && targetFormat == "xml-plist" {
            // Validate XML plist syntax before writing
            guard (try? PropertyListSerialization.propertyList(from: request.body, options: [], format: nil)) != nil else {
                return WatchHTTPResponse.error("Invalid XML property list.", status: 400)
            }
        }

        var err: NSString?
        guard BQWriteFileAtPath(path, dataToWrite, &err) else {
            return WatchHTTPResponse.error((err as String?) ?? "Could not write file.", status: 422)
        }
        onMutation()
        return WatchHTTPResponse.json([
            "ok": true,
            "path": (path as NSString).standardizingPath,
            "size": dataToWrite.count,
            "sha256": WatchDeviceIdentity.sha256Hex(dataToWrite)
        ])
    }

    private func handleFSDelete(_ request: WatchHTTPRequest) -> WatchHTTPResponse {
        guard let path = request.queryItems["path"], !path.isEmpty else {
            return WatchHTTPResponse.error("Missing 'path' query parameter.", status: 400)
        }
        var err: NSString?
        guard BQDeleteFileAtPath(path, &err) else {
            return WatchHTTPResponse.error((err as String?) ?? "Could not delete file.", status: 422)
        }
        onMutation()
        return WatchHTTPResponse.json(["ok": true, "deleted": (path as NSString).standardizingPath])
    }

    private func handleFSMkdir(_ request: WatchHTTPRequest) -> WatchHTTPResponse {
        let path: String?
        if let q = request.queryItems["path"], !q.isEmpty {
            path = q
        } else if let json = (try? JSONSerialization.jsonObject(with: request.body)) as? [String: Any] {
            path = json["path"] as? String
        } else {
            path = nil
        }
        guard let target = path, !target.isEmpty else {
            return WatchHTTPResponse.error("Missing 'path'.", status: 400)
        }
        var err: NSString?
        guard BQCreateDirectoryAtPath(target, &err) else {
            return WatchHTTPResponse.error((err as String?) ?? "Could not create directory.", status: 422)
        }
        return WatchHTTPResponse.json(["ok": true, "path": (target as NSString).standardizingPath], status: 201)
    }

    private func handleGetLogs() -> WatchHTTPResponse {
        let logPath = BQLogPath() ?? ""
        let content = logPath.isEmpty ? "" : ((try? String(contentsOfFile: logPath, encoding: .utf8)) ?? "")
        return WatchHTTPResponse.json([
            "ok": true,
            "path": logPath,
            "content": content
        ])
    }

    // MARK: - Helpers

    private func detectFormat(data: Data, path: String) -> String {
        if data.count >= 6, String(data: data.prefix(6), encoding: .ascii) == "bplist" {
            return "binary-plist"
        }
        let ext = (path as NSString).pathExtension.lowercased()
        if ext == "plist" || ext == "strings" {
            var fmt = PropertyListSerialization.PropertyListFormat.xml
            if (try? PropertyListSerialization.propertyList(from: data, options: [], format: &fmt)) != nil {
                return fmt == .binary ? "binary-plist" : "xml-plist"
            }
        }
        if ext == "json", (try? JSONSerialization.jsonObject(with: data)) != nil {
            return "json"
        }
        if let text = String(data: data, encoding: .utf8), !text.contains("\0") {
            if text.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("<?xml") && text.contains("<plist") {
                return "xml-plist"
            }
            return "text"
        }
        return "binary"
    }

    private func escapeHTML(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}

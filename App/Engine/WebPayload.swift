import Foundation
import WebKit

enum WebPayload {
    /// The payload reads `globalThis.__FP_CONFIG` and deletes it immediately.
    static func source(for profile: MakeProfile) -> String {
        guard let url = Bundle.main.url(forResource: "payload", withExtension: "js"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return ""
        }
        return "globalThis.__FP_CONFIG = \(json(profile));\n" + text
    }

    static func userScript(for profile: MakeProfile) -> WKUserScript {
        WKUserScript(source: source(for: profile), injectionTime: .atDocumentStart, forMainFrameOnly: false)
    }

    static func mediaScript() -> WKUserScript? {
        guard let url = Bundle.main.url(forResource: "mediafix", withExtension: "js"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        return WKUserScript(source: text, injectionTime: .atDocumentStart, forMainFrameOnly: false)
    }

    static func netScript(for profile: MakeProfile) -> WKUserScript? {
        guard let url = Bundle.main.url(forResource: "netshim", withExtension: "js"),
              var text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let geo = """
        {"latitude": \(profile.latitude), "longitude": \(profile.longitude), "timezone": "\(profile.timezone)"}
        """
        text = text.replacingOccurrences(of: "__VIA_GEO__", with: geo)
        return WKUserScript(source: text, injectionTime: .atDocumentStart, forMainFrameOnly: false)
    }

    static func json(_ p: MakeProfile) -> String {
        var d: [String: Any] = [:]
        d["id"] = p.id.uuidString
        d["platform"] = p.platform
        d["vendor"] = p.vendor
        d["languages"] = p.languages
        d["hardwareConcurrency"] = p.hardwareConcurrency
        d["deviceMemory"] = p.deviceMemory
        d["maxTouchPoints"] = p.maxTouchPoints
        if let dnt = p.doNotTrack { d["doNotTrack"] = dnt }
        d["screenWidth"] = p.screenWidth
        d["screenHeight"] = p.screenHeight
        d["colorDepth"] = p.colorDepth
        d["devicePixelRatio"] = p.devicePixelRatio
        d["timezone"] = p.timezone
        d["locale"] = p.locale
        d["canvasMode"] = p.canvasMode
        d["canvasSeed"] = p.canvasSeed
        d["canvasOffset"] = p.canvasOffset
        d["webglMode"] = p.webglMode
        d["webglVendor"] = p.webglVendor
        d["webglRenderer"] = p.webglRenderer
        d["webglRendererDetail"] = p.webglRendererDetail
        d["audioSeed"] = p.audioSeed
        d["blockWebRTC"] = p.blockWebRTC
        d["plugins"] = p.plugins
        d["injectIDFA"] = p.injectIDFA
        d["idfa"] = p.idfa
        d["idfaKey"] = p.idfaKey
        d["idfaExtra"] = p.idfaExtra
        d["storageQuota"] = Int(p.diskFreeGB * 1_073_741_824)
        guard let data = try? JSONSerialization.data(withJSONObject: d, options: [.sortedKeys]),
              let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }
}

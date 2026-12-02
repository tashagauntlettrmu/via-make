import Foundation

enum Probe {
    static let script: String = """
    (function () {
      function fnv(t) { var h = 2166136261 >>> 0; for (var i = 0; i < t.length; i++) h = Math.imul(h ^ t.charCodeAt(i), 16777619); return (h >>> 0).toString(16); }
      function canvasSig() {
        try {
          var c = document.createElement("canvas"); c.width = 240; c.height = 60;
          var x = c.getContext("2d");
          x.textBaseline = "top"; x.font = "16px Arial";
          x.fillStyle = "#f60"; x.fillRect(0, 0, 240, 20);
          x.fillStyle = "#069"; x.fillText("Fingerprint probe 1234", 4, 4);
          x.fillStyle = "rgba(102,204,0,0.7)"; x.fillText("Fingerprint probe 1234", 8, 24);
          return fnv(c.toDataURL());
        } catch (e) { return "error"; }
      }
      function gl() {
        try {
          var c = document.createElement("canvas");
          var g = c.getContext("webgl") || c.getContext("experimental-webgl");
          if (!g) return { mv: "none", mr: "none", uv: "none", ur: "none" };
          var ext = g.getExtension("WEBGL_debug_renderer_info");
          return {
            mv: String(g.getParameter(g.VENDOR)),
            mr: String(g.getParameter(g.RENDERER)),
            uv: String(ext ? g.getParameter(ext.UNMASKED_VENDOR_WEBGL) : "n/a"),
            ur: String(ext ? g.getParameter(ext.UNMASKED_RENDERER_WEBGL) : "n/a")
          };
        } catch (e) { return { mv: "error", mr: "error", uv: "error", ur: "error" }; }
      }
      var v = gl();
      var mq = "n/a";
      try { mq = String(window.matchMedia("(device-width: " + screen.width + "px)").matches); } catch (e) {}
      return JSON.stringify({
        platform: navigator.platform,
        language: navigator.language,
        languages: (navigator.languages || []).join(","),
        cores: String(navigator.hardwareConcurrency),
        memory: String(navigator.deviceMemory),
        touch: String(navigator.maxTouchPoints),
        screenW: String(screen.width),
        screenH: String(screen.height),
        dpr: String(window.devicePixelRatio),
        tz: Intl.DateTimeFormat().resolvedOptions().timeZone,
        offset: String(new Date().getTimezoneOffset()),
        viewport: window.innerWidth + "x" + window.innerHeight,
        canvas: canvasSig(),
        glMaskedVendor: v.mv,
        glMaskedRenderer: v.mr,
        glUnmaskedVendor: v.uv,
        glUnmaskedRenderer: v.ur,
        mediaQuery: mq,
        mediaFix: window.__viaMediaFix ? "installed" : "missing",
        mediaStats: window.__viaMediaStats
          ? [window.__viaMediaStats.plays, window.__viaMediaStats.deferred, window.__viaMediaStats.mutedRetry].join("/")
          : "n/a",
        ua: navigator.userAgent
      });
    })();
    """
}

enum SelfCheck {
    struct Row: Identifiable {
        let id = UUID()
        let label: String
        let expected: String
        let actual: String
        let ok: Bool
    }

    static func compare(_ p: MakeProfile, with raw: [String: Any]) -> [Row] {
        func text(_ key: String) -> String { String(describing: raw[key] ?? "—") }
        var rows: [Row] = []

        func add(_ label: String, _ expected: String, _ key: String) {
            let actual = text(key)
            rows.append(Row(label: label, expected: expected, actual: actual, ok: actual == expected))
        }

        add("platform", p.platform, "platform")
        add("language", p.languages.first ?? p.language, "language")
        add("languages", p.languages.joined(separator: ","), "languages")
        add("cores", String(p.hardwareConcurrency), "cores")
        let memoryActual = text("memory")
        rows.append(Row(
            label: "deviceMemory",
            expected: "Safari 无此属性",
            actual: memoryActual,
            ok: memoryActual == "undefined" || memoryActual == "—"
        ))
        add("touch", String(p.maxTouchPoints), "touch")
        add("screen.width", String(p.screenWidth), "screenW")
        add("screen.height", String(p.screenHeight), "screenH")
        add("devicePixelRatio", trimmed(p.devicePixelRatio), "dpr")
        add("timezone", p.timezone, "tz")
        add("内联媒体修复", "installed", "mediaFix")
        rows.append(Row(label: "媒体播放统计", expected: "plays/deferred/retried", actual: text("mediaStats"), ok: true))

        let deviceMatch = text("mediaQuery") == "true"
        rows.append(Row(label: "matchMedia(device-width)", expected: "true", actual: text("mediaQuery"), ok: deviceMatch))

        let uaOK = text("ua") == p.userAgent
        rows.append(Row(label: "userAgent", expected: p.userAgent, actual: text("ua"), ok: uaOK))

        rows.append(Row(label: "canvas hash", expected: "稳定", actual: text("canvas"), ok: text("canvas") != "error"))
        add("WebGL VENDOR", p.webglMode == "make" ? "WebKit" : p.webglVendor, "glMaskedVendor")
        add("WebGL RENDERER", p.webglMode == "make" ? "WebKit WebGL" : p.webglRenderer, "glMaskedRenderer")
        add("WebGL unmasked vendor", expectedVendor(p), "glUnmaskedVendor")
        add("WebGL unmasked renderer", expectedRenderer(p), "glUnmaskedRenderer")
        rows.append(Row(label: "viewport", expected: "≤ screen", actual: text("viewport"), ok: true))
        return rows
    }

    static func expectedVendor(_ p: MakeProfile) -> String {
        p.webglVendor
    }

    static func expectedRenderer(_ p: MakeProfile) -> String {
        p.webglMode == "make" ? p.webglRendererDetail : p.webglRenderer
    }

    static func trimmed(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.2f", value)
    }
}

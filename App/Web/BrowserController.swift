import Foundation
import WebKit
import Combine
import AVFoundation

@MainActor
final class BrowserController: NSObject, ObservableObject {
    let webView: WKWebView
    let profile: MakeProfile
    private nonisolated let acceptLanguageHeader: String

    @Published var addressText: String = ""
    @Published var pageTitle: String = ""
    @Published var progress: Double = 0
    @Published var isLoading: Bool = false
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var loadError: String?
    @Published var mediaCaptureRequests: Int = 0

    /// IDMetrics 5.1.1 only initialises its capture aggregator on the canvas
    /// route; the auto route then dereferences it and throws. Send the first
    /// visit to the canvas route so the state exists.
    private final class PrimeFlag: @unchecked Sendable {
        var value = false
    }
    private let captureRoutePrimed = PrimeFlag()

    private var observations: [NSKeyValueObservation] = []

    init(profile: MakeProfile, pool: WKProcessPool) {
        self.profile = profile
        self.acceptLanguageHeader = profile.acceptLanguage

        let config = WKWebViewConfiguration()
        config.processPool = pool
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        // A non-persistent store makes localStorage / IndexedDB behave like
        // Safari private browsing, which anti-detect scripts flag.
        config.websiteDataStore = .default()
        // Camera / liveness SDKs attach a MediaStream to a <video> and call
        // play() without a user gesture. Without inline playback iOS treats
        // that as autoplay-blocked and raises NotAllowedError.
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let controller = WKUserContentController()
        // Installed first and on its own, so a payload failure cannot disable it.
        if let mediaFix = WebPayload.mediaScript() {
            controller.addUserScript(mediaFix)
        }
        if let netFix = WebPayload.netScript(for: profile) {
            controller.addUserScript(netFix)
        }
        let script = WebPayload.userScript(for: profile)
        if !script.source.isEmpty { controller.addUserScript(script) }
        config.userContentController = controller

        webView = WKWebView(frame: .zero, configuration: config)
        super.init()

        webView.customUserAgent = profile.userAgent
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.navigationDelegate = self
        webView.uiDelegate = self

        observe()
        if let url = Self.normalize(profile.homeURL) {
            webView.load(URLRequest(url: url))
        }
    }

    /// Cancelled loads (our Accept-Language rewrite, user tapping stop) are not
    /// failures and must never surface an error banner.
    nonisolated static func isBenign(_ error: Error) -> Bool {
        let ns = error as NSError
        if ns.domain == NSURLErrorDomain && (ns.code == NSURLErrorCancelled || ns.code == 102) {
            return true
        }
        return ns.code == 102
    }

    private func observe() {
        observations.append(webView.observe(\.title, options: [.new]) { [weak self] view, _ in
            let value = view.title ?? ""
            Task { @MainActor in self?.pageTitle = value }
        })
        observations.append(webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
            let value = view.estimatedProgress
            Task { @MainActor in self?.progress = value }
        })
        observations.append(webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
            let value = view.isLoading
            Task { @MainActor in self?.isLoading = value }
        })
        observations.append(webView.observe(\.canGoBack, options: [.new]) { [weak self] view, _ in
            let value = view.canGoBack
            Task { @MainActor in self?.canGoBack = value }
        })
        observations.append(webView.observe(\.canGoForward, options: [.new]) { [weak self] view, _ in
            let value = view.canGoForward
            Task { @MainActor in self?.canGoForward = value }
        })
        observations.append(webView.observe(\.url, options: [.new]) { [weak self] view, _ in
            let value = view.url?.absoluteString ?? ""
            Task { @MainActor in
                guard let self, !value.isEmpty else { return }
                self.addressText = value
            }
        })
    }

    static func normalize(_ raw: String) -> URL? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if let url = URL(string: text), let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            return url
        }
        if text.contains(".") && !text.contains(" ") {
            return URL(string: "https://" + text)
        }
        var components = URLComponents(string: "https://www.bing.com/search")
        components?.queryItems = [URLQueryItem(name: "q", value: text)]
        return components?.url
    }

    func submit(_ raw: String) {
        guard let url = Self.normalize(raw) else { return }
        webView.load(URLRequest(url: url))
    }

    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }
    func reload() { webView.reload() }
    func stop() { webView.stopLoading() }

    /// Called when the app returns to foreground: quietly revive a dead page.
    func recoverIfNeeded() {
        guard !isLoading else { return }
        if webView.url == nil {
            if let url = Self.normalize(profile.homeURL) { webView.load(URLRequest(url: url)) }
        } else if (webView.title ?? "").isEmpty {
            webView.reload()
        }
    }

    func probe() async -> [SelfCheck.Row] {
        let raw = try? await webView.evaluateJavaScript(Probe.script)
        guard let json = raw as? String, let data = json.data(using: .utf8) else {
            return [SelfCheck.Row(label: "状态", expected: "—", actual: "页面尚未加载完成", ok: false)]
        }
        let parsed = try? JSONSerialization.jsonObject(with: data)
        guard let dict = parsed as? [String: Any] else {
            return [SelfCheck.Row(label: "状态", expected: "—", actual: "结果无法解析", ok: false)]
        }
        return SelfCheck.compare(profile, with: dict)
    }

    /// Distinguishes app-level TCC from a WebKit / delegate problem.
    func cameraDiagnostics() async -> String {
        var status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .notDetermined {
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            status = granted ? .authorized : .denied
        }
        var micStatus = AVCaptureDevice.authorizationStatus(for: .audio)
        if micStatus == .notDetermined {
            let granted = await AVCaptureDevice.requestAccess(for: .audio)
            micStatus = granted ? .authorized : .denied
        }

        let tcc: String
        switch status {
        case .authorized: tcc = "已授权"
        case .denied: tcc = "已拒绝 → 设置 → ViaMake → 相机"
        case .restricted: tcc = "受限"
        default: tcc = "未知"
        }

        let micText: String
        switch micStatus {
        case .authorized: micText = "已授权"
        case .denied: micText = "已拒绝 → 设置 → ViaMake → 麦克风"
        case .restricted: micText = "受限"
        default: micText = "未知"
        }

        var hardware = "无法创建摄像头输入"
        if status == .authorized,
           let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
           let input = try? AVCaptureDeviceInput(device: device) {
            let session = AVCaptureSession()
            if session.canAddInput(input) {
                session.addInput(input)
                session.startRunning()
                hardware = session.isRunning ? "可以启动" : "启动失败"
                session.stopRunning()
            }
        }

        let videoProbe = await jsProbe("v", constraints: "{ video: true }")
        let avProbe = await jsProbe("av", constraints: "{ video: true, audio: true }")
        let devices = await deviceCounts()

        return """
        系统相机权限：\(tcc)
        系统麦克风权限：\(micText)
        硬件启动：\(hardware)
        网页请求过相机：\(mediaCaptureRequests) 次
        页面 getUserMedia（仅视频）：\(videoProbe)
        页面 getUserMedia（视频+音频）：\(avProbe)
        页面设备数量：\(devices)
        """
    }

    /// Runs getUserMedia in the page and polls the result, because
    /// evaluateJavaScript does not await promises.
    private func jsProbe(_ key: String, constraints: String) async -> String {
        let slot = "window.__viaProbe_\(key)"
        let script = """
        (function () {
          \(slot) = "pending";
          if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) { \(slot) = "no-api"; return; }
          navigator.mediaDevices.getUserMedia(\(constraints))
            .then(function (s) { s.getTracks().forEach(function (t) { t.stop(); }); \(slot) = "ok"; })
            .catch(function (e) { \(slot) = (e && e.name) || String(e); });
        })();
        """
        _ = try? await webView.evaluateJavaScript(script)
        for _ in 0..<6 {
            try? await Task.sleep(nanoseconds: 400_000_000)
            if let value = try? await webView.evaluateJavaScript(slot) as? String, value != "pending" {
                return value
            }
        }
        return "超时"
    }

    private func deviceCounts() async -> String {
        let asyncScript = """
        (function () {
          window.__viaDevices = "pending";
          if (!navigator.mediaDevices || !navigator.mediaDevices.enumerateDevices) { window.__viaDevices = "no-api"; return; }
          navigator.mediaDevices.enumerateDevices().then(function (list) {
            var counts = { video: 0, audio: 0 };
            list.forEach(function (d) {
              if (d.kind === "videoinput") counts.video++;
              if (d.kind === "audioinput") counts.audio++;
            });
            window.__viaDevices = "video=" + counts.video + " audio=" + counts.audio;
          }).catch(function (e) { window.__viaDevices = (e && e.name) || String(e); });
        })();
        """
        _ = try? await webView.evaluateJavaScript(asyncScript)
        for _ in 0..<6 {
            try? await Task.sleep(nanoseconds: 300_000_000)
            if let value = try? await webView.evaluateJavaScript("window.__viaDevices") as? String, value != "pending" {
                return value
            }
        }
        return "超时"
    }
}

extension BrowserController: WKNavigationDelegate {
    nonisolated func webView(_ webView: WKWebView,
                             decidePolicyFor navigationAction: WKNavigationAction,
                             decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let scheme = navigationAction.request.url?.scheme?.lowercased() else {
            decisionHandler(.allow)
            return
        }
        guard ["http", "https", "about", "data"].contains(scheme) else {
            decisionHandler(.cancel)
            return
        }

        // WebKit derives Accept-Language from the system locale, so a spoofed
        // navigator.languages would not match the header. Re-issue main-frame
        // navigations with our own header.
        let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true

        if isMainFrame,
           let url = navigationAction.request.url,
           let host = url.host?.lowercased(),
           host.hasSuffix("capitalone.com"),
           url.path.contains("/image-capture-auto"),
           !captureRoutePrimed.value {
            captureRoutePrimed.value = true
            var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
            components?.path = url.path.replacingOccurrences(
                of: "/image-capture-auto",
                with: "/image-capture-canvas"
            )
            if let redirected = components?.url {
                decisionHandler(.cancel)
                Task { @MainActor in webView.load(URLRequest(url: redirected)) }
                return
            }
        }

        let currentHeader = (navigationAction.request.value(forHTTPHeaderField: "Accept-Language") ?? "").lowercased()
        let primary = acceptLanguageHeader.split(separator: ",").first.map { String($0).lowercased() } ?? ""
        let method = (navigationAction.request.httpMethod ?? "GET").uppercased()
        if isMainFrame,
           ["http", "https"].contains(scheme),
           !primary.isEmpty,
           !currentHeader.contains(primary),
           method == "GET",
           let url = navigationAction.request.url,
           LanguageInjector.shared.shouldRewrite(url.absoluteString) {
            decisionHandler(.cancel)
            Task { @MainActor in
                var request = navigationAction.request
                request.setValue(self.acceptLanguageHeader, forHTTPHeaderField: "Accept-Language")
                webView.load(request)
            }
            return
        }

        decisionHandler(.allow)
    }

    nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let current = webView.url?.absoluteString ?? ""
        Task { @MainActor in
            self.isLoading = false
            self.progress = 1
            self.loadError = nil
            if !current.isEmpty { self.addressText = current }
        }
    }

    nonisolated func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        if let key = webView.url?.absoluteString {
            LanguageInjector.shared.finish(key)
        }
        Task { @MainActor in
            self.isLoading = true
            self.loadError = nil
        }
    }

    nonisolated func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if Self.isBenign(error) {
            Task { @MainActor in self.isLoading = false }
            return
        }
        let message = error.localizedDescription
        Task { @MainActor in
            self.isLoading = false
            self.loadError = message
        }
    }

    nonisolated func webView(_ webView: WKWebView,
                             didFailProvisionalNavigation navigation: WKNavigation!,
                             withError error: Error) {
        if Self.isBenign(error) {
            Task { @MainActor in self.isLoading = false }
            return
        }
        let message = error.localizedDescription
        Task { @MainActor in
            self.isLoading = false
            self.loadError = message
        }
    }

    /// WebContent was killed (memory pressure / watchdog). Reload instead of
    /// leaving the user on a dead white page.
    nonisolated func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        Task { @MainActor in
            self.loadError = nil
            self.webView.reload()
        }
    }
}

extension BrowserController: WKUIDelegate {
    nonisolated func webView(_ webView: WKWebView,
                             createWebViewWith configuration: WKWebViewConfiguration,
                             for navigationAction: WKNavigationAction,
                             windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            let request = URLRequest(url: url)
            Task { @MainActor in self.webView.load(request) }
        }
        return nil
    }

    /// Without this, WKWebView silently denies getUserMedia and any ID / liveness
    /// verification flow (Capital One, banks, KYC) stalls on a blank screen.
    nonisolated func webView(_ webView: WKWebView,
                             requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                             initiatedByFrame frame: WKFrameInfo,
                             type: WKMediaCaptureType,
                             decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        Task { @MainActor in self.mediaCaptureRequests += 1 }
        decisionHandler(.grant)
    }
}

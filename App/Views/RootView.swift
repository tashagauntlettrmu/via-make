import SwiftUI
import WebKit
import UIKit

struct RootView: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var tabs = TabStore()

    @State private var showMenu = false
    @State private var showTabGrid = false
    @State private var showEditor = false
    @State private var showMachine = false
    @State private var showScanner = false
    @State private var showReport = false
    @State private var rows: [SelfCheck.Row] = []

    var body: some View {
        Group {
            if let tab = tabs.current {
                BrowserStack(
                    controller: tab.controller,
                    tabCount: tabs.tabs.count,
                    onTabs: { showTabGrid = true },
                    onMachine: { showMachine = true },
                    onScan: { showScanner = true },
                    onMenu: { showMenu = true }
                )
                .id(tab.id)
            } else {
                Color(.systemBackground).ignoresSafeArea()
            }
        }
        .onAppear {
            guard tabs.tabs.isEmpty else { return }
            let profile = store.selected ?? ProfileGenerator.generate()
            Task {
                if profile.rules.followIP {
                    await store.regenerateSelectedFollowingIP()
                }
                if profile.autoWipeStorage {
                    await SiteData.clearAll()
                }
                tabs.reset(with: store.selected ?? profile)
            }
        }
        .onChange(of: store.selectedID) { _ in
            guard let profile = store.selected else { return }
            if profile.autoWipeStorage {
                Task { await SiteData.clearAll(); tabs.reset(with: profile) }
            } else {
                tabs.reset(with: profile)
            }
        }
        .onChange(of: store.selected?.updatedAt) { _ in
            guard let profile = store.selected else { return }
            if profile.autoWipeStorage {
                Task { await SiteData.clearAll(); tabs.reset(with: profile) }
            } else {
                tabs.reset(with: profile)
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active { tabs.current?.controller.recoverIfNeeded() }
        }
        .sheet(isPresented: $showTabGrid) {
            TabGrid(store: tabs, isPresented: $showTabGrid)
        }
        .sheet(isPresented: $showMenu) {
            MenuSheet(
                onReport: { runSelfCheck() },
                onEdit: {
                    showMenu = false
                    showEditor = true
                },
                onTabs: {
                    showMenu = false
                    showTabGrid = true
                },
                onMachine: {
                    showMenu = false
                    showMachine = true
                }
            )
            .environmentObject(store)
        }
        .sheet(isPresented: $showMachine) {
            MachineCenter(onSelfCheck: { runSelfCheck() }, controller: tabs.current?.controller)
                .environmentObject(store)
        }
        .sheet(isPresented: $showEditor) {
            if let profile = store.selected {
                ProfileEditor(profile: profile).environmentObject(store)
            }
        }
        .sheet(isPresented: $showReport) {
            DiagnosticsView(rows: rows)
        }
        .sheet(isPresented: $showScanner) {
            ScannerView { code in
                showScanner = false
                if let tab = tabs.current {
                    tab.controller.submit(code)
                }
            }
        }
    }

    private func runSelfCheck() {
        showMenu = false
        showMachine = false
        Task {
            rows = await tabs.current?.controller.probe() ?? []
            try? await Task.sleep(nanoseconds: 350_000_000)
            showReport = true
        }
    }
}

private struct BrowserStack: View {
    @ObservedObject var controller: BrowserController
    let tabCount: Int
    let onTabs: () -> Void
    let onMachine: () -> Void
    let onScan: () -> Void
    let onMenu: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            AddressBar(controller: controller, onScan: onScan)
            if controller.isLoading {
                ProgressView(value: min(max(controller.progress, 0), 1))
                    .progressViewStyle(.linear)
                    .frame(height: 2)
            }
            ZStack(alignment: .top) {
                WebContainer(webView: controller.webView)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if let message = controller.loadError {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.orange)
                        Text(message)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer(minLength: 6)
                        Button("重试") { controller.reload() }
                            .font(.system(size: 11, weight: .medium))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.thinMaterial, in: Capsule())
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                }
            }
            BottomBar(
                controller: controller,
                tabCount: tabCount,
                onTabs: onTabs,
                onMachine: onMachine,
                onMenu: onMenu
            )
        }
        .background(Color(.systemBackground))
    }
}

private struct AddressBar: View {
    @ObservedObject var controller: BrowserController
    let onScan: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: controller.webView.url?.scheme == "https" ? "lock.fill" : "globe")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
            TextField("搜索或输入网址", text: $controller.addressText)
                .font(.system(size: 14))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .submitLabel(.go)
                .focused($focused)
                .onSubmit {
                    focused = false
                    controller.submit(controller.addressText)
                }
            if controller.isLoading {
                Button { controller.stop() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.tertiary)
                }
            } else {
                Button { controller.reload() } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            Button(action: onScan) {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
    }
}

private struct BottomBar: View {
    @ObservedObject var controller: BrowserController
    let tabCount: Int
    let onTabs: () -> Void
    let onMachine: () -> Void
    let onMenu: () -> Void

    var body: some View {
        HStack {
            icon("chevron.left") { controller.goBack() }
                .disabled(!controller.canGoBack)
            Spacer()
            icon("chevron.right") { controller.goForward() }
                .disabled(!controller.canGoForward)
            Spacer()
            Button(action: onTabs) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "square.on.square")
                        .font(.system(size: 17))
                    Text("\(tabCount)")
                        .font(.system(size: 9, weight: .semibold))
                        .padding(.horizontal, 3)
                        .padding(.vertical, 0.5)
                        .background(Color.accentColor, in: Capsule())
                        .foregroundStyle(.white)
                        .offset(x: 8, y: -6)
                }
            }
            .foregroundStyle(.primary)
            Spacer()
            Button(action: onMachine) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 16))
            }
            .foregroundStyle(.primary)
            Spacer()
            Button(action: onMenu) {
                Image(systemName: "ellipsis").font(.system(size: 17))
            }
            .foregroundStyle(.primary)
        }
        .padding(.horizontal, 26)
        .padding(.top, 8)
        .padding(.bottom, 4)
        .background(.bar)
    }

    private func icon(_ name: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name).font(.system(size: 17))
        }
        .foregroundStyle(.primary)
    }
}

struct WebContainer: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .systemBackground
        webView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            webView.topAnchor.constraint(equalTo: container.topAnchor),
            webView.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}

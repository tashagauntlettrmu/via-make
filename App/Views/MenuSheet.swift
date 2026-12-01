import SwiftUI

struct MenuSheet: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.dismiss) private var dismiss

    let onReport: () -> Void
    let onEdit: () -> Void
    let onTabs: () -> Void
    let onMachine: () -> Void

    var body: some View {
        NavigationView {
            List {
                Section("浏览") {
                    Button { onTabs() } label: {
                        Label("标签页", systemImage: "square.on.square")
                    }
                }

                Section("指纹") {
                    Button { onMachine() } label: {
                        Label("改机中心", systemImage: "slider.horizontal.3")
                    }
                    Button { onReport() } label: {
                        Label("指纹报告", systemImage: "theatermasks")
                    }
                }

                Section("当前配置") {
                    HStack {
                        Text(store.selected?.name ?? "无")
                            .font(.system(size: 13))
                            .lineLimit(1)
                        Spacer()
                        Text(store.selected?.model ?? "")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    Button { onEdit() } label: {
                        Label("逐项编辑", systemImage: "list.bullet.rectangle")
                    }
                }

                Section {
                    Button {
                        Task { await SiteData.clearAll() }
                    } label: {
                        Label("清空站点数据", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("菜单")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }
}

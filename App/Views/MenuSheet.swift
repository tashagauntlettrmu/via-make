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
                Section("指纹配置") {
                    ForEach(store.profiles) { profile in
                        Button {
                            store.selectedID = profile.id
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(profile.name)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(.primary)
                                    Text("\(profile.model) · iOS \(profile.systemVersion) · \(profile.timezone)")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                if profile.id == store.selectedID {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                        }
                    }
                    Button {
                        store.newRandom()
                        dismiss()
                    } label: {
                        Label("生成新的随机指纹", systemImage: "dice")
                    }
                }

                Section("当前页面") {
                    Button { onReport() } label: {
                        Label("查看指纹报告", systemImage: "theatermasks")
                    }
                    Button { onMachine() } label: {
                        Label("改机中心", systemImage: "slider.horizontal.3")
                    }
                    Button { onTabs() } label: {
                        Label("标签页", systemImage: "square.on.square")
                    }
                }

                Section("当前配置") {
                    Button { onEdit() } label: {
                        Label("逐项编辑", systemImage: "list.bullet.rectangle")
                    }
                    if let profile = store.selected {
                        InfoRow(label: "Serial", value: profile.serial)
                        InfoRow(label: "IDFA", value: profile.idfa)
                        InfoRow(label: "Canvas 种子", value: "\(profile.canvasSeed) / \(profile.canvasOffset)")
                    }
                }

                Section {
                    Text("每次冷启动都使用 nonPersistent 存储：Cookie、localStorage、缓存全部丢弃，需要保留登录态时请在配置里固定一个指纹。")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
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

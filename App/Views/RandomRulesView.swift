import SwiftUI

struct RandomRulesView: View {
    @EnvironmentObject private var store: ProfileStore
    @State private var draft: MakeProfile

    init(profile: MakeProfile) {
        _draft = State(initialValue: profile)
    }

    var body: some View {
        Form {
            Section {
                Text("空池 = 全部可选。选中的项目才会被抽到。")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Section {
                poolHeader(
                    title: "机型池",
                    all: DeviceCatalog.modelNames,
                    selected: $draft.rules.modelPool
                )
                ForEach(DeviceCatalog.modelNames, id: \.self) { name in
                    toggleRow(name, selected: $draft.rules.modelPool)
                }
            } header: {
                Text("机型（\(draft.rules.modelPool.isEmpty ? "全部" : "\(draft.rules.modelPool.count) 个")）")
            }

            Section {
                poolHeader(
                    title: "版本池",
                    all: DeviceCatalog.versions,
                    selected: $draft.rules.versionPool
                )
                ForEach(DeviceCatalog.versions, id: \.self) { version in
                    toggleRow(version, selected: $draft.rules.versionPool)
                }
            } header: {
                Text("系统版本（\(draft.rules.versionPool.isEmpty ? "全部" : "\(draft.rules.versionPool.count) 个")）")
            } footer: {
                Text("生成时会自动过滤掉机型不支持的版本。")
            }

            Section {
                poolHeader(
                    title: "时区池",
                    all: DeviceCatalog.timezones,
                    selected: $draft.rules.timezonePool
                )
                ForEach(DeviceCatalog.timezones, id: \.self) { tz in
                    toggleRow(tz, selected: $draft.rules.timezonePool)
                }
            } header: {
                Text("时区（\(draft.rules.timezonePool.isEmpty ? "全部" : "\(draft.rules.timezonePool.count) 个")）")
            } footer: {
                Text("语言会跟随时区推导，保证 navigator 与 Accept-Language 一致。")
            }

            Section {
                Stepper("最小种子 \(draft.rules.canvasSeedMin)",
                        value: $draft.rules.canvasSeedMin, in: 0...252, step: 4)
                Stepper("最大种子 \(draft.rules.canvasSeedMax)",
                        value: $draft.rules.canvasSeedMax, in: 0...252, step: 4)
            } header: {
                Text("Canvas / WebGL 种子范围")
            } footer: {
                Text("Make 公式要求种子是 4 的倍数，范围会向下取整到 4 的倍数。")
            }
        }
        .navigationTitle("随机参数规则")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { store.update(draft) }
    }

    private func poolHeader(title: String, all: [String], selected: Binding<[String]>) -> some View {
        HStack(spacing: 12) {
            Button("全选") { selected.wrappedValue = all }
                .font(.system(size: 12))
            Button("清空") { selected.wrappedValue = [] }
                .font(.system(size: 12))
            Spacer()
        }
        .buttonStyle(.borderless)
    }

    private func toggleRow(_ value: String, selected: Binding<[String]>) -> some View {
        Button {
            if let index = selected.wrappedValue.firstIndex(of: value) {
                selected.wrappedValue.remove(at: index)
            } else {
                selected.wrappedValue.append(value)
            }
        } label: {
            HStack {
                Text(value)
                    .font(.system(size: 13))
                    .foregroundStyle(.primary)
                Spacer()
                if selected.wrappedValue.contains(value) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
    }
}

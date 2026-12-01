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
                Toggle("跟随 IP 定位", isOn: $draft.rules.followIP)
                Stepper("偏移半径 \(draft.rules.ipOffsetKm) km",
                        value: $draft.rules.ipOffsetKm, in: 0...200, step: 5)
            } header: {
                Text("定位")
            } footer: {
                Text("开启后，换机先查出口 IP：按城市推导时区与坐标，再在半径内随机偏移。关闭则从时区池里抽。")
            }

            poolSection(
                title: "机型",
                all: DeviceCatalog.modelNames,
                selection: $draft.rules.modelPool
            )
            poolSection(
                title: "系统版本",
                all: DeviceCatalog.versions,
                selection: $draft.rules.versionPool,
                footer: "生成时会按机型支持的最高 iOS 自动过滤。"
            )
            poolSection(
                title: "运营商",
                all: DeviceCatalog.carriers.map { $0.name },
                selection: $draft.rules.carrierPool
            )
            poolSection(
                title: "Wi-Fi 名称",
                all: DeviceCatalog.wifiNames,
                selection: $draft.rules.wifiPool
            )
            poolSection(
                title: "时区",
                all: DeviceCatalog.timezones,
                selection: $draft.rules.timezonePool,
                footer: "仅「跟随 IP」关闭时使用；语言固定 en-US。"
            )

            Section {
                Stepper("最小 \(draft.rules.canvasSeedMin)",
                        value: $draft.rules.canvasSeedMin, in: 0...252, step: 4)
                Stepper("最大 \(draft.rules.canvasSeedMax)",
                        value: $draft.rules.canvasSeedMax, in: 0...252, step: 4)
            } header: {
                Text("Canvas / WebGL 种子范围")
            } footer: {
                Text("Make 公式要求 4 的倍数，范围向下取整。")
            }
        }
        .navigationTitle("随机参数规则")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { store.update(draft) }
    }

    private func poolSection(title: String,
                             all: [String],
                             selection: Binding<[String]>,
                             footer: String? = nil) -> some View {
        Section {
            HStack(spacing: 14) {
                Button("全选") { selection.wrappedValue = all }
                    .font(.system(size: 12))
                Button("清空") { selection.wrappedValue = [] }
                    .font(.system(size: 12))
                Spacer()
                Text(selection.wrappedValue.isEmpty ? "全部" : "\(selection.wrappedValue.count) 项")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)

            ForEach(all, id: \.self) { value in
                Button {
                    if let index = selection.wrappedValue.firstIndex(of: value) {
                        selection.wrappedValue.remove(at: index)
                    } else {
                        selection.wrappedValue.append(value)
                    }
                } label: {
                    HStack {
                        Text(value).font(.system(size: 13)).foregroundStyle(.primary)
                        Spacer()
                        if selection.wrappedValue.contains(value) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                }
            }
        } header: {
            Text(title)
        } footer: {
            if let footer { Text(footer) }
        }
    }
}

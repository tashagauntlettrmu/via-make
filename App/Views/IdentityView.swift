import SwiftUI

struct IdentityView: View {
    @EnvironmentObject private var store: ProfileStore
    @State private var draft: MakeProfile

    init(profile: MakeProfile) {
        _draft = State(initialValue: profile)
    }

    var body: some View {
        Form {
            Section {
                row("Serial", draft.serial)
                row("IOPlatformUUID", draft.ioPlatformUUID)
                row("IDFV", draft.idfv)
                row("IDFA", draft.idfa)
                row("OpenUDID", draft.openUDID)
                Button("重新生成全部") {
                    draft.serial = MakeProfile.randomSerial()
                    draft.ioPlatformUUID = UUID().uuidString
                    draft.idfv = UUID().uuidString
                    draft.idfa = MakeProfile.randomIDFA()
                    draft.openUDID = MakeProfile.randomOpenUDID()
                }
            } header: {
                Text("身份")
            } footer: {
                Text("这些值网页读不到，只对原生 App 有意义；保留是为了与改机参数一一对应。")
            }

            Section {
                Toggle("请求里注入 IDFA", isOn: $draft.injectIDFA)
                TextField("字段名", text: $draft.idfaKey)
                    .textInputAutocapitalization(.never)
                Toggle("附加 advertising_id / advertisingIdentifier", isOn: $draft.idfaExtra)
            } header: {
                Text("注入")
            }
        }
        .navigationTitle("身份与注入")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { store.update(draft) }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label).font(.system(size: 13))
            Spacer(minLength: 12)
            Text(value)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }
}

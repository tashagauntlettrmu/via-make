import SwiftUI

struct DiagnosticsView: View {
    let rows: [SelfCheck.Row]
    @Environment(\.dismiss) private var dismiss

    private var failures: Int { rows.filter { !$0.ok }.count }

    var body: some View {
        NavigationView {
            List {
                Section {
                    HStack {
                        Text("自检")
                        Spacer()
                        Text(failures == 0 ? "全部一致" : "\(failures) 处不一致")
                            .foregroundStyle(failures == 0 ? .green : .orange)
                    }
                    .font(.system(size: 13, weight: .medium))
                }
                Section("配置 vs 页面读回") {
                    ForEach(rows) { row in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(row.label)
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Image(systemName: row.ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(row.ok ? .green : .orange)
                            }
                            Text(row.expected)
                                .font(.system(size: 12, design: .monospaced))
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text(row.actual)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(row.ok ? Color.secondary : Color.orange)
                                .lineLimit(2)
                        }
                        .padding(.vertical, 2)
                    }
                }
                Section {
                    Text("第二行是配置期望值，第三行是页面实际读回值。不一致说明该参数没有生效，或页面用了我们覆盖不到的接口。")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("自检报告")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}

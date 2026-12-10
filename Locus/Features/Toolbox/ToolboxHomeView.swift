import SwiftUI

struct ToolboxHomeView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    NavigationLink { LocationGateView() } label: { locationCard }
                        .buttonStyle(.plain)
                }
                .padding(16)
            }
            .background(Color(red: 0.06, green: 0.07, blue: 0.09).ignoresSafeArea())
            .navigationTitle("酷客工具箱")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var locationCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "location.north.fill")
                    .font(.title2)
                    .foregroundStyle(LocusTheme.accent)
                    .frame(width: 48, height: 48)
                    .background(LocusTheme.accent.opacity(0.16), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text("调试定位").font(.title3.bold())
                    Text("模拟位置 · 路线 · 摇杆").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            Text("仅供开发者调试定位使用，进入前会显示使用须知。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.08)))
    }
}

/// 其余功能先保留代码、暂不显示，等逐个确认后再放回首页
struct AboutView: View {
    var body: some View {
        List {
            Section("应用") {
                LabeledContent("名称", value: Bundle.main.kukeDisplayName)
                LabeledContent("版本", value: Bundle.main.kukeVersion)
                LabeledContent("Bundle ID", value: Bundle.main.bundleIdentifier ?? "-")
            }
            Section("说明") {
                Text("本应用基于开源项目 Locus（MIT）改造，定位注入使用 MIT 许可的 idevice FFI。")
                    .font(.footnote)
            }
        }
        .navigationTitle("关于")
    }
}

extension Bundle {
    var kukeDisplayName: String { object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "酷客工具箱" }
    var kukeVersion: String {
        let v = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let b = object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(v) (\(b))"
    }
}

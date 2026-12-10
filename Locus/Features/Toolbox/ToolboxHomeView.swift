import SwiftUI
import DesignFoundation

struct ToolboxHomeView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    NavigationLink { LocationGateView() } label: {
                        DFCard {
                            HStack(spacing: 14) {
                                Image(systemName: "location.north.fill")
                                    .font(.title2)
                                    .foregroundStyle(.white)
                                    .frame(width: 52, height: 52)
                                    .background(
                                        LinearGradient(colors: [Color(hex: 0x8FA3BE), Color(hex: 0x6B7C96)],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("调试定位").font(.headline)
                                    Text("模拟位置 · 路线 · 摇杆")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .buttonStyle(.plain)

                    DFCard {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "info.circle")
                                .foregroundStyle(.secondary)
                            Text("本工具仅供开发者调试定位使用，进入前会显示使用须知。")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(16)
            }
            .background(Color(hex: 0xF4F5F7).ignoresSafeArea())
            .navigationTitle("酷客工具箱")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

struct AboutView: View {
    var body: some View {
        List {
            Section("应用") {
                LabeledContent("名称", value: Bundle.main.kukeDisplayName)
                LabeledContent("版本", value: Bundle.main.kukeVersion)
                LabeledContent("Bundle ID", value: Bundle.main.bundleIdentifier ?? "-")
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

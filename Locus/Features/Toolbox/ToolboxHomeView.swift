import SwiftUI
import DesignFoundation

struct ToolboxHomeView: View {
    @State private var showNotice = false
    @State private var goLocation = false

    private let noticeText = """
    本功能仅供开发者调试定位或授权测试使用，请勿用于任何违法用途（包括但不限于考勤作弊、诈骗、伪造行程记录、规避监管）。

    所有位置修改只在本机生效，本程序不收集、不上传你的位置数据。

    使用本功能产生的一切后果由你自行承担，与开发者无关。
    """

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Button {
                        showNotice = true
                    } label: {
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
                            Image(systemName: "info.circle").foregroundStyle(.secondary)
                            Text("本工具仅供开发者调试定位使用。")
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
            .navigationDestination(isPresented: $goLocation) { LocationGateView() }
            .alert("调试定位使用须知", isPresented: $showNotice) {
                Button("不同意", role: .cancel) { }
                Button("同意并继续") { goLocation = true }
            } message: {
                Text(noticeText)
            }
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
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

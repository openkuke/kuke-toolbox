import SwiftUI
import DesignFoundation

struct ToolboxHomeView: View {
    @State private var showNotice = false
    @State private var goLocation = false
    @State private var path: [Kind] = []

    enum Kind: Hashable {
        case teleprompter, ringLight, decibel, network, wheel, countdown, scripts, settings, locationSlot
    }

    private struct Tool: Identifiable {
        let id = UUID()
        let title: String
        let icon: String
        let tint: Color
        let kind: Kind
    }

    private let tools: [Tool] = [
        .init(title: "提词器",   icon: "text.alignleft",    tint: Color(hex: 0x8E79B8), kind: .teleprompter),
        .init(title: "补光灯",   icon: "lightbulb.fill",    tint: Color(hex: 0xD9A34E), kind: .ringLight),
        .init(title: "分贝仪",   icon: "waveform",          tint: Color(hex: 0x5E8CB8), kind: .decibel),
        .init(title: "网络面板", icon: "network",           tint: Color(hex: 0x5FA37F), kind: .network),
        .init(title: "转盘抽奖", icon: "dice.fill",         tint: Color(hex: 0xA670A8), kind: .wheel),
        .init(title: "倒计时",   icon: "timer",             tint: Color(hex: 0xC47070), kind: .countdown),
        .init(title: "话术库",   icon: "quote.bubble.fill", tint: Color(hex: 0x5E9AA3), kind: .scripts),
        .init(title: "调试定位", icon: "location.north.fill", tint: Color(hex: 0x6B7C96), kind: .locationSlot),
        .init(title: "设置",     icon: "gearshape.fill",    tint: Color(hex: 0x8A8F98), kind: .settings),
    ]

    private let noticeText = """
    本功能仅供开发者调试定位或授权测试使用，请勿用于任何违法用途（包括但不限于考勤作弊、诈骗、伪造行程记录、规避监管）。

    所有位置修改只在本机生效，本程序不收集、不上传你的位置数据。

    使用本功能产生的一切后果由你自行承担，与开发者无关。
    """

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                    ForEach(tools) { tool in
                        Button { tap(tool.kind) } label: { tile(tool) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(14)
            }
            .background(Color(hex: 0xF4F5F7).ignoresSafeArea())
            .navigationTitle("酷客工具箱")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: Kind.self) { kind in destination(kind) }
            .navigationDestination(isPresented: $goLocation) { LocationGateView() }
            .alert("调试定位使用须知", isPresented: $showNotice) {
                Button("不同意", role: .cancel) { }
                Button("同意并继续") { goLocation = true }
            } message: { Text(noticeText) }
        }
    }

    private func tap(_ kind: Kind) {
        if kind == .locationSlot { showNotice = true; return }
        path.append(kind)
    }

    @ViewBuilder
    private func destination(_ kind: Kind) -> some View {
        switch kind {
        case .teleprompter: TeleprompterView()
        case .ringLight:    RingLightView()
        case .decibel:      SoundMeterView()
        case .network:      NetworkPanelView()
        case .wheel:        WheelView()
        case .countdown:    CountdownView()
        case .scripts:      ScriptLibraryView()
        case .settings:     ToolboxSettingsView()
        case .locationSlot: LocationGateView()
        }
    }

    private func tile(_ tool: Tool) -> some View {
        VStack(spacing: 9) {
            Image(systemName: tool.icon)
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(
                    LinearGradient(colors: [tool.tint.opacity(0.82), tool.tint],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                )
            Text(tool.title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color(hex: 0x22262B))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(Color(hex: 0xE8EAEE), lineWidth: 1))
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

struct ToolboxSettingsView: View {
    var body: some View {
        List {
            Section("应用") {
                LabeledContent("名称", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "酷客工具箱")
                LabeledContent("版本", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
            }
            Section("说明") {
                Text("本工具面向直播场景，定位功能仅供开发者调试使用。")
                    .font(.footnote)
            }
        }
        .navigationTitle("设置")
    }
}

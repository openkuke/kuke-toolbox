import SwiftUI
import DesignFoundation

struct ToolboxHomeView: View {
    @State private var showNotice = false
    @State private var goLocation = false

    private struct Tool: Identifiable {
        let id = UUID()
        let title: String
        let icon: String
        let tint: Color
        let kind: Kind
        enum Kind {
            case teleprompter, ringLight, decibel, network, wheel, countdown
            case scripts, checklist, ledger
            case dashboard, hardware, battery, sensors, screenTest, qr, files
            case location, settings
        }
    }

    private let tools: [Tool] = [
        .init(title: "提词器",   icon: "text.alignleft",   tint: Color(hex: 0x8E79B8), kind: .teleprompter),
        .init(title: "补光灯",   icon: "lightbulb.fill",   tint: Color(hex: 0xD9A34E), kind: .ringLight),
        .init(title: "分贝仪",   icon: "waveform",         tint: Color(hex: 0x5E8CB8), kind: .decibel),
        .init(title: "网络面板", icon: "network",          tint: Color(hex: 0x5FA37F), kind: .network),
        .init(title: "转盘抽奖", icon: "dice.fill",        tint: Color(hex: 0xA670A8), kind: .wheel),
        .init(title: "倒计时",   icon: "timer",            tint: Color(hex: 0xC47070), kind: .countdown),
        .init(title: "话术库",   icon: "quote.bubble.fill", tint: Color(hex: 0x5E9AA3), kind: .scripts),
        .init(title: "场控清单", icon: "checklist",        tint: Color(hex: 0xB5A15E), kind: .checklist),
        .init(title: "礼物记账", icon: "yensign.circle.fill", tint: Color(hex: 0x7E86B8), kind: .ledger),
        .init(title: "实时面板", icon: "waveform.path.ecg", tint: Color(hex: 0x5FA37F), kind: .dashboard),
        .init(title: "硬件详情", icon: "cpu",              tint: Color(hex: 0x5E8CB8), kind: .hardware),
        .init(title: "电池健康", icon: "battery.75percent", tint: Color(hex: 0x6BA36B), kind: .battery),
        .init(title: "传感器",   icon: "gyroscope",        tint: Color(hex: 0x5EA39A), kind: .sensors),
        .init(title: "屏幕测试", icon: "rectangle.on.rectangle", tint: Color(hex: 0x8E79B8), kind: .screenTest),
        .init(title: "二维码",   icon: "qrcode",           tint: Color(hex: 0x6B7FB8), kind: .qr),
        .init(title: "文件传输", icon: "folder.fill",      tint: Color(hex: 0xB58F5E), kind: .files),
        .init(title: "调试定位", icon: "location.north.fill", tint: Color(hex: 0x6B7C96), kind: .location),
        .init(title: "设置",     icon: "gearshape.fill",   tint: Color(hex: 0x8A8F98), kind: .settings),
    ]

    private let noticeText = """
    本功能仅供开发者调试定位或授权测试使用，请勿用于任何违法用途（包括但不限于考勤作弊、诈骗、伪造行程记录、规避监管）。

    所有位置修改只在本机生效，本程序不收集、不上传你的位置数据。

    使用本功能产生的一切后果由你自行承担，与开发者无关。
    """

    private var columns: [GridItem] {
        [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12),
         GridItem(.flexible(), spacing: 12)]
    }

    @State private var path: [Tool.Kind] = []

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(tools) { tool in
                        Button { open(tool.kind) } label: { tile(tool) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(14)
            }
            .background(Color(hex: 0xF4F5F7).ignoresSafeArea())
            .navigationTitle("酷客工具箱")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: Tool.Kind.self) { kind in destination(kind) }
            .navigationDestination(isPresented: $goLocation) { LocationGateView() }
            .alert("调试定位使用须知", isPresented: $showNotice) {
                Button("不同意", role: .cancel) { }
                Button("同意并继续") { goLocation = true }
            } message: { Text(noticeText) }
        }
    }

    private func open(_ kind: Tool.Kind) {
        if kind == .location { showNotice = true; return }
        path.append(kind)
    }

    @ViewBuilder
    private func destination(_ kind: Tool.Kind) -> some View {
        switch kind {
        case .teleprompter: TeleprompterView()
        case .ringLight:    RingLightView()
        case .decibel:      SoundMeterView()
        case .network:      NetworkToolsView()
        case .wheel:        WheelView()
        case .countdown:    CountdownView()
        case .scripts:      ScriptLibraryView()
        case .checklist:    ChecklistView()
        case .ledger:       GiftLedgerView()
        case .dashboard:    DashboardView()
        case .hardware:     HardwareDetailView()
        case .battery:      BatteryHealthView()
        case .sensors:      SensorsView()
        case .screenTest:   ScreenTestView()
        case .qr:           QRCodeView()
        case .files:        FileBrowserView()
        case .location:     LocationGateView()
        case .settings:     SettingsView()
        }
    }

    private func tile(_ tool: Tool) -> some View {
        VStack(spacing: 8) {
            Image(systemName: tool.icon)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(
                    LinearGradient(colors: [tool.tint.opacity(0.85), tool.tint],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
            Text(tool.title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(Color(hex: 0x22262B))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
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

struct SettingsView: View {
    var body: some View {
        List {
            Section("应用") {
                LabeledContent("名称", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "酷客工具箱")
                LabeledContent("版本", value: (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"))
            }
            Section("说明") {
                Text("本工具面向直播场景，定位功能仅供开发者调试使用。")
                    .font(.footnote)
            }
        }
        .navigationTitle("设置")
    }
}

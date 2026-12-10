import SwiftUI

struct ToolboxHomeView: View {
    private struct Tool: Identifiable {
        let id = UUID()
        let title: String
        let subtitle: String
        let icon: String
        let tint: Color
        let kind: Kind
        enum Kind { case dashboard, hardware, sensors, screen, sound, qr, location, network, files, speed, battery, about }
    }

    private let tools: [Tool] = [
        .init(title: "实时面板", subtitle: "CPU / 内存 / 网速 / 电量", icon: "waveform.path.ecg", tint: .green, kind: .dashboard),
        .init(title: "硬件详情", subtitle: "芯片 / 屏幕 / 相机 / 存储", icon: "cpu", tint: .blue, kind: .hardware),
        .init(title: "传感器", subtitle: "加速度 / 陀螺仪 / 指南针", icon: "gyroscope", tint: .mint, kind: .sensors),
        .init(title: "屏幕检测", subtitle: "坏点 / 漏光 / 灰阶", icon: "rectangle.on.rectangle", tint: .purple, kind: .screen),
        .init(title: "分贝仪", subtitle: "环境噪音实时测量", icon: "waveform", tint: .orange, kind: .sound),
        .init(title: "二维码", subtitle: "生成 / 保存到相册", icon: "qrcode", tint: .indigo, kind: .qr),
        .init(title: "调试定位", subtitle: "模拟位置 / 路线 / 摇杆", icon: "location.north.fill", tint: LocusTheme.accent, kind: .location),
        .init(title: "网络工具", subtitle: "Ping / DNS / 本机地址", icon: "network", tint: .teal, kind: .network),
        .init(title: "文件传输", subtitle: "浏览器上传下载", icon: "folder.fill", tint: .brown, kind: .files),
        .init(title: "网速测试", subtitle: "延迟 / 下行实测", icon: "speedometer", tint: .yellow, kind: .speed),
        .init(title: "电池健康", subtitle: "电量曲线 / 充电状态", icon: "battery.75percent", tint: .green, kind: .battery),
        .init(title: "关于", subtitle: "版本 / 开源说明", icon: "info.circle.fill", tint: .gray, kind: .about),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                    ForEach(tools) { tool in
                        NavigationLink { destination(tool.kind) } label: { tile(tool) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(Color(red: 0.06, green: 0.07, blue: 0.09).ignoresSafeArea())
            .navigationTitle("酷客工具箱")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    @ViewBuilder
    private func destination(_ kind: Tool.Kind) -> some View {
        switch kind {
        case .dashboard: DashboardView()
        case .hardware: HardwareDetailView()
        case .sensors: SensorsView()
        case .screen: ScreenTestView()
        case .sound: SoundMeterView()
        case .qr: QRCodeView()
        case .location: LocationGateView()
        case .network: NetworkToolsView()
        case .files: FileBrowserView()
        case .speed: SpeedTestView()
        case .battery: BatteryHealthView()
        case .about: AboutView()
        }
    }

    private func tile(_ tool: Tool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: tool.icon)
                .font(.title2)
                .foregroundStyle(tool.tint)
                .frame(width: 44, height: 44)
                .background(tool.tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text(tool.title).font(.headline)
            Text(tool.subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.08)))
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

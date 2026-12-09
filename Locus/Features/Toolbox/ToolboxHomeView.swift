import SwiftUI

/// 工具箱首页：功能宫格
struct ToolboxHomeView: View {
    @EnvironmentObject private var session: SpoofSession
    @EnvironmentObject private var pairing: PairingStore

    private struct Tool: Identifiable {
        let id = UUID()
        let title: String
        let subtitle: String
        let icon: String
        let tint: Color
        let kind: Kind
        enum Kind { case location, device, storage, photos, battery, speed, network, files, about }
    }

    private let tools: [Tool] = [
        .init(title: "虚拟定位", subtitle: "传送 / 路线 / 摇杆", icon: "location.north.fill", tint: LocusTheme.accent, kind: .location),
        .init(title: "设备信息", subtitle: "型号 / 电池 / 存储", icon: "iphone.gen3", tint: .blue, kind: .device),
        .init(title: "存储分析", subtitle: "大文件 / 类型统计", icon: "internaldrive", tint: .teal, kind: .storage),
        .init(title: "相册查重", subtitle: "找相似照片 / 批量删", icon: "photo.on.rectangle.angled", tint: .pink, kind: .photos),
        .init(title: "电池健康", subtitle: "电量曲线 / 充电状态", icon: "battery.75percent", tint: .green, kind: .battery),
        .init(title: "网速测试", subtitle: "下行 / 延迟", icon: "speedometer", tint: .yellow, kind: .speed),
        .init(title: "网络工具", subtitle: "Ping / DNS / 本机地址", icon: "network", tint: .purple, kind: .network),
        .init(title: "文件传输", subtitle: "局域网互传 / 浏览器", icon: "folder.fill", tint: .orange, kind: .files),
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
            .navigationTitle("工具箱")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    @ViewBuilder
    private func destination(_ kind: Tool.Kind) -> some View {
        switch kind {
        case .location: RootView()
        case .device: DeviceInfoView()
        case .storage: StorageAnalysisView()
        case .photos: PhotoDedupeView()
        case .battery: BatteryHealthView()
        case .speed: SpeedTestView()
        case .network: NetworkToolsView()
        case .files: FileBrowserView()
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
                LabeledContent("名称", value: Bundle.main.displayName)
                LabeledContent("版本", value: Bundle.main.shortVersion)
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
    var displayName: String { object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "酷客工具箱" }
    var shortVersion: String {
        let v = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let b = object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(v) (\(b))"
    }
}

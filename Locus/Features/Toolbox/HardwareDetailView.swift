import SwiftUI
import AVFoundation

/// 硬件详情：CPU / 内存 / 屏幕 / 相机 / 存储
struct HardwareDetailView: View {
    var body: some View {
        List {
            Section("处理器") {
                row("芯片", Sysctl.marketingName)
                row("标识", Sysctl.machine)
                row("核心数", "\(Sysctl.cpuCount)")
                row("性能核", Sysctl.perfCores)
                row("能效核", Sysctl.effCores)
                row("主频上限", Sysctl.cpuMaxFreq)
                row("架构", Sysctl.arch)
            }
            Section("内存") {
                row("物理内存", ByteCountFormatter.string(fromByteCount: Int64(ProcessInfo.processInfo.physicalMemory), countStyle: .memory))
                row("页面大小", "\(Sysctl.pageSize) B")
            }
            Section("屏幕") {
                let s = UIScreen.main
                row("逻辑尺寸", "\(Int(s.bounds.width))×\(Int(s.bounds.height)) pt")
                row("物理像素", "\(Int(s.bounds.width * s.scale))×\(Int(s.bounds.height * s.scale)) px")
                row("像素密度", "\(s.scale)x")
                row("最大亮度", "\(Int(s.maximumFramesPerSecond)) Hz 刷新上限")
            }
            Section("相机") {
                ForEach(CameraInfo.list, id: \.self) { c in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(c.name).font(.subheadline)
                        Text("\(c.position) · \(c.resolution)").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Section("存储") {
                let st = StorageInfo.current
                row("总容量", st.total)
                row("可用", st.free)
                ProgressView(value: st.usedRatio)
            }
        }
        .navigationTitle("硬件详情")
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
            Spacer()
            Text(v).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
        }
    }
}

enum Sysctl {
    static func string(_ name: String) -> String {
        var size = 0
        sysctlbyname(name, nil, &size, nil, 0)
        var buf = [CChar](repeating: 0, count: max(1, size))
        sysctlbyname(name, &buf, &size, nil, 0)
        return String(cString: buf)
    }

    static func int(_ name: String) -> Int {
        var value: Int64 = 0
        var size = MemoryLayout<Int64>.size
        sysctlbyname(name, &value, &size, nil, 0)
        return Int(value)
    }

    static var machine: String { string("hw.machine") }
    static var arch: String { string("hw.cputype") }
    static var cpuCount: Int { int("hw.ncpu") }
    static var pageSize: Int { int("hw.pagesize") }

    static var perfCores: String {
        let v = int("hw.perflevel0.logicalcpu")
        return v > 0 ? "\(v)" : "—"
    }
    static var effCores: String {
        let v = int("hw.perflevel1.logicalcpu")
        return v > 0 ? "\(v)" : "—"
    }
    static var cpuMaxFreq: String {
        let hz = int("hw.cpufrequency_max")
        return hz > 0 ? String(format: "%.2f GHz", Double(hz) / 1e9) : "系统不对普通 App 开放"
    }

    /// 机型营销名（常见机型映射，认不出就显示标识）
    static var marketingName: String {
        let m = machine
        let map: [String: String] = [
            "iPhone17,1": "iPhone 16 Pro", "iPhone17,2": "iPhone 16 Pro Max",
            "iPhone17,3": "iPhone 16", "iPhone17,4": "iPhone 16 Plus",
            "iPhone18,1": "iPhone 17 Pro", "iPhone18,2": "iPhone 17 Pro Max",
            "iPhone18,3": "iPhone 17", "iPhone18,4": "iPhone Air",
        ]
        return map[m] ?? m
    }
}

enum CameraInfo {
    struct Cam: Hashable {
        let name: String
        let position: String
        let resolution: String
    }

    static var list: [Cam] {
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .builtInUltraWideCamera, .builtInTelephotoCamera, .builtInTrueDepthCamera],
            mediaType: .video, position: .unspecified)
        return discovery.devices.map { d in
            let dims = d.activeFormat.formatDescription.dimensions
            let pos: String
            switch d.position {
            case .front: pos = "前置"
            case .back: pos = "后置"
            default: pos = "其他"
            }
            return Cam(name: d.localizedName, position: pos, resolution: "\(dims.width)×\(dims.height)")
        }
    }
}

enum StorageInfo {
    struct Info {
        let total: String
        let free: String
        let usedRatio: Double
    }
    static var current: Info {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        let v = try? url.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey])
        let total = Int64(v?.volumeTotalCapacity ?? 0)
        let free = v?.volumeAvailableCapacityForImportantUsage ?? 0
        let fmt = ByteCountFormatter()
        return Info(total: fmt.string(fromByteCount: total),
                    free: fmt.string(fromByteCount: free),
                    usedRatio: total > 0 ? Double(total - free) / Double(total) : 0)
    }
}

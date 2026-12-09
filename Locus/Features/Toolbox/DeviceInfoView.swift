import SwiftUI
import UIKit

/// 设备信息：型号、系统、屏幕、电池、存储、网络
struct DeviceInfoView: View {
    @State private var batteryLevel: Float = UIDevice.current.batteryLevel
    @State private var batteryState: UIDevice.BatteryState = UIDevice.current.batteryState

    private var storage: (used: String, total: String, percent: Double) {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        let vals = try? url.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey])
        let total = Double(vals?.volumeTotalCapacity ?? 0)
        let free = Double(vals?.volumeAvailableCapacityForImportantUsage ?? 0)
        let used = max(0, total - free)
        let fmt = ByteCountFormatter()
        return (fmt.string(fromByteCount: Int64(used)), fmt.string(fromByteCount: Int64(total)), total > 0 ? used / total : 0)
    }

    var body: some View {
        List {
            Section("设备") {
                row("名称", UIDevice.current.name)
                row("型号", Self.hardwareModel)
                row("系统", "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)")
                row("屏幕", "\(Int(UIScreen.main.bounds.width * UIScreen.main.scale))×\(Int(UIScreen.main.bounds.height * UIScreen.main.scale)) @\(Int(UIScreen.main.scale))x")
            }
            Section("电池") {
                row("电量", batteryLevel < 0 ? "未知" : "\(Int(batteryLevel * 100))%")
                row("状态", batteryText)
                Button("刷新") {
                    UIDevice.current.isBatteryMonitoringEnabled = true
                    batteryLevel = UIDevice.current.batteryLevel
                    batteryState = UIDevice.current.batteryState
                }
            }
            Section("存储") {
                row("已用", storage.used)
                row("总量", storage.total)
                ProgressView(value: storage.percent)
            }
            Section("网络") {
                row("本机 IP", NetworkInfo.localIPAddress() ?? "未连接")
                row("Wi‑Fi", NetworkInfo.wifiSSID() ?? "未知")
            }
        }
        .navigationTitle("设备信息")
        .onAppear { UIDevice.current.isBatteryMonitoringEnabled = true }
    }

    private var batteryText: String {
        switch batteryState {
        case .charging: return "充电中"
        case .full: return "已充满"
        case .unplugged: return "使用中"
        default: return "未知"
        }
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
            Spacer()
            Text(v).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
        }
    }

    /// 硬件标识（iPhone18,2 之类）
    static var hardwareModel: String {
        var sysinfo = utsname()
        uname(&sysinfo)
        let machine = withUnsafeBytes(of: &sysinfo.machine) { raw in
            String(cString: raw.bindMemory(to: CChar.self).baseAddress!)
        }
        return machine
    }
}

enum NetworkInfo {
    static func localIPAddress() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }
        for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let family = ptr.pointee.ifa_addr.pointee.sa_family
            guard family == UInt8(AF_INET) else { continue }
            let name = String(cString: ptr.pointee.ifa_name)
            guard name == "en0" else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(ptr.pointee.ifa_addr, socklen_t(ptr.pointee.ifa_addr.pointee.sa_len),
                           &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
                address = String(cString: host)
            }
        }
        return address
    }

    static func wifiSSID() -> String? {
        // iOS 13+ 需要定位权限才能取 SSID，取不到就返回 nil
        return nil
    }
}

import Foundation
import SwiftUI
import Darwin

/// 每秒采样一次的实时指标：CPU、内存、网速、电量
final class LiveMetrics: ObservableObject {
    @Published var cpuUsage: Double = 0          // 0...1
    @Published var memoryUsed: Double = 0        // 0...1
    @Published var memoryUsedBytes: UInt64 = 0
    @Published var memoryTotalBytes: UInt64 = 0
    @Published var downBytesPerSec: Double = 0
    @Published var upBytesPerSec: Double = 0
    @Published var battery: Double = 0
    @Published var batteryCharging = false

    // 曲线数据（最近 60 个点）
    @Published var cpuHistory: [Double] = []
    @Published var memHistory: [Double] = []
    @Published var netDownHistory: [Double] = []

    private var timer: Timer?
    private var prevCPU: (user: UInt32, system: UInt32, idle: UInt32, nice: UInt32)?
    private var prevNet: (rx: UInt64, tx: UInt64)?
    private var prevTime = Date()

    func start() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        tick()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
    }

    func stop() { timer?.invalidate(); timer = nil }

    private func tick() {
        sampleCPU()
        sampleMemory()
        sampleNetwork()
        battery = Double(max(0, UIDevice.current.batteryLevel))
        let st = UIDevice.current.batteryState
        batteryCharging = (st == .charging || st == .full)
        append(&cpuHistory, cpuUsage)
        append(&memHistory, memoryUsed)
        append(&netDownHistory, min(1, downBytesPerSec / 20_000_000))  // 20MB/s 满格
    }

    private func append(_ arr: inout [Double], _ v: Double) {
        arr.append(v)
        if arr.count > 60 { arr.removeFirst(arr.count - 60) }
    }

    private func sampleCPU() {
        var count: natural_t = 0
        var info: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        let result = host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &count, &info, &infoCount)
        guard result == KERN_SUCCESS, let info else { return }
        defer {
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info),
                          vm_size_t(Int(infoCount) * MemoryLayout<integer_t>.stride))
        }
        var user: UInt32 = 0, system: UInt32 = 0, idle: UInt32 = 0, nice: UInt32 = 0
        for i in 0..<Int(count) {
            let base = Int(i) * Int(CPU_STATE_MAX)
            user &+= UInt32(bitPattern: info[base + Int(CPU_STATE_USER)])
            system &+= UInt32(bitPattern: info[base + Int(CPU_STATE_SYSTEM)])
            idle &+= UInt32(bitPattern: info[base + Int(CPU_STATE_IDLE)])
            nice &+= UInt32(bitPattern: info[base + Int(CPU_STATE_NICE)])
        }
        if let prev = prevCPU {
            let dUser = Double(user &- prev.user)
            let dSys = Double(system &- prev.system)
            let dIdle = Double(idle &- prev.idle)
            let dNice = Double(nice &- prev.nice)
            let total = dUser + dSys + dIdle + dNice
            if total > 0 { cpuUsage = (dUser + dSys + dNice) / total }
        }
        prevCPU = (user, system, idle, nice)
    }

    private func sampleMemory() {
        var stats = vm_statistics64()
        var size = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &size)
            }
        }
        guard result == KERN_SUCCESS else { return }
        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let active = UInt64(stats.active_count) * UInt64(pageSize)
        let wired = UInt64(stats.wire_count) * UInt64(pageSize)
        let compressed = UInt64(stats.compressor_page_count) * UInt64(pageSize)
        let used = active + wired + compressed
        memoryUsedBytes = used
        memoryTotalBytes = ProcessInfo.processInfo.physicalMemory
        memoryUsed = memoryTotalBytes > 0 ? Double(used) / Double(memoryTotalBytes) : 0
    }

    private func sampleNetwork() {
        var rx: UInt64 = 0, tx: UInt64 = 0
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return }
        defer { freeifaddrs(ifaddr) }
        for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
            guard let sa = ptr.pointee.ifa_addr, sa.pointee.sa_family == UInt8(AF_LINK) else { continue }
            guard let data = ptr.pointee.ifa_data?.assumingMemoryBound(to: if_data.self) else { continue }
            let name = String(cString: ptr.pointee.ifa_name)
            if name == "en0" || name == "pdp_ip0" {
                rx &+= UInt64(data.pointee.ifi_ibytes)
                tx &+= UInt64(data.pointee.ifi_obytes)
            }
        }
        let now = Date()
        let dt = max(0.2, now.timeIntervalSince(prevTime))
        if let prev = prevNet {
            downBytesPerSec = Double(rx &- prev.rx) / dt
            upBytesPerSec = Double(tx &- prev.tx) / dt
        }
        prevNet = (rx, tx)
        prevTime = now
    }
}

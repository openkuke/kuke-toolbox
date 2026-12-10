import SwiftUI
import UIKit

/// 电池健康：电量曲线、充电记录（循环次数需越狱，这里诚实标注）
struct BatteryHealthView: View {
    struct Sample: Identifiable, Codable {
        let id = UUID()
        let date: Date
        let level: Float
        let charging: Bool
    }

    @State private var samples: [Sample] = []
    @State private var timer: Timer?
    @State private var level: Float = 0
    @State private var charging = false

    private let storeKey = "battery.samples"

    var body: some View {
        List {
            Section("当前") {
                LabeledContent("电量", value: "\(Int(level * 100))%")
                LabeledContent("状态", value: charging ? "充电中" : "使用中")
                LabeledContent("低电量模式", value: ProcessInfo.processInfo.isLowPowerModeEnabled ? "开启" : "关闭")
            }

            Section("最近记录") {
                if samples.isEmpty {
                    Text("还没有记录，保持 App 在前台一会儿").foregroundStyle(.secondary)
                }
                ForEach(samples.suffix(20).reversed()) { s in
                    HStack {
                        Text(s.date, style: .time).font(.caption.monospacedDigit())
                        Spacer()
                        Text("\(Int(s.level * 100))%").font(.caption.monospacedDigit())
                        Image(systemName: s.charging ? "bolt.fill" : "battery.50")
                            .font(.caption2)
                            .foregroundStyle(s.charging ? .green : .secondary)
                    }
                }
            }

            Section {
                Text("说明：iOS 不开放电池循环次数和实际容量给普通 App，需要越狱才能读。这里记录的是电量随时间的变化，可以判断耗电速度和充电是否正常。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("电池健康")
        .onAppear(perform: start)
        .onDisappear { timer?.invalidate(); timer = nil }
    }

    private func start() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        load()
        tick()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in tick() }
    }

    private func tick() {
        level = UIDevice.current.batteryLevel
        charging = UIDevice.current.batteryState == .charging || UIDevice.current.batteryState == .full
        samples.append(Sample(date: Date(), level: max(0, level), charging: charging))
        if samples.count > 500 { samples.removeFirst(samples.count - 500) }
        save()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storeKey),
              let list = try? JSONDecoder().decode([Sample].self, from: data) else { return }
        samples = list
    }

    private func save() {
        if let data = try? JSONEncoder().encode(samples) {
            UserDefaults.standard.set(data, forKey: storeKey)
        }
    }
}

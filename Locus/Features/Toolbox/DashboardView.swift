import SwiftUI

/// 实时面板：CPU / 内存 / 网速 / 电量，每秒刷新 + 迷你曲线
struct DashboardView: View {
    @StateObject private var live = LiveMetrics()

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    gauge(title: "CPU", value: live.cpuUsage, text: pct(live.cpuUsage),
                          color: .green, history: live.cpuHistory)
                    gauge(title: "内存", value: live.memoryUsed,
                          text: bytes(live.memoryUsedBytes), color: .blue, history: live.memHistory)
                }
                HStack(spacing: 12) {
                    speedCard
                    batteryCard
                }
            }
            .padding(16)
        }
        .background(Color(red: 0.06, green: 0.07, blue: 0.09).ignoresSafeArea())
        .navigationTitle("实时面板")
        .onAppear { live.start() }
        .onDisappear { live.stop() }
    }

    private var speedCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("网速").font(.caption).foregroundStyle(.secondary)
            Text(speed(live.downBytesPerSec)).font(.title3.bold().monospacedDigit())
            Text("↑ \(speed(live.upBytesPerSec))").font(.caption2).foregroundStyle(.secondary)
            Sparkline(values: live.netDownHistory, color: .orange)
                .frame(height: 28)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var batteryCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("电量").font(.caption).foregroundStyle(.secondary)
            Text(pct(live.battery)).font(.title3.bold().monospacedDigit())
            HStack(spacing: 4) {
                Image(systemName: live.batteryCharging ? "bolt.fill" : "battery.50")
                    .font(.caption2)
                Text(live.batteryCharging ? "充电中" : "使用中").font(.caption2)
            }
            .foregroundStyle(live.batteryCharging ? .green : .secondary)
            ProgressView(value: live.battery).tint(.green)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func gauge(title: String, value: Double, text: String, color: Color, history: [Double]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(text).font(.title3.bold().monospacedDigit())
            Sparkline(values: history, color: color).frame(height: 28)
            ProgressView(value: min(1, value)).tint(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func pct(_ v: Double) -> String { String(format: "%.0f%%", v * 100) }
    private func bytes(_ v: UInt64) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(v), countStyle: .memory)
    }
    private func speed(_ v: Double) -> String {
        if v < 1024 { return String(format: "%.0f B/s", v) }
        if v < 1024 * 1024 { return String(format: "%.0f KB/s", v / 1024) }
        return String(format: "%.1f MB/s", v / 1024 / 1024)
    }
}

/// 迷你折线
struct Sparkline: View {
    let values: [Double]
    let color: Color

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let maxV = max(0.0001, values.max() ?? 1)
            Path { p in
                guard values.count > 1 else { return }
                for (i, v) in values.enumerated() {
                    let x = w * CGFloat(i) / CGFloat(values.count - 1)
                    let y = h * (1 - CGFloat(v / maxV))
                    if i == 0 { p.move(to: CGPoint(x: x, y: y)) }
                    else { p.addLine(to: CGPoint(x: x, y: y)) }
                }
            }
            .stroke(color, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
        }
    }
}

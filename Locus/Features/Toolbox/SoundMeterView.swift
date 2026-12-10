import SwiftUI
import AVFoundation

/// 分贝仪：麦克风实时声压级 + 峰值
struct SoundMeterView: View {
    @StateObject private var meter = SoundMeter()
    @State private var running = false

    var body: some View {
        List {
            Section("当前") {
                HStack {
                    Text(String(format: "%.1f dB", meter.db))
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Spacer()
                }
                ProgressView(value: min(1, max(0, (meter.db + 20) / 120))).tint(color)
                Text(level).font(.caption).foregroundStyle(.secondary)
            }
            Section("统计") {
                LabeledContent("峰值", value: String(format: "%.1f dB", meter.peak))
                LabeledContent("平均", value: String(format: "%.1f dB", meter.average))
            }
            Section {
                Button(running ? "停止" : "开始测量") { running ? stop() : start() }
                if !meter.denied {
                    Text("需要麦克风权限，声音不会被保存或上传。").font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("麦克风权限被拒绝，请到系统设置里打开。").font(.caption).foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("分贝仪")
        .onDisappear { stop() }
    }

    private var level: String {
        switch meter.db {
        case ..<30: return "很安静"
        case 30..<50: return "安静"
        case 50..<65: return "正常交谈"
        case 65..<80: return "嘈杂"
        case 80..<95: return "很吵"
        default: return "可能伤听力"
        }
    }

    private var color: Color {
        switch meter.db {
        case ..<65: return .green
        case 65..<85: return .orange
        default: return .red
        }
    }

    private func start() { meter.start(); running = true }
    private func stop() { meter.stop(); running = false }
}

final class SoundMeter: ObservableObject {
    @Published var db: Double = -60
    @Published var peak: Double = -60
    @Published var denied = false

    private let engine = AVAudioEngine()
    private var sum = 0.0
    private var count = 0
    private var running = false

    var average: Double { count > 0 ? sum / Double(count) : -60 }

    func start() {
        guard !running else { return }
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] ok in
            guard let self else { return }
            guard ok else { DispatchQueue.main.async { self.denied = true }; return }
            self.begin()
        }
    }

    private func begin() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [])
            try session.setActive(true)
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buf, _ in
                guard let self, let ch = buf.floatChannelData?[0] else { return }
                let n = Int(buf.frameLength)
                guard n > 0 else { return }
                var sumSq = 0.0
                for i in 0..<n { let v = Double(ch[i]); sumSq += v * v }
                let rms = sqrt(sumSq / Double(n))
                let value = 20 * log10(max(rms, 1e-7))
                DispatchQueue.main.async {
                    self.db = value
                    self.peak = max(self.peak, value)
                    self.sum += value; self.count += 1
                }
            }
            engine.prepare()
            try engine.start()
            running = true
        } catch {
            DispatchQueue.main.async { self.denied = true }
        }
    }

    func stop() {
        guard running else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        running = false
        try? AVAudioSession.sharedInstance().setActive(false)
    }
}

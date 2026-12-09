import SwiftUI
import Network

/// 网速测试：下行用 Cloudflare 测速端点，同时测延迟
struct SpeedTestView: View {
    @State private var phase = "待测"
    @State private var downMbps = 0.0
    @State private var latencyMs = 0
    @State private var running = false

    private let testURL = "https://speed.cloudflare.com/__down?bytes=25000000"  // 25MB

    var body: some View {
        Form {
            Section("结果") {
                LabeledContent("下行", value: downMbps > 0 ? String(format: "%.1f Mbps", downMbps) : "—")
                LabeledContent("延迟", value: latencyMs > 0 ? "\(latencyMs) ms" : "—")
                LabeledContent("状态", value: phase)
            }
            Section {
                Button(running ? "测试中…" : "开始测速") { run() }
                    .disabled(running)
                Text("测速会消耗约 25MB 流量，建议在 Wi‑Fi 下进行。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("网速测试")
    }

    private func run() {
        running = true; phase = "测延迟…"; downMbps = 0; latencyMs = 0
        measureLatency { ms in
            latencyMs = ms
            phase = "测下行…"
            measureDown { mbps in
                downMbps = mbps
                phase = mbps > 0 ? "完成" : "失败"
                running = false
            }
        }
    }

    private func measureLatency(_ done: @escaping (Int) -> Void) {
        let start = Date()
        let conn = NWConnection(host: "speed.cloudflare.com", port: 443, using: .tcp)
        var finished = false
        conn.stateUpdateHandler = { st in
            switch st {
            case .ready:
                if !finished { finished = true; done(Int(Date().timeIntervalSince(start) * 1000)); conn.cancel() }
            case .failed, .waiting:
                if !finished { finished = true; done(0); conn.cancel() }
            default: break
            }
        }
        conn.start(queue: .global())
        DispatchQueue.global().asyncAfter(deadline: .now() + 5) {
            if !finished { finished = true; done(0); conn.cancel() }
        }
    }

    private func measureDown(_ done: @escaping (Double) -> Void) {
        guard let url = URL(string: testURL) else { done(0); return }
        let start = Date()
        var bytes: Int64 = 0
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 60
        let session = URLSession(configuration: config, delegate: nil, delegateQueue: nil)
        let task = session.dataTask(with: url) { data, _, _ in
            bytes = Int64(data?.count ?? 0)
            let secs = Date().timeIntervalSince(start)
            let mbps = secs > 0 ? (Double(bytes) * 8 / 1_000_000) / secs : 0
            DispatchQueue.main.async { done(mbps) }
        }
        task.resume()
    }
}

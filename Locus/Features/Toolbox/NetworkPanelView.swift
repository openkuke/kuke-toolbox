import SwiftUI
import Network

/// 网络面板：本机 IP、实时速率、Ping 延迟、下载测速
struct NetworkPanelView: View {
    @State private var ip = "—"
    @State private var down = 0.0
    @State private var up = 0.0
    @State private var host = "www.baidu.com"
    @State private var latency: Int?
    @State private var mbps: Double?
    @State private var testing = false
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    @State private var last: (rx: UInt64, tx: UInt64, t: Date)?

    var body: some View {
        List {
            Section("本机") {
                LabeledContent("IP 地址", value: ip)
                LabeledContent("下行", value: speedText(down))
                LabeledContent("上行", value: speedText(up))
            }
            Section("延迟测试") {
                TextField("域名或 IP", text: $host)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("Ping") { ping() }
                if let latency {
                    LabeledContent("延迟", value: "\(latency) ms")
                }
            }
            Section("下载测速") {
                Button(testing ? "测速中…" : "开始测速") { speedTest() }
                    .disabled(testing)
                if let mbps {
                    LabeledContent("下行", value: String(format: "%.1f Mbps", mbps))
                }
                Text("测速会消耗约 20MB 流量").font(.caption).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("网络面板")
        .onAppear { ip = Self.localIP() ?? "未连接" }
        .onReceive(timer) { _ in sample() }
    }

    private func speedText(_ v: Double) -> String {
        if v < 1024 { return String(format: "%.0f B/s", v) }
        if v < 1024*1024 { return String(format: "%.0f KB/s", v/1024) }
        return String(format: "%.1f MB/s", v/1024/1024)
    }

    private func sample() {
        var rx: UInt64 = 0, tx: UInt64 = 0
        var addrs: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&addrs) == 0, let first = addrs else { return }
        defer { freeifaddrs(addrs) }
        for p in sequence(first: first, next: { $0.pointee.ifa_next }) {
            guard let sa = p.pointee.ifa_addr, sa.pointee.sa_family == UInt8(AF_LINK),
                  let data = p.pointee.ifa_data?.assumingMemoryBound(to: if_data.self) else { continue }
            let name = String(cString: p.pointee.ifa_name)
            if name == "en0" || name == "pdp_ip0" {
                rx &+= UInt64(data.pointee.ifi_ibytes)
                tx &+= UInt64(data.pointee.ifi_obytes)
            }
        }
        let now = Date()
        if let last {
            let dt = max(0.5, now.timeIntervalSince(last.t))
            down = Double(rx &- last.rx) / dt
            up = Double(tx &- last.tx) / dt
        }
        last = (rx, tx, now)
    }

    private func ping() {
        latency = nil
        let start = Date()
        let conn = NWConnection(host: NWEndpoint.Host(host), port: 443, using: .tcp)
        var done = false
        conn.stateUpdateHandler = { st in
            switch st {
            case .ready:
                if !done { done = true; latency = Int(Date().timeIntervalSince(start)*1000); conn.cancel() }
            case .failed, .waiting:
                if !done { done = true; latency = -1; conn.cancel() }
            default: break
            }
        }
        conn.start(queue: .global())
        DispatchQueue.global().asyncAfter(deadline: .now() + 5) {
            if !done { done = true; latency = -1; conn.cancel() }
        }
    }

    private func speedTest() {
        testing = true; mbps = nil
        guard let url = URL(string: "https://speed.cloudflare.com/__down?bytes=20000000") else { testing = false; return }
        let start = Date()
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 60
        URLSession(configuration: cfg).dataTask(with: url) { data, _, _ in
            let bytes = Double(data?.count ?? 0)
            let secs = Date().timeIntervalSince(start)
            DispatchQueue.main.async {
                mbps = secs > 0 ? bytes * 8 / 1_000_000 / secs : 0
                testing = false
            }
        }.resume()
    }

    static func localIP() -> String? {
        var out: String?
        var addrs: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&addrs) == 0, let first = addrs else { return nil }
        defer { freeifaddrs(addrs) }
        for p in sequence(first: first, next: { $0.pointee.ifa_next }) {
            guard p.pointee.ifa_addr.pointee.sa_family == UInt8(AF_INET) else { continue }
            guard String(cString: p.pointee.ifa_name) == "en0" else { continue }
            var buf = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(p.pointee.ifa_addr, socklen_t(p.pointee.ifa_addr.pointee.sa_len),
                           &buf, socklen_t(buf.count), nil, 0, NI_NUMERICHOST) == 0 {
                out = String(cString: buf)
            }
        }
        return out
    }
}

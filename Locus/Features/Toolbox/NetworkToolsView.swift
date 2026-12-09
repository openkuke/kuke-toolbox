import SwiftUI
import Network

/// 网络工具：本机地址、Ping（TCP 探测）、DNS 解析
struct NetworkToolsView: View {
    @State private var host = "www.baidu.com"
    @State private var pingResult = "—"
    @State private var dnsResult = "—"
    @State private var busy = false

    var body: some View {
        Form {
            Section("本机") {
                LabeledContent("IP 地址", value: NetworkInfo.localIPAddress() ?? "未连接")
            }
            Section("探测") {
                TextField("域名或 IP", text: $host)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button(busy ? "检测中…" : "Ping（TCP 443）") { ping() }
                    .disabled(busy)
                LabeledContent("结果", value: pingResult)
                Button("DNS 解析") { dns() }
                    .disabled(busy)
                LabeledContent("解析", value: dnsResult)
            }
        }
        .navigationTitle("网络工具")
    }

    private func ping() {
        busy = true; pingResult = "…"
        let start = Date()
        let conn = NWConnection(host: NWEndpoint.Host(host), port: 443, using: .tcp)
        var done = false
        conn.stateUpdateHandler = { state in
            guard !done else { return }
            switch state {
            case .ready:
                done = true
                let ms = Int(Date().timeIntervalSince(start) * 1000)
                pingResult = "连通 \(ms) ms"
                conn.cancel(); busy = false
            case .failed, .waiting:
                done = true
                pingResult = "失败"
                conn.cancel(); busy = false
            default: break
            }
        }
        conn.start(queue: .global())
        DispatchQueue.global().asyncAfter(deadline: .now() + 5) {
            if !done { done = true; pingResult = "超时"; conn.cancel(); busy = false }
        }
    }

    private func dns() {
        busy = true; dnsResult = "…"
        DispatchQueue.global().async {
            var hints = addrinfo(ai_flags: 0, ai_family: AF_INET, ai_socktype: SOCK_STREAM,
                                 ai_protocol: 0, ai_addrlen: 0, ai_canonname: nil, ai_addr: nil, ai_next: nil)
            var res: UnsafeMutablePointer<addrinfo>?
            let status = getaddrinfo(host, nil, &hints, &res)
            var ips: [String] = []
            if status == 0, let first = res {
                for ptr in sequence(first: first, next: { $0.pointee.ai_next }) {
                    var buf = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    if getnameinfo(ptr.pointee.ai_addr, ptr.pointee.ai_addrlen, &buf, socklen_t(buf.count), nil, 0, NI_NUMERICHOST) == 0 {
                        let ip = String(cString: buf)
                        if !ips.contains(ip) { ips.append(ip) }
                    }
                }
                freeaddrinfo(res)
            }
            DispatchQueue.main.async {
                dnsResult = ips.isEmpty ? "解析失败" : ips.joined(separator: ", ")
                busy = false
            }
        }
    }
}

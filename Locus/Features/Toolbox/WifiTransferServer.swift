import Foundation
import Network

/// 局域网文件服务：浏览器里能看目录、下载、删除、上传
final class WifiTransferServer: ObservableObject {
    @Published private(set) var running = false
    @Published private(set) var port: UInt16 = 0
    @Published private(set) var lastError: String = ""

    private var listener: NWListener?
    private let root: URL
    private let queue = DispatchQueue(label: "kuke.transfer")

    init() {
        root = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func start() {
        guard listener == nil else { return }
        do {
            let params = NWParameters.tcp
            let l = try NWListener(using: params)
            l.newConnectionHandler = { [weak self] conn in self?.handle(conn) }
            l.stateUpdateHandler = { [weak self] state in
                DispatchQueue.main.async {
                    switch state {
                    case .ready:
                        self?.running = true
                        self?.port = l.port?.rawValue ?? 0
                        self?.lastError = ""
                    case .failed(let e):
                        self?.running = false
                        self?.lastError = "\(e)"
                    default: break
                    }
                }
            }
            l.start(queue: queue)
            listener = l
        } catch {
            lastError = "启动失败：\(error)"
        }
    }

    func stop() {
        listener?.cancel(); listener = nil
        DispatchQueue.main.async { self.running = false }
    }

    // MARK: - 连接处理

    private func handle(_ conn: NWConnection) {
        conn.start(queue: queue)
        receive(conn: conn, buffer: Data())
    }

    private func receive(conn: NWConnection, buffer: Data) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            var buf = buffer
            if let data { buf.append(data) }

            // 头部是否收全
            if let headerEnd = buf.range(of: Data("\r\n\r\n".utf8)) {
                let headerData = buf[..<headerEnd.lowerBound]
                let header = String(decoding: headerData, as: UTF8.self)
                let lines = header.components(separatedBy: "\r\n")
                let requestLine = lines.first ?? ""
                let parts = requestLine.components(separatedBy: " ")
                let method = parts.first ?? "GET"
                let path = parts.count > 1 ? parts[1] : "/"

                var contentLength = 0
                for line in lines.dropFirst() {
                    let kv = line.components(separatedBy: ":")
                    if kv.count >= 2, kv[0].lowercased() == "content-length" {
                        contentLength = Int(kv[1].trimmingCharacters(in: .whitespaces)) ?? 0
                    }
                }

                let bodyStart = headerEnd.upperBound
                let body = buf[bodyStart...]
                if body.count >= contentLength {
                    self.route(conn: conn, method: method, path: path, body: Data(body.prefix(contentLength)))
                    return
                }
            }

            if isComplete || error != nil {
                conn.cancel(); return
            }
            self.receive(conn: conn, buffer: buf)
        }
    }

    private func route(conn: NWConnection, method: String, path: String, body: Data) {
        if method == "GET", path == "/" {
            respondIndex(conn: conn); return
        }
        if method == "GET", path.hasPrefix("/file?n=") {
            let name = decodeName(path, prefix: "/file?n=")
            if let data = try? Data(contentsOf: root.appendingPathComponent(name)) {
                send(conn, data: data, type: "application/octet-stream", filename: name)
            } else { send(conn, text: "not found", status: "404 Not Found") }
            return
        }
        if method == "PUT", path.hasPrefix("/upload?n=") {
            let name = decodeName(path, prefix: "/upload?n=")
            do {
                try body.write(to: root.appendingPathComponent(name))
                send(conn, text: "ok", type: "text/plain")
            } catch { send(conn, text: "write failed", status: "500 Internal Server Error") }
            return
        }
        if method == "DELETE", path.hasPrefix("/file?n=") {
            let name = decodeName(path, prefix: "/file?n=")
            try? FileManager.default.removeItem(at: root.appendingPathComponent(name))
            send(conn, text: "deleted", type: "text/plain")
            return
        }
        send(conn, text: "not found", status: "404 Not Found")
    }

    private func decodeName(_ path: String, prefix: String) -> String {
        let raw = String(path.dropFirst(prefix.count))
        return raw.removingPercentEncoding ?? raw
    }

    private func respondIndex(conn: NWConnection) {
        let files = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey])) ?? []
        let ip = DeviceNet.localIP() ?? "未连接"
        var rows = ""
        for f in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let size = (try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            let safe = f.lastPathComponent.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
            rows += """
            <li><span class="n">\(f.lastPathComponent)</span>
            <span class="s">\(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file))</span>
            <a href="/file?n=\(safe)">下载</a>
            <button onclick="del('\(safe)')">删除</button></li>
            """
        }
        let html = """
        <!doctype html><html><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width,initial-scale=1">
        <title>酷客工具箱 · 文件</title>
        <style>
        body{font:15px -apple-system,system-ui;margin:0;background:#0f1116;color:#e9edf5}
        .wrap{max-width:720px;margin:0 auto;padding:20px}
        h1{font-size:19px;margin:0 0 4px}
        .meta{color:#8b93a7;font-size:13px;margin-bottom:18px}
        .card{background:#171a22;border:1px solid #232735;border-radius:14px;padding:14px;margin-bottom:14px}
        ul{list-style:none;padding:0;margin:0}
        li{display:flex;align-items:center;gap:10px;padding:9px 0;border-bottom:1px solid #202433}
        li:last-child{border-bottom:0}
        .n{flex:1;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
        .s{color:#8b93a7;font-size:12px}
        a,button{background:#2a3247;color:#cfe1ff;border:0;border-radius:8px;padding:6px 10px;font-size:13px;text-decoration:none}
        button{background:#3a2530;color:#ffb4c0}
        #up{display:block;width:100%;text-align:center;padding:14px;border:1px dashed #3b4256;border-radius:12px;color:#8b93a7}
        </style></head><body><div class="wrap">
        <h1>酷客工具箱 · 文件</h1>
        <div class="meta">服务器 \(ip):\(port) · 目录 Documents · 共 \(files.count) 个文件</div>
        <div class="card"><input type="file" id="f" multiple>
        <div id="msg" class="meta"></div></div>
        <div class="card"><ul>\(rows.isEmpty ? "<li>还没有文件，用上面的按钮上传</li>" : rows)</ul></div>
        </div>
        <script>
        document.getElementById('f').addEventListener('change', async (e)=>{
          const msg=document.getElementById('msg');
          for (const file of e.target.files) {
            msg.textContent='正在上传 '+file.name+'…';
            const r = await fetch('/upload?n='+encodeURIComponent(file.name), {method:'PUT', body:file});
            msg.textContent = r.ok ? '上传完成 '+file.name : '失败 '+file.name;
          }
          setTimeout(()=>location.reload(), 600);
        });
        async function del(n){ if(!confirm('删除？'))return; await fetch('/file?n='+n,{method:'DELETE'}); location.reload(); }
        </script></body></html>
        """
        send(conn, text: html, type: "text/html; charset=utf-8")
    }

    // MARK: - 发送

    private func send(_ conn: NWConnection, text: String, type: String = "text/plain; charset=utf-8", status: String = "200 OK") {
        send(conn, data: Data(text.utf8), type: type, status: status)
    }

    private func send(_ conn: NWConnection, data: Data, type: String, status: String = "200 OK", filename: String? = nil) {
        var head = "HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\nContent-Length: \(data.count)\r\nConnection: close\r\n"
        if let filename, let enc = filename.addingPercentEncoding(withAllowedCharacters: .alphanumerics) {
            head += "Content-Disposition: attachment; filename*=UTF-8''\(enc)\r\n"
        }
        head += "\r\n"
        var out = Data(head.utf8); out.append(data)
        conn.send(content: out, completion: .contentProcessed { _ in conn.cancel() })
    }
}

enum DeviceNet {
    static func localIP() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }
        for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
            guard ptr.pointee.ifa_addr.pointee.sa_family == UInt8(AF_INET) else { continue }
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
}

import Foundation
import Network

/// 极简 HTTP 文件服务：手机开个端口，电脑浏览器打开就能上传/下载
final class WifiTransferServer: ObservableObject {
    @Published private(set) var running = false
    @Published private(set) var port: UInt16 = 0

    private var listener: NWListener?
    private let root: URL
    private let queue = DispatchQueue(label: "wifi.transfer")

    init() {
        root = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func start() {
        guard listener == nil else { return }
        do {
            let params = NWParameters.tcp
            let l = try NWListener(using: params, on: .any)
            l.newConnectionHandler = { [weak self] conn in self?.handle(conn) }
            l.stateUpdateHandler = { [weak self] state in
                DispatchQueue.main.async {
                    switch state {
                    case .ready:
                        self?.running = true
                        self?.port = l.port?.rawValue ?? 0
                    case .failed, .cancelled:
                        self?.running = false
                    default: break
                    }
                }
            }
            l.start(queue: queue)
            listener = l
        } catch {
            running = false
        }
    }

    func stop() {
        listener?.cancel(); listener = nil
        DispatchQueue.main.async { self.running = false }
    }

    private func handle(_ conn: NWConnection) {
        conn.start(queue: queue)
        conn.receive(minimumIncompleteLength: 1, maximumLength: 16 * 1024) { [weak self] data, _, _, _ in
            guard let self, let data, let request = String(data: data, encoding: .utf8) else {
                conn.cancel(); return
            }
            let firstLine = request.split(separator: "\r\n").first.map(String.init) ?? ""
            let parts = firstLine.split(separator: " ")
            let path = parts.count > 1 ? String(parts[1]) : "/"
            self.respond(conn: conn, path: path)
        }
    }

    private func respond(conn: NWConnection, path: String) {
        if path == "/" {
            let files = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: [.fileSizeKey])) ?? []
            var rows = ""
            for f in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
                let size = (try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                let name = f.lastPathComponent.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? f.lastPathComponent
                rows += "<li><a href=\"/file?n=\(name)\">\(f.lastPathComponent)</a> <small>\(size) B</small></li>"
            }
            let html = """
            <!doctype html><meta name=viewport content="width=device-width,initial-scale=1">
            <title>酷客工具箱 · 文件</title>
            <style>body{font:16px -apple-system;margin:24px}li{margin:8px 0}</style>
            <h2>酷客工具箱 · 文件</h2><p>目录：Documents</p><ul>\(rows.isEmpty ? "<li>（空）</li>" : rows)</ul>
            """
            send(conn: conn, body: html, contentType: "text/html; charset=utf-8")
            return
        }
        if path.hasPrefix("/file?n=") {
            let raw = String(path.dropFirst("/file?n=".count))
            let name = raw.removingPercentEncoding ?? raw
            let file = root.appendingPathComponent(name)
            if let data = try? Data(contentsOf: file) {
                send(conn: conn, body: data, contentType: "application/octet-stream", isData: true)
            } else {
                send(conn: conn, body: "not found", contentType: "text/plain")
            }
            return
        }
        send(conn: conn, body: "not found", contentType: "text/plain")
    }

    private func send(conn: NWConnection, body: Any, contentType: String, isData: Bool = false) {
        let payload = isData ? (body as? Data ?? Data()) : (body as? String ?? "").data(using: .utf8) ?? Data()
        let header = "HTTP/1.1 200 OK\r\nContent-Type: \(contentType)\r\nContent-Length: \(payload.count)\r\nConnection: close\r\n\r\n"
        var out = Data(header.utf8); out.append(payload)
        conn.send(content: out, completion: .contentProcessed { _ in conn.cancel() })
    }
}

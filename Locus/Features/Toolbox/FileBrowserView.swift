import SwiftUI

struct FileBrowserView: View {
    @StateObject private var server = WifiTransferServer()
    @State private var files: [URL] = []

    private var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    var body: some View {
        List {
            Section("电脑访问") {
                HStack {
                    Text(server.running ? "已开启" : "已关闭")
                        .foregroundStyle(server.running ? .green : .secondary)
                    Spacer()
                    Button(server.running ? "关闭" : "开启") {
                        server.running ? server.stop() : server.start()
                    }
                }
                if server.running, let ip = DeviceNet.localIP() {
                    LabeledContent("地址", value: "http://\(ip):\(server.port)")
                }
                if !server.lastError.isEmpty {
                    Text(server.lastError).font(.caption).foregroundStyle(.red)
                }
                Text("手机和电脑连同一个 Wi‑Fi，电脑浏览器打开上面的地址：可看目录、下载、删除、上传。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("文件（\(files.count)）") {
                if files.isEmpty {
                    Text("还没有文件").foregroundStyle(.secondary)
                }
                ForEach(files, id: \.self) { f in
                    HStack {
                        Image(systemName: "doc")
                        Text(f.lastPathComponent).lineLimit(1)
                        Spacer()
                        Text(sizeText(f)).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .onDelete(perform: delete)
            }
        }
        .navigationTitle("文件传输")
        .onAppear(perform: reload)
        .onDisappear { server.stop() }
        .refreshable { reload() }
    }

    private func reload() {
        files = (try? FileManager.default.contentsOfDirectory(at: documents, includingPropertiesForKeys: [.fileSizeKey]))?
            .sorted { $0.lastPathComponent < $1.lastPathComponent } ?? []
    }

    private func sizeText(_ url: URL) -> String {
        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        return ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)
    }

    private func delete(_ offsets: IndexSet) {
        for i in offsets { try? FileManager.default.removeItem(at: files[i]) }
        reload()
    }
}

import SwiftUI

/// 文件：浏览 App 沙盒 Documents，局域网互传
struct FileBrowserView: View {
    @StateObject private var server = WifiTransferServer()
    @State private var files: [URL] = []
    @State private var showImporter = false

    private var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    var body: some View {
        List {
            Section("局域网传输") {
                HStack {
                    Text(server.running ? "已开启" : "已关闭")
                        .foregroundStyle(server.running ? .green : .secondary)
                    Spacer()
                    Button(server.running ? "关闭" : "开启") {
                        server.running ? server.stop() : server.start()
                    }
                }
                if server.running, let ip = NetworkInfo.localIPAddress() {
                    LabeledContent("电脑访问", value: "http://\(ip):\(server.port)")
                        .font(.footnote)
                }
                Text("手机和电脑连同一个 Wi‑Fi，电脑浏览器打开上面的地址即可下载文件。")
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
        .navigationTitle("文件")
        .onAppear(perform: reload)
        .onDisappear { server.stop() }
    }

    private func reload() {
        files = (try? FileManager.default.contentsOfDirectory(at: documents, includingPropertiesForKeys: [.fileSizeKey]))?.sorted { $0.lastPathComponent < $1.lastPathComponent } ?? []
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

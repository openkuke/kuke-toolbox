import SwiftUI

/// 存储分析：本 App 占用、大文件排行、按类型统计
struct StorageAnalysisView: View {
    struct Item: Identifiable {
        let id = UUID()
        let url: URL
        let size: Int64
        var name: String { url.lastPathComponent }
        var kind: String { url.pathExtension.isEmpty ? "其他" : url.pathExtension.lowercased() }
    }

    @State private var items: [Item] = []
    @State private var scanning = false
    @State private var total: Int64 = 0
    @State private var free: Int64 = 0
    @State private var capacity: Int64 = 0

    var body: some View {
        List {
            Section("设备存储") {
                LabeledContent("总容量", value: fmt(capacity))
                LabeledContent("可用", value: fmt(free))
                if capacity > 0 {
                    ProgressView(value: Double(capacity - free) / Double(capacity))
                }
                LabeledContent("本 App 文件", value: fmt(total))
            }

            Section("按类型") {
                ForEach(kindSummary, id: \.0) { kind, size in
                    HStack {
                        Text(kind)
                        Spacer()
                        Text(fmt(size)).foregroundStyle(.secondary)
                    }
                }
            }

            Section("最大的文件") {
                if scanning {
                    ProgressView("扫描中…")
                } else if items.isEmpty {
                    Text("没有文件").foregroundStyle(.secondary)
                }
                ForEach(items.prefix(30)) { item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name).lineLimit(1)
                            Text(item.kind.uppercased()).font(.caption2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(fmt(item.size)).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .onDelete(perform: delete)
            }

            Section {
                Text("说明：受 iOS 沙盒限制，这里统计的是本 App 能访问的文件（Documents 等），看不到其他 App 的数据。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("存储分析")
        .toolbar { Button("重新扫描") { scan() } }
        .onAppear { scan() }
    }

    private var kindSummary: [(String, Int64)] {
        var map: [String: Int64] = [:]
        for i in items { map[i.kind, default: 0] += i.size }
        return map.sorted { $0.value > $1.value }
    }

    private func scan() {
        scanning = true
        DispatchQueue.global().async {
            let fm = FileManager.default
            let root = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
            var found: [Item] = []
            if let e = fm.enumerator(at: root, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey]) {
                for case let url as URL in e {
                    guard let v = try? url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
                          v.isRegularFile == true else { continue }
                    found.append(Item(url: url, size: Int64(v.fileSize ?? 0)))
                }
            }
            found.sort { $0.size > $1.size }
            let vol = try? root.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey])
            DispatchQueue.main.async {
                items = found
                total = found.reduce(0) { $0 + $1.size }
                capacity = Int64(vol?.volumeTotalCapacity ?? 0)
                free = vol?.volumeAvailableCapacityForImportantUsage ?? 0
                scanning = false
            }
        }
    }

    private func delete(_ offsets: IndexSet) {
        for i in offsets {
            try? FileManager.default.removeItem(at: items[i].url)
        }
        scan()
    }

    private func fmt(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}

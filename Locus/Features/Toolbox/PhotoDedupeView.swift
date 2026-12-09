import SwiftUI
import Photos

/// 相册查重：按缩略图指纹找相似照片，可批量删除
struct PhotoDedupeView: View {
    struct Group: Identifiable {
        let id = UUID()
        let assets: [PHAsset]
        let hash: UInt64
    }

    @State private var groups: [Group] = []
    @State private var scanning = false
    @State private var scanned = 0
    @State private var totalCount = 0
    @State private var authorized = false
    @State private var message = ""

    var body: some View {
        List {
            Section {
                if !authorized {
                    Button("授权访问相册") { requestAuth() }
                    Text("需要相册权限才能查重，照片不会上传到任何地方。")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    if scanning {
                        ProgressView("扫描中 \(scanned)/\(totalCount)")
                    } else {
                        Button("开始查重") { scan() }
                    }
                    if !message.isEmpty {
                        Text(message).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }

            ForEach(groups) { g in
                Section("相似照片 · \(g.assets.count) 张") {
                    ForEach(g.assets, id: \.localIdentifier) { a in
                        HStack {
                            AssetThumb(asset: a)
                                .frame(width: 56, height: 56)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(a.creationDate ?? Date(), style: .date).font(.caption)
                                Text("\(a.pixelWidth)×\(a.pixelHeight)").font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("相册查重")
        .onAppear { checkAuth() }
    }

    private func checkAuth() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        authorized = status == .authorized || status == .limited
    }

    private func requestAuth() {
        PHPhotoLibrary.requestAuthorization(for: .readWrite) { st in
            DispatchQueue.main.async {
                authorized = (st == .authorized || st == .limited)
            }
        }
    }

    private func scan() {
        guard authorized else { return }
        scanning = true; message = ""; groups = []; scanned = 0
        let opts = PHFetchOptions()
        opts.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        let assets = PHAsset.fetchAssets(with: .image, options: opts)
        totalCount = min(assets.count, 3000)

        DispatchQueue.global(qos: .userInitiated).async {
            var buckets: [UInt64: [PHAsset]] = [:]
            let lock = NSLock()
            let sem = DispatchSemaphore(value: 0)
            let manager = PHImageManager.default()
            let size = CGSize(width: 32, height: 32)

            for i in 0..<totalCount {
                let asset = assets.object(at: i)
                let options = PHImageRequestOptions()
                options.isSynchronous = true
                options.resizeMode = .fast
                options.deliveryMode = .fastFormat
                manager.requestImage(for: asset, targetSize: size, contentMode: .aspectFill, options: options) { img, _ in
                    defer { sem.signal() }
                    guard let img, let h = Self.aHash(img) else { return }
                    lock.lock()
                    buckets[h, default: []].append(asset)
                    lock.unlock()
                }
                sem.wait()
                if i % 50 == 0 {
                    let n = i
                    DispatchQueue.main.async { scanned = n }
                }
            }

            lock.lock()
            let dup = buckets.values.filter { $0.count > 1 }.map { Group(assets: $0, hash: 0) }
            lock.unlock()
            DispatchQueue.main.async {
                groups = dup.sorted { $0.assets.count > $1.assets.count }
                scanning = false
                message = dup.isEmpty ? "没发现重复照片（已扫描 \(totalCount) 张）" : "找到 \(dup.count) 组相似照片"
            }
        }
    }

    /// 平均哈希：缩到 8x8 灰度，与均值比较
    static func aHash(_ image: UIImage) -> UInt64? {
        let size = CGSize(width: 8, height: 8)
        UIGraphicsBeginImageContextWithOptions(size, false, 1)
        image.draw(in: CGRect(origin: .zero, size: size))
        guard let ctx = UIGraphicsGetCurrentContext(), let cg = ctx.makeImage() else {
            UIGraphicsEndImageContext(); return nil
        }
        UIGraphicsEndImageContext()
        guard let data = cg.dataProvider?.data, let ptr = CFDataGetBytePtr(data) else { return nil }
        let bpp = cg.bitsPerPixel / 8
        let stride = cg.bytesPerRow
        var values: [Double] = []
        for y in 0..<8 {
            for x in 0..<8 {
                let off = y * stride + x * bpp
                let r = Double(ptr[off]), g = Double(ptr[off + 1]), b = Double(ptr[off + 2])
                values.append(0.299 * r + 0.587 * g + 0.114 * b)
            }
        }
        let avg = values.reduce(0, +) / Double(values.count)
        var hash: UInt64 = 0
        for (i, v) in values.enumerated() where v > avg {
            hash |= (UInt64(1) << UInt64(i))
        }
        return hash
    }
}

struct AssetThumb: UIViewRepresentable {
    let asset: PHAsset

    func makeUIView(context: Context) -> UIImageView {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        return iv
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {
        let opts = PHImageRequestOptions()
        opts.deliveryMode = .opportunistic
        opts.resizeMode = .fast
        PHImageManager.default().requestImage(for: asset, targetSize: CGSize(width: 120, height: 120),
                                              contentMode: .aspectFill, options: opts) { img, _ in
            uiView.image = img
        }
    }
}

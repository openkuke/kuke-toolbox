import SwiftUI
import CoreImage.CIFilterBuiltins

/// 二维码：文本生成 + 保存到相册
struct QRCodeView: View {
    @State private var text = "https://github.com/ccch1mneyyy/dsh-go"
    @State private var saved = false

    var body: some View {
        List {
            Section("内容") {
                TextField("输入文字或链接", text: $text, axis: .vertical)
                    .lineLimit(2...5)
            }
            Section("二维码") {
                HStack {
                    Spacer()
                    if let img = QRCode.image(for: text) {
                        Image(uiImage: img)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 240, height: 240)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        Text("内容为空").foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                Button(saved ? "已保存到相册" : "保存到相册") { save() }
                    .disabled(QRCode.image(for: text) == nil || saved)
            }
        }
        .navigationTitle("二维码")
    }

    private func save() {
        guard let img = QRCode.image(for: text) else { return }
        UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
        saved = true
    }
}

enum QRCode {
    static func image(for text: String) -> UIImage? {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let out = filter.outputImage else { return nil }
        let scaled = out.transformed(by: CGAffineTransform(scaleX: 12, y: 12))
        let ctx = CIContext()
        guard let cg = ctx.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

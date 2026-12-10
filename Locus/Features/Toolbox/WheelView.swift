import SwiftUI

/// 转盘抽奖：可编辑选项，转动后随机落点
struct WheelView: View {
    @AppStorage("wheel.items") private var stored = "关注主播,点赞,送礼物,连麦,点歌,下播"
    @State private var items: [String] = []
    @State private var rotation: Double = 0
    @State private var spinning = false
    @State private var result: String = ""
    @State private var showEditor = false

    private let palette: [Color] = [
        Color(hex: 0x9BB0C9), Color(hex: 0xC9B79B), Color(hex: 0xA9C4A6),
        Color(hex: 0xC4A6B8), Color(hex: 0xA6BFC4), Color(hex: 0xC4C0A6)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                ZStack {
                    if items.isEmpty {
                        Text("先添加选项").foregroundStyle(.secondary)
                    } else {
                        wheel
                    }
                    // 指针
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.title)
                        .foregroundStyle(.red)
                        .offset(y: -150)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 10)

                if !result.isEmpty {
                    Text("结果：\(result)")
                        .font(.title3.bold())
                        .foregroundStyle(Color(hex: 0x3A4553))
                }

                Button {
                    spin()
                } label: {
                    Label(spinning ? "转动中…" : "开始抽奖", systemImage: "dice.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(spinning || items.isEmpty)
                .padding(.horizontal, 20)

                Button("编辑选项") { showEditor = true }
                    .foregroundStyle(.secondary)

                Spacer()
            }
            .navigationTitle("转盘抽奖")
            .sheet(isPresented: $showEditor) { editor }
            .onAppear {
                items = stored.split(separator: ",").map(String.init)
            }
        }
    }

    private var wheel: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, 320)
            let step = 360.0 / Double(max(items.count, 1))
            ZStack {
                ForEach(Array(items.enumerated()), id: \.offset) { idx, name in
                    WheelSlice(start: step * Double(idx), end: step * Double(idx + 1), size: size)
                        .fill(palette[idx % palette.count])
                    WheelLabel(text: name, angle: step * Double(idx) + step / 2, size: size)
                }
            }
            .frame(width: size, height: size)
            .rotationEffect(.degrees(rotation))
            .frame(maxWidth: .infinity)
        }
        .frame(height: 340)
    }

    private var editor: some View {
        NavigationStack {
            Form {
                Section("选项（逗号分隔）") {
                    TextField("关注主播,点赞,送礼物", text: $stored, axis: .vertical)
                        .lineLimit(3...8)
                }
                Section {
                    Button("保存并刷新") {
                        items = stored.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
                        showEditor = false
                    }
                }
            }
            .navigationTitle("编辑选项")
        }
    }

    private func spin() {
        guard !spinning, !items.isEmpty else { return }
        spinning = true
        result = ""
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let extra = Double.random(in: 1440...2160)
        withAnimation(.easeOut(duration: 3.2)) {
            rotation += extra
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.3) {
            spinning = false
            let step = 360.0 / Double(items.count)
            let normalized = (360 - rotation.truncatingRemainder(dividingBy: 360))
            let idx = Int((normalized / step).rounded(.down)) % items.count
            result = items[idx]
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
}

private struct WheelSlice: Shape {
    let start: Double
    let end: Double
    let size: CGFloat
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        p.move(to: center)
        p.addArc(center: center, radius: radius,
                 startAngle: .degrees(start - 90), endAngle: .degrees(end - 90), clockwise: false)
        p.closeSubpath()
        return p
    }
}

private struct WheelLabel: View {
    let text: String
    let angle: Double
    let size: CGFloat
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            .rotationEffect(.degrees(angle))
            .offset(y: -size * 0.30)
            .rotationEffect(.degrees(90))
    }
}

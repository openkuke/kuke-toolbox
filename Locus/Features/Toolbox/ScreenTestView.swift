import SwiftUI

/// 屏幕检测：纯色轮播查坏点/漏光，附网格与灰阶
struct ScreenTestView: View {
    private let colors: [(String, Color)] = [
        ("红", .red), ("绿", .green), ("蓝", .blue), ("白", .white),
        ("黑", .black), ("灰", Color(white: 0.5)), ("青", .cyan), ("品红", .pink)
    ]
    @State private var index = 0
    @State private var showGrid = false
    @State private var fullScreen = false

    var body: some View {
        ZStack {
            colors[index].1.ignoresSafeArea()
            if showGrid {
                GridOverlay().stroke(Color.red.opacity(0.7), lineWidth: 1).ignoresSafeArea()
            }
            VStack(spacing: 20) {
                Spacer()
                if !fullScreen {
                    Text(colors[index].0)
                        .font(.title2.bold())
                        .foregroundStyle(contrast)
                    HStack(spacing: 12) {
                        Button("上一个") { index = (index - 1 + colors.count) % colors.count }
                        Button("下一个") { index = (index + 1) % colors.count }
                    }
                    .buttonStyle(.bordered)
                    HStack(spacing: 12) {
                        Toggle("网格", isOn: $showGrid).labelsHidden()
                        Button("全屏") { fullScreen = true }
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button("退出全屏") { fullScreen = false }
                        .buttonStyle(.bordered)
                }
                Spacer()
            }
            .padding()
        }
        .navigationTitle("屏幕检测")
        .onTapGesture {
            if fullScreen { index = (index + 1) % colors.count }
        }
    }

    private var contrast: Color {
        let dark: Set<String> = ["黑", "蓝", "品红", "红"]
        return dark.contains(colors[index].0) ? .white : .black
    }
}

struct GridOverlay: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let n = 10
        for i in 0...n {
            let x = rect.width * CGFloat(i) / CGFloat(n)
            p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: rect.height))
            let y = rect.height * CGFloat(i) / CGFloat(n)
            p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: rect.width, y: y))
        }
        return p
    }
}

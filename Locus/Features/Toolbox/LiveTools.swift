import SwiftUI
import AVFoundation

// MARK: - 补光灯
struct RingLightView: View {
    @AppStorage("ring.hue") private var hue: Double = 0.12
    @AppStorage("ring.bright") private var bright: Double = 1.0
    @State private var showControls = true

    var body: some View {
        ZStack {
            color.ignoresSafeArea()
            if showControls {
                VStack {
                    Spacer()
                    VStack(spacing: 14) {
                        HStack {
                            Image(systemName: "sun.max")
                            Slider(value: $hue, in: 0...1)
                            Image(systemName: "thermometer.sun")
                        }
                        HStack {
                            Image(systemName: "sun.min")
                            Slider(value: $bright, in: 0.1...1)
                            Image(systemName: "sun.max.fill")
                        }
                    }
                    .foregroundStyle(.black.opacity(0.6))
                    .padding(18)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    .padding()
                }
            }
        }
        .navigationTitle("补光灯")
        .navigationBarTitleDisplayMode(.inline)
        .onTapGesture { withAnimation { showControls.toggle() } }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    /// 色温从暖到冷，亮度用叠加黑层控制
    private var color: Color {
        let warm = Color(red: 1.0, green: 0.86, blue: 0.66)
        let cool = Color(red: 0.86, green: 0.93, blue: 1.0)
        return hue < 0.5
            ? blend(warm, Color.white, t: hue * 2)
            : blend(Color.white, cool, t: (hue - 0.5) * 2)
    }

    private func blend(_ a: Color, _ b: Color, t: Double) -> Color {
        let ui1 = UIColor(a), ui2 = UIColor(b)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        ui1.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        ui2.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = CGFloat(t)
        return Color(red: Double(r1 + (r2 - r1) * t),
                     green: Double(g1 + (g2 - g1) * t),
                     blue: Double(b1 + (b2 - b1) * t))
            .opacity(bright)
    }
}

// MARK: - 倒计时
struct CountdownView: View {
    @State private var total: Int = 180
    @State private var remaining: Int = 180
    @State private var running = false
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let presets = [60, 180, 300, 600]

    var body: some View {
        VStack(spacing: 26) {
            ZStack {
                Circle()
                    .stroke(Color.black.opacity(0.06), lineWidth: 14)
                Circle()
                    .trim(from: 0, to: total > 0 ? Double(remaining) / Double(total) : 0)
                    .stroke(remaining <= 10 ? Color.red : Color.accentColor,
                            style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 4) {
                    Text(timeText).font(.system(size: 64, weight: .bold, design: .rounded)).monospacedDigit()
                    Text(running ? "进行中" : "已暂停").font(.caption).foregroundStyle(.secondary)
                }
            }
            .frame(width: 260, height: 260)
            .padding(.top, 20)

            HStack(spacing: 10) {
                ForEach(presets, id: \.self) { s in
                    Button("\(s / 60)分") { set(s) }
                        .buttonStyle(.bordered)
                }
            }

            HStack(spacing: 16) {
                Button {
                    running.toggle()
                } label: {
                    Label(running ? "暂停" : "开始", systemImage: running ? "pause.fill" : "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button {
                    set(total); running = false
                } label: {
                    Label("重置", systemImage: "arrow.counterclockwise").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
            .padding(.horizontal, 20)

            Spacer()
        }
        .navigationTitle("倒计时")
        .onReceive(timer) { _ in
            guard running, remaining > 0 else { return }
            remaining -= 1
            if remaining == 0 {
                running = false
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
        .onDisappear { running = false }
    }

    private var timeText: String {
        String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }

    private func set(_ s: Int) {
        total = s; remaining = s; running = false
    }
}

// MARK: - 话术库
struct ScriptLibraryView: View {
    @AppStorage("scripts.json") private var stored = "[]"
    @State private var items: [String] = []
    @State private var newText = ""
    @State private var copied: String?

    private let defaults = [
        "欢迎来到直播间，喜欢主播的点点关注～",
        "家人们，一号链接已经上了，手慢无！",
        "倒计时 3 分钟，这个价格只有今天有。",
        "感谢 XX 的礼物，谢谢支持！"
    ]

    var body: some View {
        List {
            Section("快捷话术") {
                if items.isEmpty {
                    Text("还没有话术，下面添加").foregroundStyle(.secondary)
                }
                ForEach(items, id: \.self) { s in
                    Button {
                        UIPasteboard.general.string = s
                        copied = s
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                    } label: {
                        HStack(alignment: .top) {
                            Text(s).font(.callout).foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: copied == s ? "checkmark.circle.fill" : "doc.on.doc")
                                .foregroundStyle(copied == s ? .green : .secondary)
                        }
                    }
                }
                .onDelete { idx in
                    items.remove(atOffsets: idx); save()
                }
            }
            Section("新增") {
                TextField("输入一句话术", text: $newText, axis: .vertical).lineLimit(1...4)
                Button("加入话术库") {
                    let t = newText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !t.isEmpty else { return }
                    items.append(t); newText = ""; save()
                }
            }
            Section("推荐") {
                ForEach(defaults.filter { !items.contains($0) }, id: \.self) { s in
                    Button {
                        items.append(s); save()
                    } label: {
                        Label(s, systemImage: "plus.circle").font(.footnote)
                    }
                }
            }
        }
        .navigationTitle("话术库")
        .onAppear(perform: load)
    }

    private func load() {
        if let data = stored.data(using: .utf8),
           let arr = try? JSONDecoder().decode([String].self, from: data) {
            items = arr
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            stored = String(data: data, encoding: .utf8) ?? "[]"
        }
    }
}

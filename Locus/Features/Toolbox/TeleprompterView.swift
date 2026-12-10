import SwiftUI
import Speech
import AVFoundation

/// 提词器：匀速滚动 / 语音跟随（说话才滚）/ 镜像 / 常亮
struct TeleprompterView: View {
    @AppStorage("tp.script") private var script = "欢迎来到直播间！\n\n今天给大家带来三款新品，先看第一款——"
    @State private var speed: Double = 40          // pt/s
    @State private var fontSize: Double = 34
    @State private var mirror = false
    @State private var playing = false
    @State private var offset: CGFloat = 0
    @State private var voiceMode = false
    @State private var voiceLevel: Double = 0
    @State private var editing = false

    @StateObject private var speech = SpeechLevel()
    private let tick = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color.black.ignoresSafeArea()
                ScrollView(.vertical, showsIndicators: false) {
                    Text(script.isEmpty ? "点右上角编辑，粘贴你的口播稿" : script)
                        .font(.system(size: fontSize, weight: .semibold))
                        .foregroundStyle(.white.opacity(script.isEmpty ? 0.4 : 1))
                        .lineSpacing(fontSize * 0.35)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 120)
                        .offset(y: -offset)
                }
                .scaleEffect(x: mirror ? -1 : 1, y: 1)

                VStack {
                    Spacer()
                    controls
                }
            }
            .navigationTitle("提词器")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(editing ? "完成" : "编辑") { editing.toggle() }
                }
            }
            .sheet(isPresented: $editing) {
                editor
            }
            .onReceive(tick) { _ in advance() }
            .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
            .onDisappear {
                UIApplication.shared.isIdleTimerDisabled = false
                speech.stop()
            }
        }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 14) {
                Button {
                    playing.toggle()
                    if playing && voiceMode { speech.start() } else { speech.stop() }
                } label: {
                    Image(systemName: playing ? "pause.fill" : "play.fill")
                        .font(.title2).foregroundStyle(.white)
                        .frame(width: 54, height: 54)
                        .background(playing ? Color.red : Color.green, in: Circle())
                }
                Button {
                    offset = 0
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.title3).foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Color.white.opacity(0.15), in: Circle())
                }
                Spacer()
                Toggle(isOn: $voiceMode) {
                    Label("语音跟随", systemImage: "mic.fill")
                        .labelStyle(.titleAndIcon)
                        .font(.footnote).foregroundStyle(.white)
                }
                .labelsHidden()
                .frame(width: 50)
                Label("", systemImage: "mic.fill")
                    .font(.footnote)
                    .foregroundStyle(voiceMode ? .green : .white.opacity(0.4))
            }
            HStack(spacing: 12) {
                Image(systemName: "tortoise").foregroundStyle(.white.opacity(0.6))
                Slider(value: $speed, in: 10...120)
                Image(systemName: "hare").foregroundStyle(.white.opacity(0.6))
            }
            HStack(spacing: 12) {
                Image(systemName: "textformat.size").foregroundStyle(.white.opacity(0.6))
                Slider(value: $fontSize, in: 20...64)
                Toggle(isOn: $mirror) {
                    Image(systemName: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                        .foregroundStyle(.white)
                }.labelsHidden().frame(width: 50)
            }
        }
        .padding(16)
        .background(.ultraThinMaterial.opacity(0.9), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private var editor: some View {
        NavigationStack {
            TextEditor(text: $script)
                .font(.body)
                .padding()
                .navigationTitle("口播稿")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完成") { editing = false }
                    }
                }
        }
    }

    private func advance() {
        guard playing else { return }
        if voiceMode {
            // 只有检测到有人在说话才滚
            guard speech.level > 0.06 else { return }
            offset += CGFloat(speed) * 0.05 * min(2.0, 0.6 + speech.level * 3)
        } else {
            offset += CGFloat(speed) * 0.05
        }
    }
}

/// 用语音识别做「是否在说话」的判断（不保存任何内容）
final class SpeechLevel: ObservableObject {
    @Published var level: Double = 0
    private let engine = AVAudioEngine()
    private var running = false
    private var authorized = false

    func start() {
        guard !running else { return }
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] ok in
            guard let self, ok else { return }
            SFSpeechRecognizer.requestAuthorization { st in
                DispatchQueue.main.async {
                    self.authorized = (st == .authorized)
                    self.begin()
                }
            }
        }
    }

    private func begin() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [])
            try session.setActive(true)
            let input = engine.inputNode
            let fmt = input.outputFormat(forBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: fmt) { [weak self] buf, _ in
                guard let self, let ch = buf.floatChannelData?[0] else { return }
                let n = Int(buf.frameLength); guard n > 0 else { return }
                var sum = 0.0
                for i in 0..<n { let v = Double(ch[i]); sum += v * v }
                let rms = sqrt(sum / Double(n))
                DispatchQueue.main.async { self.level = min(1, rms * 12) }
            }
            engine.prepare()
            try engine.start()
            running = true
        } catch { running = false }
    }

    func stop() {
        guard running else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop(); running = false; level = 0
        try? AVAudioSession.sharedInstance().setActive(false)
    }
}

import SwiftUI

/// 调试定位入口：先确认协议 → 没配对就引导配对 → 配好了才进地图
struct LocationGateView: View {
    @EnvironmentObject private var session: SpoofSession
    @EnvironmentObject private var pairing: PairingStore
    @State private var agreed = false
    @State private var ready = false

    var body: some View {
        Group {
            if !agreed {
                NoticeView { agreed = true }
            } else if ready || pairing.hasPairingFile {
                RootView()
            } else {
                SetupFlowView(initialStep: SetupGate.initialStep(hasPairingFile: pairing.hasPairingFile)) {
                    ready = true
                }
            }
        }
        .onAppear { ready = pairing.hasPairingFile }
    }
}

import SwiftUI

/// 调试定位入口：每次进入先确认须知 → 未配对则引导配对 → 就绪后进地图
struct LocationGateView: View {
    @EnvironmentObject private var session: SpoofSession
    @EnvironmentObject private var pairing: PairingStore
    @Environment(\.dismiss) private var dismiss
    @State private var agreed = false
    @State private var ready = false

    var body: some View {
        Group {
            if !agreed {
                NoticeView(onAgree: { agreed = true }, onDecline: { dismiss() })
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

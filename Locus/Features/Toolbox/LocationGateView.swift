import SwiftUI

/// 调试定位入口：未配对先引导配对，就绪后进地图
struct LocationGateView: View {
    @EnvironmentObject private var session: SpoofSession
    @EnvironmentObject private var pairing: PairingStore
    @State private var ready = false

    var body: some View {
        Group {
            if ready || pairing.hasPairingFile {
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

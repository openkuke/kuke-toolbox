import SwiftUI

/// 虚拟定位入口：没配对就先引导配对，配好了才进地图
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

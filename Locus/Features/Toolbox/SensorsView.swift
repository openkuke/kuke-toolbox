import SwiftUI
import CoreMotion
import CoreLocation

/// 传感器：加速度 / 陀螺仪 / 磁力计 / 气压 / 指南针
struct SensorsView: View {
    @StateObject private var motion = MotionReader()
    @StateObject private var heading = HeadingReader()

    var body: some View {
        List {
            Section("方向") {
                row("指南针", heading.text.isEmpty ? "—" : heading.text)
                row("磁北偏差", heading.declination.map { String(format: "%.1f°", $0) } ?? "—")
            }
            Section("加速度 (g)") {
                row("X", fmt(motion.accel.x)); row("Y", fmt(motion.accel.y)); row("Z", fmt(motion.accel.z))
                bar(abs(motion.accel.z) / 2, .green)
            }
            Section("陀螺仪 (°/s)") {
                row("X", fmt(motion.gyro.x)); row("Y", fmt(motion.gyro.y)); row("Z", fmt(motion.gyro.z))
            }
            Section("磁力计 (μT)") {
                row("X", fmt(motion.magnet.x)); row("Y", fmt(motion.magnet.y)); row("Z", fmt(motion.magnet.z))
                row("总量", String(format: "%.1f", motion.magnetMagnitude))
            }
            Section("气压") {
                row("气压", motion.pressure > 0 ? String(format: "%.2f kPa", motion.pressure) : "不可用")
                row("相对高度", motion.pressure > 0 ? String(format: "%.1f m", motion.altitude) : "—")
            }
        }
        .navigationTitle("传感器")
        .onAppear { motion.start(); heading.start() }
        .onDisappear { motion.stop(); heading.stop() }
    }

    private func fmt(_ v: Double) -> String { String(format: "%+.3f", v) }
    private func row(_ k: String, _ v: String) -> some View {
        HStack { Text(k); Spacer(); Text(v).monospacedDigit().foregroundStyle(.secondary) }
    }
    private func bar(_ v: Double, _ c: Color) -> some View {
        ProgressView(value: min(1, max(0, v))).tint(c)
    }
}

final class MotionReader: ObservableObject {
    @Published var accel = (x: 0.0, y: 0.0, z: 0.0)
    @Published var gyro = (x: 0.0, y: 0.0, z: 0.0)
    @Published var magnet = (x: 0.0, y: 0.0, z: 0.0)
    @Published var magnetMagnitude = 0.0
    @Published var pressure = 0.0
    @Published var altitude = 0.0

    private let manager = CMMotionManager()
    private let altimeter = CMAltimeter()

    func start() {
        guard manager.isAccelerometerAvailable else { return }
        manager.accelerometerUpdateInterval = 0.2
        manager.gyroUpdateInterval = 0.2
        manager.magnetometerUpdateInterval = 0.2
        manager.startAccelerometerUpdates(to: .main) { [weak self] d, _ in
            guard let d, let self else { return }
            self.accel = (d.acceleration.x, d.acceleration.y, d.acceleration.z)
        }
        manager.startGyroUpdates(to: .main) { [weak self] d, _ in
            guard let d, let self else { return }
            self.gyro = (d.rotationRate.x, d.rotationRate.y, d.rotationRate.z)
        }
        manager.startMagnetometerUpdates(to: .main) { [weak self] d, _ in
            guard let d, let self else { return }
            self.magnet = (d.magneticField.x, d.magneticField.y, d.magneticField.z)
            self.magnetMagnitude = sqrt(d.magneticField.x*d.magneticField.x + d.magneticField.y*d.magneticField.y + d.magneticField.z*d.magneticField.z)
        }
        if CMAltimeter.isRelativeAltitudeAvailable() {
            altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] d, _ in
                guard let d, let self else { return }
                self.pressure = d.pressure.doubleValue
                self.altitude = d.relativeAltitude.doubleValue
            }
        }
    }

    func stop() {
        manager.stopAccelerometerUpdates(); manager.stopGyroUpdates(); manager.stopMagnetometerUpdates()
        altimeter.stopRelativeAltitudeUpdates()
    }
}

final class HeadingReader: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var text = ""
    @Published var declination: Double?
    private let manager = CLLocationManager()

    func start() {
        manager.delegate = self
        manager.headingFilter = 2
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
    }
    func stop() { manager.stopUpdatingHeading() }

    func locationManager(_ m: CLLocationManager, didUpdateHeading h: CLHeading) {
        text = String(format: "%.0f° %@", h.magneticHeading, Self.compassPoint(h.magneticHeading))
        declination = h.headingAccuracy >= 0 ? h.trueHeading - h.magneticHeading : nil
    }

    static func compassPoint(_ deg: Double) -> String {
        let points = ["北", "东北", "东", "东南", "南", "西南", "西", "西北"]
        let idx = Int((deg + 22.5) / 45) % 8
        return points[idx]
    }
}

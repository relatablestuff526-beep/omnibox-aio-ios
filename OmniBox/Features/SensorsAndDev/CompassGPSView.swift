import CoreLocation
import MapKit
import SwiftUI

final class LocationModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    @Published var location: CLLocation?
    @Published var heading: Double = 0
    @Published var authStatus: CLAuthorizationStatus = .notDetermined

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        authStatus = manager.authorizationStatus
    }

    func start() {
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    func stop() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authStatus = manager.authorizationStatus
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        location = locations.last
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
    }
}

struct CompassGPSView: View {
    @StateObject private var loc = LocationModel()
    @State private var metricSpeed = false

    private var cardinal: String {
        let dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let idx = Int(((loc.heading + 22.5) / 45.0).truncatingRemainder(dividingBy: 8))
        return dirs[max(0, min(7, idx))]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ZStack {
                    Circle().stroke(Color.secondary.opacity(0.25), lineWidth: 10)
                    Image(systemName: "location.north.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.red)
                        .rotationEffect(.degrees(-loc.heading))
                        .animation(.easeOut(duration: 0.2), value: loc.heading)
                    VStack {
                        Text("\(Int(loc.heading.rounded()))° \(cardinal)").font(.headline.monospacedDigit())
                    }
                    .offset(y: 78)
                }
                .frame(width: 210, height: 210)
                .padding(.vertical, 6)

                let coord = loc.location?.coordinate
                let speedMs = max(0, loc.location?.speed ?? 0)
                let speedVal = metricSpeed ? speedMs * 3.6 : speedMs * 2.23694
                HStack(spacing: 10) {
                    MetricTile(title: "Speed", value: String(format: "%.1f %@", speedVal, metricSpeed ? "km/h" : "mph"), color: .accentColor)
                    MetricTile(title: "Altitude", value: String(format: "%.0f m", loc.location?.altitude ?? 0), color: .green)
                }
                Toggle("Use Metric (km/h)", isOn: $metricSpeed).omniCard(padding: 12)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Coordinates").font(.headline)
                    if let c = coord {
                        let dec = String(format: "%.6f, %.6f", c.latitude, c.longitude)
                        Text("Decimal: \(dec)").font(.caption.monospaced())
                        Text("DMS: \(toDMS(c.latitude, isLat: true)), \(toDMS(c.longitude, isLat: false))").font(.caption.monospaced())
                        CopyButton(text: dec, label: "Copy Coordinates").buttonStyle(.bordered).controlSize(.small)
                    } else {
                        Text("Waiting for GPS fix (allow Location permission or test on real device).").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .omniCard()

                if let c = coord {
                    Map(initialPosition: .region(MKCoordinateRegion(center: c, span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)))) {
                        Marker("You", coordinate: c)
                    }
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
            .padding()
        }
        .omniBackground()
        .onAppear { loc.start() }
        .onDisappear { loc.stop() }
    }

    private func toDMS(_ deg: Double, isLat: Bool) -> String {
        let absD = abs(deg)
        let d = Int(absD)
        let m = Int((absD - Double(d)) * 60)
        let s = ((absD - Double(d)) * 60 - Double(m)) * 60
        let dir = isLat ? (deg >= 0 ? "N" : "S") : (deg >= 0 ? "E" : "W")
        return String(format: "%d°%02d'%04.1f\"%@", d, m, s, dir)
    }
}

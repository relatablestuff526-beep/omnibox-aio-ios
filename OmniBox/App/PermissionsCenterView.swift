import AVFoundation
import CoreLocation
import Photos
import Speech
import SwiftUI

struct PermissionsCenterView: View {
    @State private var cameraStatus = "Checking…"
    @State private var micStatus = "Checking…"
    @State private var photosStatus = "Checking…"
    @State private var speechStatus = "Checking…"
    @State private var notifStatus = "Checking…"
    @State private var locationStatus = "Checking…"

    var body: some View {
        List {
            Section("On-Demand Permissions") {
                permissionRow("Camera", subtitle: "QR scanner, OCR, flashlight", status: cameraStatus, icon: "camera.fill") {
                    AVCaptureDevice.requestAccess(for: .video) { _ in refresh() }
                }
                permissionRow("Microphone", subtitle: "Voice memos, dB meter, tuner", status: micStatus, icon: "mic.fill") {
                    AVAudioApplication.requestRecordPermission { _ in refresh() }
                }
                permissionRow("Photos", subtitle: "OCR, image tools, PDF builder", status: photosStatus, icon: "photo.fill") {
                    PHPhotoLibrary.requestAuthorization(for: .readWrite) { _ in refresh() }
                }
                permissionRow("Speech Recognition", subtitle: "Voice memo transcripts", status: speechStatus, icon: "waveform") {
                    SFSpeechRecognizer.requestAuthorization { _ in refresh() }
                }
                permissionRow("Notifications", subtitle: "Tasks, habits, alarms & timers", status: notifStatus, icon: "bell.fill") {
                    NotificationManager.requestAuthorization { _ in refresh() }
                }
                HStack {
                    Label("Location", systemImage: "location.fill")
                    Spacer()
                    Text(locationStatus).font(.caption).foregroundStyle(.secondary)
                }
            }
            Section {
                Button("Open iOS Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
        }
        .navigationTitle("Permissions")
        .onAppear(perform: refresh)
    }

    private func permissionRow(_ title: String, subtitle: String, status: String, icon: String, action: @escaping () -> Void) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(Color.accentColor).frame(width: 24)
            VStack(alignment: .leading) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if status == "Not Requested" {
                Button("Request", action: action).buttonStyle(.bordered).controlSize(.small)
            } else {
                Text(status).font(.caption.weight(.medium)).foregroundStyle(status == "Allowed" ? Color.green : Color.secondary)
            }
        }
    }

    private func refresh() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: cameraStatus = "Allowed"
        case .notDetermined: cameraStatus = "Not Requested"
        default: cameraStatus = "Denied"
        }
        switch AVAudioApplication.shared.recordPermission {
        case .granted: micStatus = "Allowed"
        case .undetermined: micStatus = "Not Requested"
        default: micStatus = "Denied"
        }
        switch PHPhotoLibrary.authorizationStatus(for: .readWrite) {
        case .authorized, .limited: photosStatus = "Allowed"
        case .notDetermined: photosStatus = "Not Requested"
        default: photosStatus = "Denied"
        }
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: speechStatus = "Allowed"
        case .notDetermined: speechStatus = "Not Requested"
        default: speechStatus = "Denied"
        }
        let loc = CLLocationManager().authorizationStatus
        switch loc {
        case .authorizedAlways, .authorizedWhenInUse: locationStatus = "Allowed"
        case .notDetermined: locationStatus = "Ask in Compass/Weather"
        default: locationStatus = "Denied"
        }
        NotificationManager.statusDescription { notifStatus = $0 }
    }
}

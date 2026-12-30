import AVFoundation
import CoreImage.CIFilterBuiltins
import SwiftUI

struct QRBarcodeStudioView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case generate = "Generate", scan = "Scan"
        var id: String { rawValue }
    }
    enum PayloadKind: String, CaseIterable, Identifiable {
        case text = "Text / URL", wifi = "Wi-Fi", email = "Email", sms = "SMS", vcard = "Contact"
        var id: String { rawValue }
    }

    @State private var mode: Mode = .generate
    @State private var kind: PayloadKind = .text
    @State private var textInput = "https://github.com/relatablestuff526-beep/omnibox-aio-ios"
    @State private var wifiSSID = ""
    @State private var wifiPass = ""
    @State private var wifiEnc = "WPA"
    @State private var contactName = ""
    @State private var contactPhone = ""
    @State private var qrColor: Color = .black
    @State private var bgColor: Color = .white
    @State private var scannedCode = ""

    private var payloadString: String {
        switch kind {
        case .text: return textInput
        case .wifi: return "WIFI:T:\(wifiEnc);S:\(wifiSSID);P:\(wifiPass);;"
        case .email: return "mailto:\(textInput)"
        case .sms: return "SMSTO:\(textInput)"
        case .vcard: return "BEGIN:VCARD\nVERSION:3.0\nFN:\(contactName)\nTEL:\(contactPhone)\nEND:VCARD"
        }
    }

    private var qrImage: UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(payloadString.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let colorFilter = CIFilter.falseColor()
        colorFilter.inputImage = output
        colorFilter.color0 = CIColor(color: UIColor(qrColor))
        colorFilter.color1 = CIColor(color: UIColor(bgColor))
        guard let colored = colorFilter.outputImage else { return nil }
        let scaled = colored.transformed(by: CGAffineTransform(scaleX: 12, y: 12))
        guard let cg = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cg)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("Mode", selection: $mode) {
                    ForEach(Mode.allCases) { m in Text(m.rawValue).tag(m) }
                }
                .pickerStyle(.segmented)

                if mode == .generate {
                    VStack(spacing: 12) {
                        Picker("Type", selection: $kind) {
                            ForEach(PayloadKind.allCases) { k in Text(k.rawValue).tag(k) }
                        }
                        if kind == .wifi {
                            TextField("Network SSID", text: $wifiSSID).textFieldStyle(.roundedBorder)
                            TextField("Password", text: $wifiPass).textFieldStyle(.roundedBorder)
                            Picker("Security", selection: $wifiEnc) {
                                Text("WPA/WPA2").tag("WPA"); Text("WEP").tag("WEP"); Text("None").tag("nopass")
                            }.pickerStyle(.segmented)
                        } else if kind == .vcard {
                            TextField("Full Name", text: $contactName).textFieldStyle(.roundedBorder)
                            TextField("Phone Number", text: $contactPhone).textFieldStyle(.roundedBorder)
                        } else {
                            TextField(kind == .email ? "address@example.com" : "Content / URL / Phone", text: $textInput, axis: .vertical)
                                .textFieldStyle(.roundedBorder)
                        }
                        HStack {
                            ColorPicker("QR Color", selection: $qrColor)
                            ColorPicker("Background", selection: $bgColor)
                        }
                    }
                    .omniCard()

                    if let img = qrImage {
                        VStack(spacing: 12) {
                            Image(uiImage: img)
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 240, height: 240)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            ShareLink(item: Image(uiImage: img), preview: SharePreview("QR Code", image: Image(uiImage: img))) {
                                Label("Share / Save QR Code", systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .omniCard()
                    }
                } else {
                    VStack(spacing: 12) {
                        #if targetEnvironment(simulator)
                        EmptyStateCard(systemName: "qrcode.viewfinder", title: "Camera Unavailable on Simulator", message: "Test QR scanning on a real iPhone via Sideloadly/AltStore/TrollStore.")
                        #else
                        QRScannerRepresentable { code in
                            scannedCode = code
                            Haptics.success()
                        }
                        .frame(height: 300)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        #endif

                        if !scannedCode.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Scanned Result").font(.caption.bold()).foregroundStyle(.secondary)
                                Text(scannedCode).font(.body.monospaced()).textSelection(.enabled)
                                CopyButton(text: scannedCode, label: "Copy").buttonStyle(.borderedProminent)
                            }
                            .omniCard()
                        }
                    }
                }
            }
            .padding()
        }
        .omniBackground()
    }
}

struct QRScannerRepresentable: UIViewControllerRepresentable {
    let onDetect: (String) -> Void

    func makeUIViewController(context: Context) -> ScannerVC {
        let vc = ScannerVC()
        vc.onDetect = onDetect
        return vc
    }

    func updateUIViewController(_ uiViewController: ScannerVC, context: Context) {}

    final class ScannerVC: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
        var onDetect: ((String) -> Void)?
        private let session = AVCaptureSession()

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .black
            guard let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) else { return }
            session.addInput(input)
            let output = AVCaptureMetadataOutput()
            if session.canAddOutput(output) {
                session.addOutput(output)
                output.setMetadataObjectsDelegate(self, queue: .main)
                output.metadataObjectTypes = [.qr, .ean13, .ean8, .code128, .upce]
            }
            let preview = AVCaptureVideoPreviewLayer(session: session)
            preview.videoGravity = .resizeAspectFill
            preview.frame = view.layer.bounds
            view.layer.addSublayer(preview)
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.session.startRunning()
            }
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            session.stopRunning()
        }

        func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
            if let obj = metadataObjects.first as? AVMetadataMachineReadableCodeObject, let val = obj.stringValue {
                onDetect?(val)
            }
        }
    }
}

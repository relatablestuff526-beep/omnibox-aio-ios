import AVFoundation
import SwiftUI

struct FlashlightView: View {
    @State private var torchOn = false
    @State private var brightness: Double = 1.0
    @State private var strobeMode = false
    @State private var sosMode = false
    @State private var screenLightOn = false
    @State private var screenColor: Color = .white
    @State private var blinkTimer: Timer?
    @State private var blinkStep = 0

    var body: some View {
        ZStack {
            if screenLightOn {
                screenColor.ignoresSafeArea()
                    .onTapGesture { screenLightOn = false }
                    .overlay(alignment: .bottom) {
                        Text("Tap anywhere to exit screen light")
                            .font(.caption.bold()).padding(10)
                            .background(.ultraThinMaterial, in: Capsule())
                            .padding(.bottom, 30)
                    }
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        Button {
                            stopModes()
                            torchOn.toggle()
                            setTorch(on: torchOn, level: Float(brightness))
                            Haptics.tap(.heavy)
                        } label: {
                            VStack(spacing: 10) {
                                Image(systemName: torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                                    .font(.system(size: 56))
                                Text(torchOn ? "Torch ON" : "Torch OFF").font(.headline)
                            }
                            .frame(width: 190, height: 190)
                            .background((torchOn ? Color.yellow : Color(uiColor: .secondarySystemFill)), in: Circle())
                            .foregroundStyle(torchOn ? Color.black : Color.primary)
                        }
                        .buttonStyle(.plain)
                        .padding(.vertical, 12)

                        VStack(alignment: .leading, spacing: 10) {
                            HStack { Text("Brightness"); Spacer(); Text("\(Int(brightness * 100))%").bold() }
                            Slider(value: $brightness, in: 0.1...1.0)
                                .onChange(of: brightness) { _, v in
                                    if torchOn { setTorch(on: true, level: Float(v)) }
                                }
                            HStack(spacing: 10) {
                                Button(strobeMode ? "Stop Strobe" : "Strobe") {
                                    let next = !strobeMode; stopModes(); strobeMode = next
                                    if strobeMode { startStrobe() }
                                }.buttonStyle(.borderedProminent).tint(strobeMode ? .red : .orange).frame(maxWidth: .infinity)
                                Button(sosMode ? "Stop SOS" : "SOS Signal") {
                                    let next = !sosMode; stopModes(); sosMode = next
                                    if sosMode { startSOS() }
                                }.buttonStyle(.borderedProminent).tint(sosMode ? .red : .indigo).frame(maxWidth: .infinity)
                            }
                        }
                        .omniCard()

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Full-Screen Softbox / Reading Light").font(.headline)
                            ColorPicker("Screen Light Color", selection: $screenColor)
                            Button("Turn On Full-Screen Light") {
                                screenLightOn = true
                            }
                            .buttonStyle(.borderedProminent).frame(maxWidth: .infinity)
                        }
                        .omniCard()
                    }
                    .padding()
                }
                .omniBackground()
            }
        }
        .onDisappear {
            stopModes()
            setTorch(on: false, level: 0)
        }
    }

    private func setTorch(on: Bool, level: Float) {
        #if !targetEnvironment(simulator)
        guard let dev = AVCaptureDevice.default(for: .video), dev.hasTorch else { return }
        do {
            try dev.lockForConfiguration()
            if on { try dev.setTorchModeOn(level: max(0.05, min(1.0, level))) } else { dev.torchMode = .off }
            dev.unlockForConfiguration()
        } catch {}
        #endif
    }

    private func startStrobe() {
        var on = false
        blinkTimer = Timer.scheduledTimer(withTimeInterval: 0.14, repeats: true) { _ in
            on.toggle()
            torchOn = on
            setTorch(on: on, level: Float(brightness))
        }
    }

    private func startSOS() {
        let pattern = [true, false, true, false, true, false, true, true, false, true, true, false, true, true, false, true, false, true, false, true, false, false, false]
        blinkStep = 0
        blinkTimer = Timer.scheduledTimer(withTimeInterval: 0.22, repeats: true) { _ in
            let on = pattern[blinkStep % pattern.count]
            torchOn = on
            setTorch(on: on, level: 1.0)
            blinkStep += 1
        }
    }

    private func stopModes() {
        blinkTimer?.invalidate(); blinkTimer = nil
        strobeMode = false; sosMode = false
        torchOn = false
        setTorch(on: false, level: 0)
    }
}

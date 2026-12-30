import CoreImage
import CoreImage.CIFilterBuiltins
import ImageIO
import PhotosUI
import SwiftUI

struct ImageUtilitiesView: View {
    enum FilterPreset: String, CaseIterable, Identifiable {
        case original = "Original", noir = "Noir", sepia = "Sepia", mono = "Mono", chrome = "Vivid"
        var id: String { rawValue }
    }

    @State private var pickerItem: PhotosPickerItem?
    @State private var originalImage: UIImage?
    @State private var originalData: Data?
    @State private var quality: Double = 0.75
    @State private var scalePercent: Double = 100
    @State private var filterPreset: FilterPreset = .original
    @State private var exifSummary: [String] = []
    @State private var rotationDegrees: Double = 0

    private var processedImage: UIImage? {
        guard let base = originalImage else { return nil }
        let resized = resize(base, percent: scalePercent)
        let rotated = rotate(resized, degrees: rotationDegrees)
        return applyFilter(rotated, preset: filterPreset)
    }

    private var compressedBytes: Int {
        processedImage?.jpegData(compressionQuality: quality)?.count ?? 0
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Label("Select Photo", systemImage: "photo")
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .onChange(of: pickerItem) { _, item in
                    guard let item else { return }
                    Task { await loadPhoto(item) }
                }

                if let img = processedImage {
                    Image(uiImage: img)
                        .resizable().scaledToFit()
                        .frame(maxHeight: 240)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 10) {
                        HStack { Text("JPEG Quality"); Spacer(); Text("\(Int(quality * 100))%").bold() }
                        Slider(value: $quality, in: 0.1...1.0)
                        HStack { Text("Resize Scale"); Spacer(); Text("\(Int(scalePercent))%").bold() }
                        Slider(value: $scalePercent, in: 20...100, step: 5)
                        Picker("Filter", selection: $filterPreset) {
                            ForEach(FilterPreset.allCases) { f in Text(f.rawValue).tag(f) }
                        }.pickerStyle(.segmented)
                        HStack {
                            Button { rotationDegrees += 90 } label: { Label("Rotate 90°", systemImage: "rotate.right") }.buttonStyle(.bordered)
                            Spacer()
                            Text("Est. \(compressedBytes / 1024) KB (EXIF stripped)")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        if let jpeg = img.jpegData(compressionQuality: quality), let clean = UIImage(data: jpeg) {
                            ShareLink(item: Image(uiImage: clean), preview: SharePreview("Edited Image", image: Image(uiImage: clean))) {
                                Label("Share / Save Clean Image", systemImage: "square.and.arrow.up")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .omniCard()

                    if !exifSummary.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Detected Metadata (EXIF / ImageIO)").font(.headline)
                            ForEach(exifSummary, id: \.self) { line in
                                Text(line).font(.caption.monospaced())
                            }
                        }
                        .omniCard()
                    }
                } else {
                    EmptyStateCard(systemName: "photo.stack", title: "Image Utilities", message: "Compress, resize, rotate, apply Core Image filters, inspect and strip EXIF metadata.")
                }
            }
            .padding()
        }
        .omniBackground()
    }

    private func loadPhoto(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let img = UIImage(data: data) else { return }
        originalData = data
        originalImage = img
        rotationDegrees = 0
        filterPreset = .original
        var lines = ["Original size: \(data.count / 1024) KB", "Dimensions: \(Int(img.size.width)) × \(Int(img.size.height)) px"]
        if let src = CGImageSourceCreateWithData(data as CFData, nil),
           let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] {
            if let dpi = props[kCGImagePropertyDPIWidth] { lines.append("DPI: \(dpi)") }
            if let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any], let model = tiff[kCGImagePropertyTIFFModel] {
                lines.append("Camera: \(model)")
            }
            if props[kCGImagePropertyGPSDictionary] != nil {
                lines.append("GPS location tag present (stripped on export!)")
            }
        }
        exifSummary = lines
    }

    private func resize(_ img: UIImage, percent: Double) -> UIImage {
        let factor = max(0.2, min(1.0, percent / 100.0))
        if factor >= 0.99 { return img }
        let newSize = CGSize(width: img.size.width * factor, height: img.size.height * factor)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in img.draw(in: CGRect(origin: .zero, size: newSize)) }
    }

    private func rotate(_ img: UIImage, degrees: Double) -> UIImage {
        let norm = degrees.truncatingRemainder(dividingBy: 360)
        if abs(norm) < 1 { return img }
        let rad = norm * .pi / 180
        let swap = Int(abs(norm / 90).rounded()) % 2 == 1
        let size = swap ? CGSize(width: img.size.height, height: img.size.width) : img.size
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            ctx.cgContext.translateBy(x: size.width / 2, y: size.height / 2)
            ctx.cgContext.rotate(by: rad)
            img.draw(in: CGRect(x: -img.size.width / 2, y: -img.size.height / 2, width: img.size.width, height: img.size.height))
        }
    }

    private func applyFilter(_ img: UIImage, preset: FilterPreset) -> UIImage {
        guard preset != .original, let ci = CIImage(image: img) else { return img }
        let filter: CIFilter?
        switch preset {
        case .original: filter = nil
        case .noir: filter = CIFilter.photoEffectNoir()
        case .sepia: filter = CIFilter.sepiaTone()
        case .mono: filter = CIFilter.photoEffectMono()
        case .chrome: filter = CIFilter.photoEffectChrome()
        }
        guard let f = filter else { return img }
        f.setValue(ci, forKey: kCIInputImageKey)
        let ctx = CIContext()
        guard let out = f.outputImage, let cg = ctx.createCGImage(out, from: out.extent) else { return img }
        return UIImage(cgImage: cg)
    }
}

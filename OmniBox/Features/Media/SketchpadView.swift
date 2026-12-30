import PencilKit
import SwiftUI

struct SketchpadView: View {
    @State private var canvas = PKCanvasView()
    @State private var exportedImage: UIImage?
    @State private var showShare = false

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button { canvas.undoManager?.undo() } label: { Label("Undo", systemImage: "arrow.uturn.backward") }
                Button { canvas.undoManager?.redo() } label: { Label("Redo", systemImage: "arrow.uturn.forward") }
                Spacer()
                Button(role: .destructive) {
                    canvas.drawing = PKDrawing()
                } label: { Label("Clear", systemImage: "trash") }
                Button {
                    let bounds = canvas.bounds.isEmpty ? CGRect(x: 0, y: 0, width: 600, height: 600) : canvas.bounds
                    exportedImage = canvas.drawing.image(from: bounds, scale: 2.0)
                    showShare = true
                } label: { Label("Export PNG", systemImage: "square.and.arrow.up") }
                .buttonStyle(.borderedProminent)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .padding(.horizontal)

            PencilCanvasRepresentable(canvasView: $canvas)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.secondary.opacity(0.25)))
                .padding(.horizontal)
                .padding(.bottom)
        }
        .sheet(isPresented: $showShare) {
            if let img = exportedImage {
                ShareSheet(items: [img])
            }
        }
    }
}

private struct PencilCanvasRepresentable: UIViewRepresentable {
    @Binding var canvasView: PKCanvasView

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.drawingPolicy = .anyInput
        canvasView.tool = PKInkingTool(.pen, color: .label, width: 4)
        canvasView.backgroundColor = .secondarySystemBackground
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {}
}

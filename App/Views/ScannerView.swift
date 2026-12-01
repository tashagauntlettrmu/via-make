import SwiftUI
import AVFoundation
import UIKit

struct ScannerView: View {
    let onResult: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var model = ScannerModel()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            CameraPreview(session: model.session)
                .ignoresSafeArea()

            GeometryReader { geo in
                let side = min(geo.size.width, geo.size.height) * 0.66
                let hole = CGRect(
                    x: (geo.size.width - side) / 2,
                    y: (geo.size.height - side) / 2,
                    width: side,
                    height: side
                )

                Path { path in
                    path.addRect(CGRect(origin: .zero, size: geo.size))
                    path.addRoundedRect(in: hole, cornerSize: CGSize(width: 22, height: 22))
                }
                .fill(Color.black.opacity(0.55), style: FillStyle(eoFill: true))

                CornerFrame(rect: hole)
                    .stroke(Color.white.opacity(0.92), style: StrokeStyle(lineWidth: 3, lineCap: .round))

                VStack {
                    topBar
                    Spacer()
                    hint
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }

            if case .denied = model.status {
                permissionCard(
                    title: "没有相机权限",
                    message: "到「设置 → ViaMake → 相机」打开权限后再试。"
                )
            }
            if case .failed(let message) = model.status {
                permissionCard(title: "无法启动相机", message: message)
            }
        }
        .onAppear {
            model.onCode = { code in
                dismiss()
                onResult(code)
            }
            model.start()
        }
        .onDisappear { model.stop() }
    }

    private var topBar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.16), in: Circle())
            }
            Spacer()
            Text("扫一扫")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
            Spacer()
            Button { model.toggleTorch() } label: {
                Image(systemName: model.torchOn ? "bolt.fill" : "bolt.slash")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(model.torchOn ? Color.yellow : .white)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.16), in: Circle())
            }
        }
    }

    private var hint: some View {
        VStack(spacing: 8) {
            Text("将二维码放入框内，自动识别")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.85))
            Text("支持网址、文本与商品条码")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.55))
        }
    }

    private func permissionCard(title: String, message: String) -> some View {
        VStack(spacing: 10) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
            Text(message)
                .font(.system(size: 12))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("打开设置") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .font(.system(size: 13, weight: .medium))
        }
        .padding(18)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 40)
    }
}

/// Four L-shaped corner marks around the viewfinder.
private struct CornerFrame: Shape {
    let rect: CGRect
    var length: CGFloat = 26

    func path(in _: CGRect) -> Path {
        var path = Path()
        let r = rect
        // top-left
        path.move(to: CGPoint(x: r.minX, y: r.minY + length))
        path.addLine(to: CGPoint(x: r.minX, y: r.minY + 10))
        path.addQuadCurve(to: CGPoint(x: r.minX + 10, y: r.minY),
                          control: CGPoint(x: r.minX, y: r.minY))
        path.addLine(to: CGPoint(x: r.minX + length, y: r.minY))
        // top-right
        path.move(to: CGPoint(x: r.maxX - length, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX - 10, y: r.minY))
        path.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + 10),
                          control: CGPoint(x: r.maxX, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.minY + length))
        // bottom-right
        path.move(to: CGPoint(x: r.maxX, y: r.maxY - length))
        path.addLine(to: CGPoint(x: r.maxX, y: r.maxY - 10))
        path.addQuadCurve(to: CGPoint(x: r.maxX - 10, y: r.maxY),
                          control: CGPoint(x: r.maxX, y: r.maxY))
        path.addLine(to: CGPoint(x: r.maxX - length, y: r.maxY))
        // bottom-left
        path.move(to: CGPoint(x: r.minX + length, y: r.maxY))
        path.addLine(to: CGPoint(x: r.minX + 10, y: r.maxY))
        path.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - 10),
                          control: CGPoint(x: r.minX, y: r.maxY))
        path.addLine(to: CGPoint(x: r.minX, y: r.maxY - length))
        return path
    }
}

private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}
}

final class PreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
}

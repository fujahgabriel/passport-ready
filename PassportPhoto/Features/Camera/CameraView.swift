import PhotosUI
import SwiftUI

struct CameraView: View {
    let onCapture: (UIImage) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(PhotoSession.self) private var session
    @Environment(TipStore.self) private var tips
    @StateObject private var camera = CameraController()
    @AppStorage("camera.checklistSeen") private var checklistSeen = false

    @State private var timer: CaptureTimer = .off
    @State private var countdown: Int?
    @State private var showGuide = false
    @State private var showChecklist = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var shutterTrigger = 0
    @State private var tipIndex = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch camera.state {
            case .idle, .running:
                CameraViewport(camera: camera, spec: session.spec)
                    .ignoresSafeArea()
            case .unauthorized:
                unavailable(
                    symbol: "camera.fill",
                    title: "Camera access needed",
                    message: "Allow camera access in Settings to take your photo, or choose one from your library.",
                    showSettings: true
                )
            case .unavailable:
                unavailable(
                    symbol: "camera.metering.unknown",
                    title: "Camera unavailable",
                    message: "This device has no available camera. Choose a photo from your library instead.",
                    showSettings: false
                )
            }

            controls

            if let countdown {
                Text("\(countdown)")
                    .font(.system(size: 120, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(radius: 12)
                    .contentTransition(.numericText(countsDown: true))
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityLabel("Taking photo in \(countdown)")
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .sensoryFeedback(.impact(weight: .medium), trigger: shutterTrigger)
        .onAppear {
            camera.start()
            if !checklistSeen && tips.tipsEnabled { showChecklist = true }
        }
        .onDisappear { camera.stop() }
        .task {
            // Rotate one short tip at a time.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(6))
                withAnimation(DS.Motion.standard) { tipIndex = (tipIndex + 1) % max(Tips.camera.count, 1) }
            }
        }
        .sheet(isPresented: $showGuide) {
            NavigationStack { PhotoGuideView(spec: session.spec) }
                .preferredColorScheme(nil)
        }
        .sheet(isPresented: $showChecklist, onDismiss: { checklistSeen = true }) {
            PreShootChecklist { showChecklist = false }
                .presentationDetents([.medium, .large])
                .preferredColorScheme(nil)
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    onCapture(image)
                }
                pickerItem = nil
            }
        }
    }

    // MARK: Controls

    private var controls: some View {
        VStack {
            HStack {
                CircleButton(systemName: "xmark", label: "Close") { dismiss() }
                Spacer()
                HStack(spacing: 6) {
                    Text(session.spec.flag)
                    Text(session.spec.sizeLabel)
                        .font(DS.Typography.caption.monospacedDigit())
                }
                .foregroundStyle(.white)
                .padding(.horizontal, DS.Spacing.sm)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())
                Spacer()
                CircleButton(systemName: "questionmark", label: "Photo guide") { showGuide = true }
            }
            .padding(.horizontal, DS.Spacing.md)
            .padding(.top, DS.Spacing.xs)

            Spacer()

            if tips.tipsEnabled, !Tips.camera.isEmpty, camera.state == .running {
                Label(Tips.camera[tipIndex % Tips.camera.count], systemImage: "lightbulb.fill")
                    .font(DS.Typography.caption)
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DS.Spacing.sm)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: Capsule())
                    .id(tipIndex)
                    .transition(.opacity)
                    .padding(.horizontal, DS.Spacing.lg)
                    .padding(.bottom, DS.Spacing.sm)
                    .accessibilityLabel("Tip: \(Tips.camera[tipIndex % Tips.camera.count])")
            }

            HStack {
                PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .accessibilityLabel("Choose from library")

                Spacer()

                ShutterButton(isBusy: camera.isCapturing || countdown != nil) { shoot() }
                    .disabled(camera.state != .running)

                Spacer()

                VStack(spacing: DS.Spacing.sm) {
                    Button {
                        timer = timer.next
                    } label: {
                        Text(timer.label)
                            .font(DS.Typography.caption.weight(.bold))
                            .foregroundStyle(timer == .off ? .white : DS.Palette.warning)
                            .frame(width: 52, height: 36)
                            .background(.ultraThinMaterial, in: Capsule())
                    }
                    .accessibilityLabel("Self-timer: \(timer.accessibilityLabel)")

                    CircleButton(systemName: "arrow.triangle.2.circlepath", label: "Switch camera") { camera.flip() }
                        .disabled(camera.state != .running)
                }
            }
            .padding(.horizontal, DS.Spacing.lg)
            .padding(.bottom, DS.Spacing.md)
        }
    }

    private func shoot() {
        guard countdown == nil else { return }
        let seconds = timer.seconds
        guard seconds > 0 else { fire(); return }
        Task {
            for remaining in stride(from: seconds, through: 1, by: -1) {
                withAnimation(DS.Motion.spring) { countdown = remaining }
                try? await Task.sleep(for: .seconds(1))
            }
            withAnimation(DS.Motion.quick) { countdown = nil }
            fire()
        }
    }

    private func fire() {
        shutterTrigger += 1
        camera.capture { image in
            if let image { onCapture(image) }
        }
    }

    private func unavailable(symbol: String, title: String, message: String, showSettings: Bool) -> some View {
        VStack(spacing: DS.Spacing.md) {
            Image(systemName: symbol)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
            Text(title)
                .font(DS.Typography.title)
                .foregroundStyle(.white)
            Text(message)
                .font(DS.Typography.callout)
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
            if showSettings, let url = URL(string: UIApplication.openSettingsURLString) {
                Link("Open Settings", destination: url)
                    .buttonStyle(DSButtonStyle(kind: .primary, fullWidth: false))
                    .padding(.top, DS.Spacing.xs)
            }
        }
        .padding(DS.Spacing.xl)
    }
}

// MARK: - Viewport (preview + overlay + hint)

private struct CameraViewport: View {
    @ObservedObject var camera: CameraController
    let spec: PhotoSpec

    var body: some View {
        GeometryReader { geo in
            let frame = Self.frameRect(in: geo.size, spec: spec)
            let oval = Self.ovalRect(in: frame, spec: spec)
            let hint = CameraHint.evaluate(face: camera.faceRect, roll: camera.faceRoll, yaw: camera.faceYaw, oval: oval)

            ZStack {
                CameraPreview(controller: camera)

                // Scrim with a cut-out at the photo's aspect ratio.
                Path { p in
                    p.addRect(CGRect(origin: .zero, size: geo.size))
                    p.addRoundedRect(in: frame, cornerSize: CGSize(width: 18, height: 18), style: .continuous)
                }
                .fill(DS.Palette.cameraScrim, style: FillStyle(eoFill: true))

                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(DS.Palette.cameraGuide, lineWidth: 1.5)
                    .frame(width: frame.width, height: frame.height)
                    .position(x: frame.midX, y: frame.midY)

                Ellipse()
                    .stroke(hint.isReady ? DS.Palette.success : Color.white.opacity(0.85),
                            style: StrokeStyle(lineWidth: hint.isReady ? 3 : 2, dash: hint.isReady ? [] : [8, 6]))
                    .frame(width: oval.width, height: oval.height)
                    .position(x: oval.midX, y: oval.midY)
                    .animation(DS.Motion.standard, value: hint.isReady)

                Label(hint.text, systemImage: hint.symbol)
                    .font(DS.Typography.subheadline.weight(.semibold))
                    .foregroundStyle(hint.isReady ? DS.Palette.success : .white)
                    .padding(.horizontal, DS.Spacing.md)
                    .padding(.vertical, DS.Spacing.xs)
                    .background(.ultraThinMaterial, in: Capsule())
                    .position(x: geo.size.width / 2, y: frame.maxY + 34)
                    .contentTransition(.opacity)
                    .animation(DS.Motion.standard, value: hint)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            .sensoryFeedback(.success, trigger: hint.isReady) { _, ready in ready }
        }
    }

    static func frameRect(in size: CGSize, spec: PhotoSpec) -> CGRect {
        let aspect = spec.aspectRatio
        let width = min(size.width * 0.78, size.height * 0.5 * aspect)
        let height = width / aspect
        return CGRect(x: (size.width - width) / 2, y: size.height * 0.42 - height / 2, width: width, height: height)
    }

    static func ovalRect(in frame: CGRect, spec: PhotoSpec) -> CGRect {
        let k = frame.width / spec.widthMM
        let target = spec.headTarget
        let height = target.height * k
        let width = height * 0.74
        return CGRect(x: frame.minX + target.centerX * k - width / 2, y: frame.minY + target.crownY * k,
                      width: width, height: height)
    }
}

enum CameraHint: Equatable {
    case noFace, closer, back, center, straighten, faceCamera, ready

    var isReady: Bool { self == .ready }

    var text: String {
        switch self {
        case .noFace: "Fit your face in the oval"
        case .closer: "Move a little closer"
        case .back: "Move back a little"
        case .center: "Centre your face"
        case .straighten: "Keep your head level"
        case .faceCamera: "Look straight at the camera"
        case .ready: "Looks good. Hold still"
        }
    }

    var symbol: String {
        switch self {
        case .noFace: "face.dashed"
        case .closer: "arrow.down.right.and.arrow.up.left"
        case .back: "arrow.up.left.and.arrow.down.right"
        case .center: "scope"
        case .straighten: "level"
        case .faceCamera: "eye"
        case .ready: "checkmark.circle.fill"
        }
    }

    /// `face` is the detected face (roughly brows → chin), `oval` the head guide (crown → chin).
    static func evaluate(face: CGRect?, roll: Double, yaw: Double, oval: CGRect) -> CameraHint {
        guard let face else { return .noFace }
        let ratio = face.height / oval.height
        if ratio < 0.45 { return .closer }
        if ratio > 0.95 { return .back }
        let dx = abs(face.midX - oval.midX) / oval.width
        let dy = abs(face.midY - (oval.midY + oval.height * 0.08)) / oval.height
        if dx > 0.18 || dy > 0.18 { return .center }
        if abs(roll) > 8 { return .straighten }
        if abs(yaw) >= 30 { return .faceCamera }
        return .ready
    }
}

enum CaptureTimer: CaseIterable {
    case off, three, ten

    var seconds: Int {
        switch self {
        case .off: 0
        case .three: 3
        case .ten: 10
        }
    }

    var label: String { self == .off ? "Timer" : "\(seconds)s" }
    var accessibilityLabel: String { self == .off ? "off" : "\(seconds) seconds" }

    var next: CaptureTimer {
        let all = Self.allCases
        return all[(all.firstIndex(of: self)! + 1) % all.count]
    }
}

// MARK: - Before you shoot

/// Shown the first time the camera opens.
private struct PreShootChecklist: View {
    let onReady: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.md) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Before you start")
                    .font(DS.Typography.title)
                    .foregroundStyle(DS.Palette.textPrimary)
                Text("A quick check now saves a retake later.")
                    .font(DS.Typography.subheadline)
                    .foregroundStyle(DS.Palette.textSecondary)
            }
            VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                ForEach(Tips.preShootChecklist) { item in
                    HStack(spacing: DS.Spacing.sm) {
                        IconTile(systemName: item.symbol, size: 36)
                        Text(item.text)
                            .font(DS.Typography.subheadline)
                            .foregroundStyle(DS.Palette.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            Spacer(minLength: 0)
            Button("I'm ready", systemImage: "checkmark", action: onReady)
                .buttonStyle(.dsPrimary)
        }
        .padding(DS.Spacing.lg)
        .background(DS.Palette.background.ignoresSafeArea())
    }
}

// MARK: - Buttons

private struct CircleButton: View {
    let systemName: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: DS.Size.minTapTarget, height: DS.Size.minTapTarget)
                .background(.ultraThinMaterial, in: Circle())
        }
        .accessibilityLabel(label)
    }
}

private struct ShutterButton: View {
    let isBusy: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().stroke(.white, lineWidth: 4)
                Circle()
                    .fill(.white)
                    .padding(isBusy ? 18 : 7)
                    .animation(DS.Motion.quick, value: isBusy)
            }
            .frame(width: DS.Size.shutter, height: DS.Size.shutter)
        }
        .buttonStyle(PressableStyle())
        .disabled(isBusy)
        .accessibilityLabel("Take photo")
    }
}

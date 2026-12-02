import SwiftUI

@main
struct PassportPhotoApp: App {
    @State private var session = PhotoSession()
    @State private var router = Router()
    @State private var tips = TipStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session)
                .environment(router)
                .environment(tips)
                .tint(DS.Palette.accent)
        }
    }
}

enum Route: Hashable {
    case editor
    case export
}

@MainActor
@Observable
final class Router {
    var path: [Route] = []
    /// The camera is presented app-wide so any screen can offer "Retake".
    var isCameraPresented = false

    func push(_ route: Route) { path.append(route) }
    func popToRoot() { path.removeAll() }
    func openCamera() { isCameraPresented = true }
}

struct RootView: View {
    @Environment(Router.self) private var router
    @Environment(PhotoSession.self) private var session
    @AppStorage(OnboardingState.key) private var onboardingDone = false

    var body: some View {
        @Bindable var nav = router
        // Each full-screen cover sits on its own view; stacking them on one view is unreliable.
        ZStack {
            NavigationStack(path: $nav.path) {
                HomeView()
                    .navigationDestination(for: Route.self) { route in
                        switch route {
                        case .editor: EditorView()
                        case .export: ExportView()
                        }
                    }
            }
            .fullScreenCover(isPresented: $nav.isCameraPresented) {
                CameraView { image in
                    router.isCameraPresented = false
                    startEditing(image)
                }
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { AppConfig.showOnboarding && !onboardingDone },
            set: { if !$0 { onboardingDone = true } }
        )) {
            OnboardingView { onboardingDone = true }
        }
    }

    /// Loads a new photo and shows the editor.
    private func startEditing(_ image: UIImage) {
        router.path = [.editor]
        Task { await session.load(image) }
    }
}

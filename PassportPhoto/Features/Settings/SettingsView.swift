import SwiftUI

struct SettingsView: View {
    @Environment(TipStore.self) private var tips
    @Environment(PhotoSession.self) private var session
    @Environment(\.dismiss) private var dismiss

    @State private var tipsReset = 0

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        @Bindable var tipSettings = tips
        NavigationStack {
            List {
                Section {
                    Toggle(isOn: $tipSettings.tipsEnabled) {
                        Label("Show tips", systemImage: "lightbulb")
                    }
                    Button {
                        tips.reset()
                        tipsReset += 1
                    } label: {
                        Label("Show all tips again", systemImage: "arrow.counterclockwise")
                    }
                    Button {
                        dismiss()
                        // Wait for this sheet to close before presenting the introduction.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            UserDefaults.standard.set(false, forKey: OnboardingState.key)
                        }
                    } label: {
                        Label("Replay introduction", systemImage: "play.rectangle")
                    }
                } header: {
                    Text("Help")
                } footer: {
                    Text("Tips appear on each screen to help you get a photo that's accepted first time.")
                }

                Section("Guide") {
                    NavigationLink {
                        PhotoGuideView(spec: session.spec, showsDoneButton: false)
                    } label: {
                        Label("Photo guide", systemImage: "book")
                    }
                }

                Section {
                    LabeledContent("Version", value: version)
                    Link(destination: AppConfig.sourceCodeURL) {
                        Label("Source code (MIT License)", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                    Link(destination: AppConfig.reportIssueURL) {
                        Label("Report a problem or request a country", systemImage: "exclamationmark.bubble")
                    }
                } header: {
                    Text("About")
                } footer: {
                    Text("\(AppConfig.appName) is open source. Your photos are processed on this device and never uploaded unless you share them. Rules change, so always confirm requirements with the issuing authority.")
                }
            }
            .tint(DS.Palette.accent)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sensoryFeedback(.success, trigger: tipsReset)
        }
    }
}

enum OnboardingState {
    static let key = "onboarding.completed"
}

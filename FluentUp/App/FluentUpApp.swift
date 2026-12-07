import SwiftUI
import SwiftData
import LearningCore

@main
struct FluentUpApp: App {
    @State private var container: ModelContainer?
    @State private var storageUnavailable = false

    init() { VoiceAudio.clearAbandonedTakes() }

    var body: some Scene {
        WindowGroup {
            Group {
                if let container {
                    RootView().modelContainer(container)
                } else if storageUnavailable {
                    ContentUnavailableView {
                        Label("Learning data unavailable", systemImage: "externaldrive.badge.exclamationmark")
                    } description: {
                        Text("FluentUp couldn’t open your local learning data.")
                    } actions: {
                        Button("Try again", action: load)
                    }
                } else {
                    ProgressView("Opening FluentUp")
                }
            }
            .tint(.fluent)
            .task { if container == nil { load() } }
            #if os(macOS)
            .frame(minWidth: 680, minHeight: 480)
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 1000, height: 720)
        .windowResizability(.contentMinSize)
        #endif
    }

    private func load() {
        do {
            container = try .fluentUp()
            storageUnavailable = false
        } catch {
            storageUnavailable = true
        }
    }
}

struct RootView: View {
    @Query private var profiles: [GuestProfile]
    @State private var tab = Tab.home

    enum Tab: String, CaseIterable {
        case home, learn, speak, practice, profile

        var title: String { rawValue.capitalized }

        func symbol(selected: Bool) -> String {
            switch self {
            case .home: selected ? "house.fill" : "house"
            case .learn: selected ? "book.fill" : "book"
            case .speak: selected ? "bubble.left.and.bubble.right.fill" : "bubble.left.and.bubble.right"
            case .practice: selected ? "rectangle.on.rectangle.fill" : "rectangle.on.rectangle"
            case .profile: selected ? "person.crop.circle.fill" : "person.crop.circle"
            }
        }
    }

    var body: some View {
        if let profile = profiles.first {
            navigation(for: profile)
                .modifier(DailyChallengeTracking())
                .preferredColorScheme(profile.appearance == "Dark" ? .dark : profile.appearance == "Light" ? .light : nil)
        } else {
            OnboardingView()
        }
    }
    @ViewBuilder private func navigation(for profile: GuestProfile) -> some View {
        #if os(macOS)
        NavigationSplitView {
            List(Tab.allCases, id: \.self, selection: sidebarSelection) { destination in
                Label(destination.title, systemImage: destination.symbol(selected: false))
                    .tag(destination)
                    .accessibilityIdentifier("destination-\(destination.rawValue)")
            }
            .listStyle(.sidebar)
            .navigationTitle("FluentUp")
            .navigationSplitViewColumnWidth(min: 155, ideal: 185, max: 225)
        } detail: {
            NavigationStack { screen(tab, profile: profile) }
                .id(tab)
        }
        #else
        TabView(selection: $tab) {
            NavigationStack { HomeView(profile: profile, showProfile: { tab = .profile }) }
                .tabItem { Label("Home", systemImage: Tab.home.symbol(selected: tab == .home)) }.tag(Tab.home)
            NavigationStack { LearnView(profile: profile) }
                .tabItem { Label("Learn", systemImage: Tab.learn.symbol(selected: tab == .learn)) }.tag(Tab.learn)
            NavigationStack { SpeakView(profile: profile) }
                .tabItem { Label("Speak", systemImage: Tab.speak.symbol(selected: tab == .speak)) }.tag(Tab.speak)
            NavigationStack { PracticeView(profile: profile) }
                .tabItem { Label("Practice", systemImage: Tab.practice.symbol(selected: tab == .practice)) }.tag(Tab.practice)
            NavigationStack { ProfileView(profile: profile) }
                .tabItem { Label("Profile", systemImage: Tab.profile.symbol(selected: tab == .profile)) }.tag(Tab.profile)
        }
        .toolbarBackground(Color.surface, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        #endif
    }

    #if os(macOS)
    private var sidebarSelection: Binding<Tab?> {
        Binding(get: { tab }, set: { if let selection = $0 { tab = selection } })
    }

    @ViewBuilder private func screen(_ destination: Tab, profile: GuestProfile) -> some View {
        switch destination {
        case .home: HomeView(profile: profile, showProfile: { tab = .profile })
        case .learn: LearnView(profile: profile)
        case .speak: SpeakView(profile: profile)
        case .practice: PracticeView(profile: profile)
        case .profile: ProfileView(profile: profile)
        }
    }
    #endif
}

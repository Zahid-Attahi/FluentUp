import SwiftUI
import SwiftData
import LearningCore

struct OnboardingView: View {
    @Environment(\.modelContext) private var context
    @State private var settingUp = false
    @State private var language = Language.english
    @State private var level = Level.a1
    @State private var goals: Set<Goal> = [.conversation]
    @State private var minutes = 5
    @State private var saveFailed = false

    var body: some View {
        NavigationStack {
            Page {
                HeroSurface(symbol: "globe.europe.africa.fill", accent: Color(red: 0.66, green: 0.89, blue: 0.82)) {
                    BrandMark().frame(width: 64)
                    Text("FluentUp").font(.largeTitle.weight(.heavy)).fontDesign(.rounded)
                        .accessibilityAddTraits(.isHeader)
                    Text("Make conversation part of your day.").font(.title3.weight(.semibold))
                }
                Panel {
                    Label("Follow an English or Spanish course", systemImage: "book").font(.headline)
                    Label("Practice speaking and listening offline", systemImage: "waveform").font(.headline)
                    Label("Keep progress on this device", systemImage: "checkmark.shield").font(.headline)
                }
                PrimaryButton(title: "Get started") { settingUp = true }
                Button("Skip setup") { savePlan() }
                    .frame(minHeight: 44)
            }
            .navigationDestination(isPresented: $settingUp) {
                Page {
                    PageHeading(title: "Your learning plan", detail: "Pick what fits. You can make changes in Profile.")
                    Panel {
                        SectionTitle("Language and level")
                        Picker("Learning language", selection: $language) {
                            ForEach(Language.available) { Text($0.name).tag($0) }
                        }
                        .accessibilityIdentifier("onboarding-language")
                        .frame(minHeight: 44)
                        Picker("Current proficiency", selection: $level) {
                            ForEach(Level.allCases) { Text($0.label).tag($0) }
                        }
                        .frame(minHeight: 44)
                        Text("The starter course begins at A1. Your selected level is saved in your profile.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Panel(accent: .fluentMint) {
                        SectionTitle("Learning goals")
                        ForEach(Goal.allCases.filter { $0 != .pronunciation || language == .english }) { goal in
                            Toggle(goal.rawValue, isOn: Binding(
                                get: { goals.contains(goal) },
                                set: { if $0 { goals.insert(goal) } else { goals.remove(goal) } }
                            ))
                            .frame(minHeight: 44)
                        }
                        Divider()
                        MinutesPicker(minutes: $minutes).frame(minHeight: 44)
                    }
                    PrimaryButton(title: "Start learning") { savePlan() }
                }
                .navigationTitle("Your learning plan")
                .fluentInlineTitle()
            }
            .alert("Couldn’t save your plan", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Try starting again.")
            }
        }
    }

    private func savePlan() {
        let selected = goals.filter { $0 != .pronunciation || language == .english }
        context.insert(GuestProfile(language: language, dailyMinutes: minutes))
        context.insert(LanguagePlan(language: language, level: level, goals: selected))
        _ = saveChanges(context) { saveFailed = true }
    }
}

struct MinutesPicker: View {
    @Binding var minutes: Int

    var body: some View {
        Picker("Minutes per day", selection: $minutes) {
            ForEach([5, 10, 15, 20], id: \.self) { Text("\($0) minutes").tag($0) }
        }
    }
}

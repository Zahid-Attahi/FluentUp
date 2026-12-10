import SwiftUI
import SwiftData
import LearningCore

struct LibraryView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var plans: [LanguagePlan]
    @State private var saveFailed = false
    let profile: GuestProfile

    var body: some View {
        Page {
            PageHeading(title: "Languages", detail: "Choose your learning course.")
            ForEach(Language.available) { language in
                Button {
                    if !plans.contains(where: { $0.languageID == language.id }) {
                        context.insert(LanguagePlan(language: language))
                    }
                    profile.languageID = language.id
                    if saveChanges(context, onFailure: { saveFailed = true }) { dismiss() }
                } label: {
                    Panel(accent: language == .english ? .fluent : .fluentMint) {
                        HStack(spacing: 13) {
                            SymbolBadge(symbol: "character.bubble.fill", tint: language == .english ? .fluent : .fluentMint)
                            languageLabel(language)
                            Spacer(minLength: 0)
                            Image(systemName: profile.language == language ? "checkmark.circle.fill" : "arrow.up.right")
                                .foregroundStyle(Color.fluent)
                                .accessibilityLabel(profile.language == language ? "Selected" : "Choose course")
                        }
                    }
                }
                .buttonStyle(PressFeedback())
                .foregroundStyle(.primary)
                .accessibilityIdentifier("course-\(language.id)")
            }
            SectionTitle("Planned courses")
            Panel {
                ForEach(Language.allCases.filter { $0.lessons.isEmpty }) { language in
                    languageLabel(language)
                }
            }
        }
        .navigationTitle("Languages")
        .alert("Couldn’t switch languages", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try selecting the language again.")
        }
    }

    private func languageLabel(_ language: Language) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(language.name).font(.headline)
            Text(language.nativeName).foregroundStyle(.secondary)
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }
}

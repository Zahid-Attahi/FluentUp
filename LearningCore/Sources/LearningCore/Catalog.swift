import Foundation

public enum Language: String, CaseIterable, Identifiable {
    case english, spanish, french, german, arabic, japanese, korean, italian, portuguese, mandarin

    public var id: String { rawValue }
    public var name: String { self == .mandarin ? "Mandarin Chinese" : rawValue.capitalized }
    public var nativeName: String {
        switch self {
        case .english: "English"
        case .spanish: "Español"
        case .french: "Français"
        case .german: "Deutsch"
        case .arabic: "العربية"
        case .japanese: "日本語"
        case .korean: "한국어"
        case .italian: "Italiano"
        case .portuguese: "Português"
        case .mandarin: "中文"
        }
    }
    public var units: [CourseUnit] {
        switch self {
        case .english: CourseContent.english
        case .spanish: CourseContent.spanish
        default: []
        }
    }
    public var lessons: [Lesson] {
        switch self {
        case .english: CourseContent.englishLessons
        case .spanish: CourseContent.spanishLessons
        default: []
        }
    }
    public static var available: [Self] { allCases.filter { !$0.lessons.isEmpty } }
}

public enum Level: String, CaseIterable, Identifiable {
    case a1, a2, b1, b2, c1, c2
    public var id: String { rawValue }
    public var label: String { rawValue.uppercased() }
}

public enum Goal: String, CaseIterable, Identifiable {
    case conversation = "Everyday conversation"
    case travel = "Travel"
    case education = "Education"
    case career = "Career development"
    case pronunciation = "American English pronunciation"
    case fluency = "General fluency"
    public var id: String { rawValue }
}

public struct Exercise: Identifiable {
    public enum Kind { case choice, blank, order, match, listening, translation, speaking }

    public struct Pair: Identifiable, Equatable {
        public let term: String
        public let meaning: String
        public var id: String { term }

        init(_ term: String, _ meaning: String) {
            self.term = term
            self.meaning = meaning
        }
    }

    public let kind: Kind
    public let audioText: String?
    public let pairs: [Pair]
    public let tokens: [String]
    let alternatives: [String]
    public let id: String
    public let prompt: String
    public let choices: [String]
    public let answer: String
    public let explanation: String
    let vocabulary: [String]

    init(id: String, prompt: String, choices: [String], answer: String, explanation: String,
         vocabulary: [String] = [], kind: Kind? = nil, audioText: String? = nil,
         pairs: [Pair] = [], tokens: [String] = [], alternatives: [String] = []) {
        self.kind = kind ?? (choices.isEmpty ? .blank : .choice)
        self.audioText = audioText
        self.pairs = pairs
        self.tokens = tokens
        self.alternatives = alternatives
        self.id = id
        self.prompt = prompt
        self.choices = choices
        self.answer = answer
        self.explanation = explanation
        self.vocabulary = vocabulary
    }

    public func accepts(_ response: String) -> Bool {
        func normalize(_ value: String) -> String {
            value.split(whereSeparator: \.isWhitespace).joined(separator: " ")
                .replacingOccurrences(of: "’", with: "'")
                .folding(options: [.caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
                .trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "!?.,¡¿")))
        }
        return ([answer] + alternatives).contains { normalize(response) == normalize($0) }
    }

    public func accepts(matches: [String: String]) -> Bool {
        !pairs.isEmpty && matches.count == pairs.count && pairs.allSatisfy { matches[$0.term] == $0.meaning }
    }
}

public struct Lesson: Identifiable {
    public let id: String
    public let title: String
    public let objective: String
    public let symbol: String
    public let exercises: [Exercise]
    public var level: Level { .a1 }
}

enum StarterCatalog {
    static let english = [
        Lesson(id: "en-greetings", title: "Say hello", objective: "Greet someone and introduce yourself.", symbol: "hand.wave", exercises: [
            Exercise(id: "greeting", prompt: "You arrive at work at 9 a.m. What do you say?", choices: ["Good night", "Good morning", "See you later"], answer: "Good morning", explanation: "Use 'Good morning' as a greeting before noon. 'Good night' is usually a farewell."),
            Exercise(id: "name", prompt: "Fill in the blank: My name ___ Maya.", choices: [], answer: "is", explanation: "'My name' is singular, so it takes 'is'."),
            Exercise(id: "meeting", prompt: "Someone introduces themselves. What is a friendly reply?", choices: ["I am later", "Good night", "Nice to meet you"], answer: "Nice to meet you", explanation: "'Nice to meet you' is a friendly response when you first meet someone.")
        ]),
        Lesson(id: "en-coffee", title: "Order a coffee", objective: "Make a polite request and respond at a café.", symbol: "cup.and.saucer", exercises: [
            Exercise(id: "request", prompt: "Which is a polite way to order?", choices: ["I'd like a coffee, please", "Coffee is a drink", "I make coffee"], answer: "I'd like a coffee, please", explanation: "'I'd like' is short for 'I would like' and is useful for polite requests."),
            Exercise(id: "milk", prompt: "Fill in the blank: Coffee with milk, ___.", choices: [], answer: "please", explanation: "Adding 'please' makes a request more polite.", vocabulary: ["please"]),
            Exercise(id: "takeout", prompt: "You want to take your drink with you. What do you say?", choices: ["For here", "In a cup", "To go"], answer: "To go", explanation: "In American English, 'to go' means you will take the order away.")
        ])
    ]

    static let spanish = [
        Lesson(id: "es-greetings", title: "Say hello", objective: "Greet someone and give your name in Spanish.", symbol: "hand.wave", exercises: [
            Exercise(id: "hello", prompt: "Which word means 'hello'?", choices: ["Adiós", "Hola", "Gracias"], answer: "Hola", explanation: "'Hola' is a greeting you can use throughout the day. The h is silent.", vocabulary: ["hola"]),
            Exercise(id: "name", prompt: "Fill in the blank: Me ___ Ana. (My name is Ana.)", choices: [], answer: "llamo", explanation: "'Me llamo' introduces your name. It's a form of the verb 'llamarse'.", vocabulary: ["llamo"]),
            Exercise(id: "meeting", prompt: "Which phrase means 'Nice to meet you'?", choices: ["Mucho gusto", "Hasta mañana", "Buenos días"], answer: "Mucho gusto", explanation: "'Mucho gusto' is a common response to an introduction.")
        ]),
        Lesson(id: "es-cafe", title: "At the café", objective: "Order a drink and thank the server.", symbol: "cup.and.saucer", exercises: [
            Exercise(id: "water", prompt: "Which phrase requests water?", choices: ["Un café, por favor", "Agua, por favor", "La cuenta, por favor"], answer: "Agua, por favor", explanation: "'Agua' means water. 'Por favor' means please.", vocabulary: ["agua"]),
            Exercise(id: "please", prompt: "Fill in the blank: Un café, por ___.", choices: [], answer: "favor", explanation: "'Por favor' is the full expression for 'please'.", vocabulary: ["por favor"]),
            Exercise(id: "thanks", prompt: "How do you say 'thank you'?", choices: ["De nada", "Buenas tardes", "Gracias"], answer: "Gracias", explanation: "'Gracias' means 'thank you'. 'De nada' is a reply meaning 'you're welcome'.", vocabulary: ["gracias"])
        ])
    ]
}

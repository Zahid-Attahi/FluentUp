public struct CourseUnit: Identifiable {
    public let id: String
    public let title: String
    public let symbol: String
    public let lessons: [Lesson]
}

public extension Language {
    var flashcards: [VocabularyCard] {
        switch self {
        case .english: CourseContent.englishFlashcards
        case .spanish: CourseContent.spanishFlashcards
        default: []
        }
    }
}

public struct VocabularyCard: Identifiable {
    public let id: String
    public let front: String
    public let back: String
}

enum CourseContent {
    static let english = makeUnits(prefix: "en", inSpanish: false, starters: StarterCatalog.english)
        + skills(prefix: "en", inSpanish: false)
    static let spanish = makeUnits(prefix: "es", inSpanish: true, starters: StarterCatalog.spanish)
        + skills(prefix: "es", inSpanish: true)

    static let englishLessons = english.flatMap(\.lessons)
    static let spanishLessons = spanish.flatMap(\.lessons)
    static let englishFlashcards = makeFlashcards(from: englishLessons)
    static let spanishFlashcards = makeFlashcards(from: spanishLessons)

    private static func makeFlashcards(from lessons: [Lesson]) -> [VocabularyCard] {
        lessons.flatMap { lesson in
            lesson.exercises.flatMap { exercise in
                exercise.pairs.enumerated().map { index, pair in
                    VocabularyCard(id: "\(lesson.id)/\(exercise.id)/\(index)", front: pair.term, back: pair.meaning)
                }
            }
        }
    }

    private struct Phrase {
        let english: String
        let spanish: String
        init(_ english: String, _ spanish: String) {
            self.english = english
            self.spanish = spanish
        }
    }

    private struct Topic {
        let id: String
        let title: String
        let symbol: String
        let vocabulary: [Phrase]
        let apply: Phrase
        let listen: Phrase
        let note: Phrase
        var starter: Int? = nil
        var alternatives: [Phrase] = []
    }

    private static let topics: [Topic] = [
        Topic(id: "greetings", title: "Greetings and introductions", symbol: "hand.wave",
              vocabulary: [.init("good afternoon", "buenas tardes"), .init("goodbye", "adiós"), .init("nice to meet you", "mucho gusto")],
              apply: .init("My name is Elena", "Me llamo Elena"), listen: .init("Good afternoon, how are you?", "Buenas tardes, ¿cómo estás?"),
              note: .init("Use “my name is” when you introduce yourself.", "Me llamo is a natural way to give your name."), starter: 0),
        Topic(id: "food", title: "Food and ordering", symbol: "cup.and.saucer",
              vocabulary: [.init("the menu", "el menú"), .init("the check", "la cuenta"), .init("water", "agua")],
              apply: .init("I'd like water, please", "Quisiera agua, por favor"), listen: .init("The check, please", "La cuenta, por favor"),
              note: .init("Use “I'd like” to make a polite request.", "Quisiera is a polite way to ask for something."), starter: 1),
        Topic(id: "vocabulary", title: "Beginner vocabulary", symbol: "text.book.closed",
              vocabulary: [.init("the book", "el libro"), .init("the pen", "el bolígrafo"), .init("the bag", "la bolsa")],
              apply: .init("The book is in the bag", "El libro está en la bolsa"), listen: .init("I need a pen", "Necesito un bolígrafo"),
              note: .init("In tells you where something is.", "Use está to say where a thing is."),
              alternatives: [.init("The book is inside the bag", "El libro está dentro de la bolsa")]),
        Topic(id: "numbers", title: "Numbers and everyday expressions", symbol: "number",
              vocabulary: [.init("two", "dos"), .init("five", "cinco"), .init("ten", "diez")],
              apply: .init("I have five books", "Tengo cinco libros"), listen: .init("Two tickets, please", "Dos boletos, por favor"),
              note: .init("In English, the number comes before the noun.", "Put the number before the noun, and use libros for more than one book.")),
        Topic(id: "family", title: "Family and relationships", symbol: "person.2",
              vocabulary: [.init("my sister", "mi hermana"), .init("my brother", "mi hermano"), .init("my mother", "mi madre")],
              apply: .init("This is my sister", "Esta es mi hermana"), listen: .init("My brother lives here", "Mi hermano vive aquí"),
              note: .init("“This is” introduces someone nearby.", "Use esta with hermana and mi to mean my.")),
        Topic(id: "travel", title: "Travel and directions", symbol: "map",
              vocabulary: [.init("left", "izquierda"), .init("right", "derecha"), .init("straight ahead", "todo recto")],
              apply: .init("Where is the station?", "¿Dónde está la estación?"), listen: .init("Turn left at the corner", "Gire a la izquierda en la esquina"),
              note: .init("Start with “where is” when asking for a location.", "Use dónde and está when asking where a place is."),
              alternatives: [.init("Where's the station?", "¿Dónde queda la estación?")]),
        Topic(id: "routines", title: "Daily routines", symbol: "sunrise",
              vocabulary: [.init("I get up", "me levanto"), .init("I eat breakfast", "desayuno"), .init("I study", "estudio")],
              apply: .init("I study in the morning", "Estudio por la mañana"), listen: .init("I get up at seven", "Me levanto a las siete"),
              note: .init("Use “in the morning” to describe when a routine happens.", "Use por la mañana for in the morning. Estudio already indicates who studies.")),
        Topic(id: "grammar", title: "Grammar fundamentals", symbol: "character.book.closed",
              vocabulary: [.init("I am", "yo soy"), .init("you are", "tú eres"), .init("she is", "ella es")],
              apply: .init("She is a student", "Ella es estudiante"), listen: .init("I am a teacher", "Soy docente"),
              note: .init("Use is with she and a before a singular job or role.", "Use es with ella. Spanish usually leaves out the article before an unmodified profession or role."),
              alternatives: [.init("She's a student", "Es estudiante")]),
        Topic(id: "questions", title: "Questions and conversations", symbol: "bubble.left.and.bubble.right",
              vocabulary: [.init("who", "quién"), .init("when", "cuándo"), .init("why", "por qué")],
              apply: .init("When does the shop open?", "¿Cuándo abre la tienda?"), listen: .init("Who is calling?", "¿Quién llama?"),
              note: .init("Use does before the subject and the base form open after it.", "Cuándo takes an accent in a question. Abre means opens.")),
        Topic(id: "listening", title: "Listening comprehension", symbol: "headphones",
              vocabulary: [.init("today", "hoy"), .init("tomorrow", "mañana"), .init("now", "ahora")],
              apply: .init("The train leaves tomorrow", "El tren sale mañana"), listen: .init("The bus leaves now", "El autobús sale ahora"),
              note: .init("Tomorrow tells you when the train leaves.", "Sale means leaves, and mañana here tells you when."))
    ]

    private static func makeUnits(prefix: String, inSpanish: Bool, starters: [Lesson]) -> [CourseUnit] {
        func target(_ phrase: Phrase) -> String { inSpanish ? phrase.spanish : phrase.english }
        func translation(_ phrase: Phrase) -> String { inSpanish ? phrase.english : phrase.spanish }

        return topics.enumerated().map { index, topic in
            let base = "\(prefix)-unit-\(topic.id)"
            let words = topic.vocabulary.map { Exercise.Pair(target($0), translation($0)) }
            let match = Exercise(id: "match", prompt: "Match each item to its translation.", choices: [],
                                 answer: words.map { "\($0.term) — \($0.meaning)" }.joined(separator: "\n"),
                                 explanation: "Read each pair aloud and connect it with its meaning.",
                                 vocabulary: words.map(\.term), kind: .match, pairs: words)
            let vocabulary = Lesson(id: "\(base)-words", title: "Learn the key words",
                                    objective: "Connect useful words with their meanings.", symbol: topic.symbol,
                                    exercises: [
                                        Exercise(id: "recognize", prompt: "Choose the phrase for “\(translation(topic.vocabulary[0]))”.",
                                                 choices: [words[1].term, words[0].term, words[2].term], answer: words[0].term,
                                                 explanation: "“\(words[0].term)” means “\(words[0].meaning)”.",
                                                 vocabulary: [words[0].term]),
                                        match
                                    ])
            let phrase = target(topic.apply)
            let chunks = phrase.split(separator: " ").map(String.init)
            // Move the first token, so the bank is predictably shuffled without changing a saved draft.
            let tokens = Array(chunks.dropFirst()) + Array(chunks.prefix(1))
            let listeningChoice = [target(topics[(index + 1) % topics.count].listen),
                                   target(topic.listen), target(topics[(index + 2) % topics.count].listen)]
            let conversation = Lesson(id: "\(base)-phrases", title: "Put it into practice",
                                      objective: "Build a phrase and listen for its meaning.", symbol: "bubble.left",
                                      exercises: [
                                        Exercise(id: "listen", prompt: "Play the audio and choose the phrase you hear.",
                                                 choices: listeningChoice, answer: target(topic.listen),
                                                 explanation: "The phrase means “\(translation(topic.listen))”.", kind: .listening,
                                                 audioText: target(topic.listen)),
                                        Exercise(id: "build", prompt: "Build the phrase for “\(translation(topic.apply))”.",
                                                 choices: [], answer: phrase, explanation: target(topic.note),
                                                 kind: .order, tokens: tokens),
                                        topic.starter != nil ? match :
                                            Exercise(id: "translate", prompt: "Translate into \(inSpanish ? "Spanish" : "English"): “\(translation(topic.apply))”.",
                                                     choices: [], answer: phrase, explanation: target(topic.note), kind: .translation,
                                                     alternatives: topic.alternatives.map(target)),
                                        Exercise(id: "speak", prompt: "Listen, then say “\(target(topic.listen))”.",
                                                 choices: [], answer: target(topic.listen),
                                                 explanation: "The phrase means “\(translation(topic.listen))”.",
                                                 kind: .speaking, audioText: target(topic.listen))
                                      ])
            let first = topic.starter.map { starters[$0] } ?? vocabulary
            return CourseUnit(id: base, title: topic.title, symbol: topic.symbol, lessons: [first, conversation])
        }
    }
}

extension CourseContent {
    private struct Skill {
        let id: String
        let title: String
        let objective: String
        let phrases: [Phrase]
        let usage: Phrase
        let gap: (prompt: Phrase, answer: Phrase)?

        init(_ id: String, _ title: String, _ objective: String, _ first: Phrase, _ second: Phrase,
             _ third: Phrase, _ usage: Phrase, gap: (prompt: Phrase, answer: Phrase)? = nil) {
            self.id = id
            self.title = title
            self.objective = objective
            phrases = [first, second, third]
            self.usage = usage
            self.gap = gap
        }
    }

    private struct SkillUnit {
        let id: String
        let title: String
        let symbol: String
        let lessons: [Skill]

        init(_ id: String, _ title: String, _ symbol: String, _ lessons: [Skill]) {
            self.id = id
            self.title = title
            self.symbol = symbol
            self.lessons = lessons
        }
    }

    private static let skillUnits: [SkillUnit] = [
        .init("meet", "Getting to know people", "hand.wave.fill", [
            .init("origin", "Say where you’re from", "Ask and answer a question about someone’s hometown.",
                  .init("Where are you from?", "¿De dónde eres?"),
                  .init("I'm from Lima", "Soy de Lima"),
                  .init("I live near the park", "Vivo cerca del parque"),
                  .init("From introduces your origin. Live tells someone where you stay now.",
                        "Use ser de for origin and vivir for your current home. Cerca de means near.")),
            .init("spelling", "Spell a name", "Ask someone to spell or repeat their name.",
                  .init("How do you spell your name?", "¿Cómo se escribe tu nombre?"),
                  .init("Could you repeat your last name?", "¿Puedes repetir tu apellido?"),
                  .init("My last name is Rivera", "Mi apellido es Rivera"),
                  .init("Use how do you spell to ask for the letters. Last name means family name.",
                        "Apellido means last name. Cómo takes an accent in a question.")),
            .init("courtesy", "Keep an introduction going", "Make a polite request when you miss part of an introduction.",
                  .init("Could you speak more slowly?", "¿Puedes hablar más despacio?"),
                  .init("I didn't catch your name", "No entendí tu nombre"),
                  .init("Thanks for introducing yourself", "Gracias por presentarte"),
                  .init("Didn't catch often means you didn't hear or understand something.",
                        "Más despacio means more slowly. Gracias por can be followed by an action."))]),
        .init("time", "Time and plans", "clock.fill", [
            .init("clock", "Tell the time", "Distinguish exact hours, half hours, and quarter hours.",
                  .init("It's one o'clock", "Es la una"),
                  .init("It's half past three", "Son las tres y media"),
                  .init("It's a quarter past six", "Son las seis y cuarto"),
                  .init("Half past adds thirty minutes. A quarter past adds fifteen.",
                        "Use es la for one o’clock and son las for other hours. Y media adds thirty minutes."),
                  gap: (.init("It's half ___ three", "Son las tres y ___"), .init("past", "media"))),
            .init("appointment", "Make an appointment", "Confirm an appointment day and time.",
                  .init("Are you free on Tuesday?", "¿Estás libre el martes?"),
                  .init("My appointment is at ten", "Mi cita es a las diez"),
                  .init("I can come after lunch", "Puedo venir después de comer"),
                  .init("Use on for a day, at for a clock time, and after for a later event.",
                        "Use el before a day for a specific date and a las before an appointment time.")),
            .init("opening", "Check opening hours", "Ask when a place opens and understand a closing time.",
                  .init("Does the bank open at nine?", "¿El banco abre a las nueve?"),
                  .init("It closes at six on Fridays", "Cierra a las seis los viernes"),
                  .init("We're closed on Sundays", "Estamos cerrados los domingos"),
                  .init("After does, use open rather than opens. On Fridays describes a recurring schedule.",
                        "Los viernes means on Fridays, a habit. Está cerrado describes a closed place."))]),
        .init("people", "Family and friends", "person.2.fill", [
            .init("household", "Describe your household", "Say who you live with and where relatives live.",
                  .init("I live with my parents", "Vivo con mis padres"),
                  .init("My cousin lives in another city", "Mi primo vive en otra ciudad"),
                  .init("This is a photo of my family", "Esta es una foto de mi familia"),
                  .init("Use live with before a person and live in before a city.",
                        "Mi becomes mis before plural padres. Use con for with and en for a city.")),
            .init("age", "Talk about age", "Ask someone’s age and distinguish older from younger.",
                  .init("How old is your brother?", "¿Cuántos años tiene tu hermano?"),
                  .init("My sister is twenty years old", "Mi hermana tiene veinte años"),
                  .init("He's my younger brother", "Es mi hermano menor"),
                  .init("Use be to express age in English. Younger describes the person with fewer years.",
                        "Spanish uses tener años for age. Menor here means younger."),
                  gap: (.init("My sister ___ twenty years old", "Mi hermana ___ veinte años"), .init("is", "tiene"))),
            .init("invite", "Invite a friend", "Suggest a meeting and respond politely.",
                  .init("Would you like to come over?", "¿Te gustaría venir a mi casa?"),
                  .init("I can't today, but tomorrow works", "Hoy no puedo, pero mañana me viene bien"),
                  .init("See you at the park", "Nos vemos en el parque"),
                  .init("Would you like to is a polite invitation. Tomorrow works means tomorrow is convenient.",
                        "Te gustaría is a polite invitation. Me viene bien means it works for me."))]),
        .init("restaurant", "At the restaurant", "fork.knife", [
            .init("table", "Ask for a table", "Request a table and say how many people are coming.",
                  .init("A table for two, please", "Una mesa para dos, por favor"),
                  .init("Do you have a reservation?", "¿Tiene reservación?"),
                  .init("We'd like to sit outside", "Nos gustaría sentarnos afuera"),
                  .init("A table for two names the number of guests. We'd like is a polite request.",
                        "Para dos gives the number of guests. Nos gustaría is a polite request for a group.")),
            .init("ingredients", "Ask about ingredients", "Ask what a dish contains and communicate an allergy.",
                  .init("Does this dish contain peanuts?", "¿Este plato contiene cacahuates?"),
                  .init("I have a milk allergy", "Tengo alergia a la leche"),
                  .init("I'd like the soup without cream", "Quisiera la sopa sin crema"),
                  .init("Contain asks whether an ingredient is present. Without means it must be left out.",
                        "Use alergia a before the ingredient. Sin means without. Cacahuates is common in Mexico.")),
            .init("pay", "Pay for the meal", "Ask for the check and choose how to pay.",
                  .init("Could we have the check, please?", "¿Nos trae la cuenta, por favor?"),
                  .init("I'll pay by card", "Voy a pagar con tarjeta"),
                  .init("Can we pay separately?", "¿Podemos pagar por separado?"),
                  .init("By card and in cash describe payment methods. Separately means each person pays their own share.",
                        "La cuenta is the restaurant check. Con tarjeta means by card."))]),
        .init("shopping", "Shopping and prices", "bag.fill", [
            .init("price", "Ask the price", "Ask how much one item or several items cost.",
                  .init("How much does this shirt cost?", "¿Cuánto cuesta esta camisa?"),
                  .init("How much do these shoes cost?", "¿Cuánto cuestan estos zapatos?"),
                  .init("That one's cheaper", "Ese es más barato"),
                  .init("Use does for one item and do for plural items. Cheaper means it costs less.",
                        "Use cuesta for one thing and cuestan for several. Más barato means cheaper.")),
            .init("size", "Find the right size", "Ask to try something on and explain how it fits.",
                  .init("Can I try this jacket on?", "¿Puedo probarme esta chaqueta?"),
                  .init("Do you have it in a smaller size?", "¿La tiene en una talla más pequeña?"),
                  .init("These pants are too long", "Estos pantalones me quedan demasiado largos"),
                  .init("Try on means putting on clothing to check the fit. Too long means longer than you need.",
                        "Talla is a clothing size. Me quedan largos describes how the pants fit you.")),
            .init("receipt", "Handle a return", "Ask about returning an item and find your receipt.",
                  .init("I'd like to return this bag", "Quisiera devolver esta bolsa"),
                  .init("Here's the receipt", "Aquí está el recibo"),
                  .init("Can I exchange it for another color?", "¿Puedo cambiarla por otro color?"),
                  .init("Return means take it back. Exchange means get a different item instead.",
                        "Devolver means return an item. Cambiarla por means exchange it for something else."))]),
        .init("habits", "Routines and frequency", "sun.max.fill", [
            .init("morning", "Describe a morning routine", "Put common routine activities in order.",
                  .init("I wake up before seven", "Me despierto antes de las siete"),
                  .init("I get dressed after breakfast", "Me visto después del desayuno"),
                  .init("Then I leave for work", "Luego salgo para el trabajo"),
                  .init("Before and after place events in sequence. Then introduces the next action.",
                        "Me despierto and me visto are reflexive. Luego means then.")),
            .init("frequency", "Say how often", "Use frequency words to describe your habits.",
                  .init("I always walk to work", "Siempre voy a pie al trabajo"),
                  .init("I sometimes take the bus", "A veces tomo el autobús"),
                  .init("I never work on Sundays", "Nunca trabajo los domingos"),
                  .init("Always, sometimes, and never tell how often something happens.",
                        "Siempre means always, a veces means sometimes, and nunca means never.")),
            .init("weekend", "Make weekend plans", "Talk about an upcoming plan and a free evening.",
                  .init("I'm going to visit my aunt", "Voy a visitar a mi tía"),
                  .init("I'm staying home on Saturday", "Me quedo en casa el sábado"),
                  .init("What are you doing this weekend?", "¿Qué vas a hacer este fin de semana?"),
                  .init("Going to plus a verb can express a plan. On Saturday gives the day.",
                        "Ir a plus an infinitive expresses a plan. Use a before a specific person after visitar."))]),
        .init("transport", "Transportation and directions", "tram.fill", [
            .init("tickets", "Buy a ticket", "Ask for a one-way ticket and check the departure time.",
                  .init("One ticket to the airport, please", "Un boleto al aeropuerto, por favor"),
                  .init("I'd like a one-way ticket", "Quisiera un boleto de ida"),
                  .init("What time does the next bus leave?", "¿A qué hora sale el próximo autobús?"),
                  .init("A one-way ticket covers the outward trip. What time asks for a specific hour.",
                        "De ida means one-way. A qué hora asks for a clock time.")),
            .init("routes", "Follow a route", "Use landmarks to understand or give directions.",
                  .init("Go straight to the next corner", "Siga derecho hasta la siguiente esquina"),
                  .init("Turn right after the pharmacy", "Gire a la derecha después de la farmacia"),
                  .init("The station is across from the bank", "La estación está enfrente del banco"),
                  .init("Across from means on the opposite side. After identifies the landmark to pass.",
                        "Siga and gire are polite directions. Enfrente de means across from.")),
            .init("platform", "Find your platform", "Confirm a platform and ask about a transfer.",
                  .init("Which platform does the train leave from?", "¿De qué andén sale el tren?"),
                  .init("Do I need to change trains?", "¿Tengo que cambiar de tren?"),
                  .init("Get off at the next stop", "Bájese en la próxima parada"),
                  .init("Change trains means switch to another train. Get off means leave the vehicle.",
                        "Andén is a train platform. Bájese is a polite instruction to get off."))]),
        .init("study-work", "Work and school", "briefcase.fill", [
            .init("schedule", "Find your classroom", "Ask about a class and understand room or schedule details.",
                  .init("Where is the science classroom?", "¿Dónde está el salón de ciencias?"),
                  .init("The class starts at half past eight", "La clase empieza a las ocho y media"),
                  .init("Our teacher is in room five", "Nuestro profesor está en el salón cinco"),
                  .init("Starts describes when an event begins. Use in before a room.",
                        "Use está for location. A las ocho y media means at 8:30.")),
            .init("office", "Ask for help at work", "Request help and clarify the deadline for a task.",
                  .init("Could you help me with this report?", "¿Podrías ayudarme con este informe?"),
                  .init("I need to send it before noon", "Tengo que enviarlo antes del mediodía"),
                  .init("Where should I put these files?", "¿Dónde debo poner estos archivos?"),
                  .init("Could you softens a request. Before noon means earlier than midday.",
                        "Podrías is a polite way to ask for help. Enviarlo means send it.")),
            .init("understand", "Ask for clarification", "Tell someone when you need a word or instruction explained.",
                  .init("What does this word mean?", "¿Qué significa esta palabra?"),
                  .init("Could you give me an example?", "¿Podrías darme un ejemplo?"),
                  .init("I understand the first part", "Entiendo la primera parte"),
                  .init("What does this word mean asks for meaning. An example shows the word in use.",
                        "Qué significa asks what something means. Primera goes before parte in this expression."))]),
        .init("patterns", "Grammar in everyday sentences", "text.alignleft", [
            .init("existence", "Say what’s available", "Use singular and plural patterns to describe what is present.",
                  .init("There's a supermarket nearby", "Hay un supermercado cerca"),
                  .init("There are two chairs in the room", "Hay dos sillas en el cuarto"),
                  .init("Are there any free tables?", "¿Hay mesas libres?"),
                  .init("Use there is for one item and there are for several. Questions move is or are before there.",
                        "Hay works for both singular and plural, and keeps the same form in questions.")),
            .init("descriptions", "Describe things clearly", "Use color and size to identify an item.",
                  .init("I need a blue pen", "Necesito un bolígrafo azul"),
                  .init("The small bags are here", "Las bolsas pequeñas están aquí"),
                  .init("The red notebooks are on the shelf", "Los cuadernos rojos están en el estante"),
                  .init("Adjectives usually go before the noun and stay the same in the plural.",
                        "These descriptive adjectives go after the noun. Pequeñas and rojos agree with their nouns."),
                  gap: (.init("The ___ bags are here", "Las bolsas ___ están aquí"), .init("small", "pequeñas"))),
            .init("location", "Describe where things are", "Use prepositions to locate objects in a room.",
                  .init("The keys are under the chair", "Las llaves están debajo de la silla"),
                  .init("The lamp is next to the bed", "La lámpara está al lado de la cama"),
                  .init("Is your phone on the table?", "¿Tu teléfono está sobre la mesa?"),
                  .init("Under means below, next to means beside, and on means on top of a surface.",
                        "Estar expresses location. Use están with plural llaves and está with a singular object."))]),
        .init("everyday", "Everyday questions and answers", "bubble.left.and.bubble.right.fill", [
            .init("availability", "Ask and answer practical questions", "Use yes-or-no questions to check what is available.",
                  .init("Do you have a charger?", "¿Tienes un cargador?"),
                  .init("Yes, it's on my desk", "Sí, está en mi escritorio"),
                  .init("No, but I have a cable", "No, pero tengo un cable"),
                  .init("Do you have asks about possession. Yes and no set up a short answer before giving details.",
                        "¿Tienes…? asks if someone has something. Sí meaning yes takes an accent.")),
            .init("preferences", "Talk about preferences", "Ask what someone prefers and explain your choice.",
                  .init("Do you prefer tea or coffee?", "¿Prefieres té o café?"),
                  .init("I prefer tea without sugar", "Prefiero el té sin azúcar"),
                  .init("I like coffee in the morning", "Me gusta el café por la mañana"),
                  .init("Use or to present alternatives and prefer to name the choice you like more.",
                        "Use prefieres in the question and prefiero for your own preference. Me gusta introduces something you like.")),
            .init("catchup", "Catch up with a friend", "Ask about a recent day and respond with a detail.",
                  .init("How was your day?", "¿Cómo te fue hoy?"),
                  .init("It was good, but I was busy", "Me fue bien, pero tuve mucho que hacer"),
                  .init("I went to the market after work", "Fui al mercado después del trabajo"),
                  .init("Was and went describe finished events. After work places the market visit later in the day.",
                        "¿Cómo te fue? asks how something went. Fui means I went in this context."))])
    ]

    private static func skills(prefix: String, inSpanish: Bool) -> [CourseUnit] {
        func target(_ phrase: Phrase) -> String { inSpanish ? phrase.spanish : phrase.english }
        func meaning(_ phrase: Phrase) -> String { inSpanish ? phrase.english : phrase.spanish }

        return skillUnits.map { unit in
            let base = "\(prefix)-skill-\(unit.id)"
            let lessons = unit.lessons.enumerated().map { index, lesson -> Lesson in
                let first = lesson.phrases[0]
                let second = lesson.phrases[1]
                let third = lesson.phrases[2]
                let explanation = target(lesson.usage)
                let recognition: Exercise
                if index == 0 {
                    let pairs = lesson.phrases.map { Exercise.Pair(target($0), meaning($0)) }
                    recognition = Exercise(id: "pair", prompt: "Match each phrase with its meaning.", choices: [],
                                           answer: pairs.map { "\($0.term) — \($0.meaning)" }.joined(separator: "\n"),
                                           explanation: explanation, kind: .match, pairs: pairs)
                } else {
                    recognition = Exercise(id: "listen", prompt: "Listen and choose the meaning of the phrase.",
                                           choices: index == 1 ? [meaning(second), meaning(first), meaning(third)] :
                                               [meaning(third), meaning(second), meaning(first)],
                                           answer: meaning(first),
                                           explanation: "You heard “\(target(first))”. \(explanation)",
                                           kind: .listening, audioText: target(first))
                }

                let phrase = target(second)
                let words = phrase.split(separator: " ").map(String.init)
                let build: Exercise
                if let gap = lesson.gap {
                    build = Exercise(id: "produce", prompt: "Fill the gap: \(target(gap.prompt)). \(meaning(second)).",
                                     choices: [], answer: target(gap.answer), explanation: explanation, kind: .blank)
                } else {
                    build = Exercise(id: "produce",
                                     prompt: index == 1 ? "Translate “\(meaning(second))”." :
                                         "Build the phrase for “\(meaning(second))”.",
                                     choices: [], answer: phrase, explanation: explanation,
                                     kind: index == 1 ? .translation : .order,
                                     tokens: index == 1 ? [] : Array(words.dropFirst()) + Array(words.prefix(1)))
                }

                let use: Exercise
                if index == 2 {
                    use = Exercise(id: "recall", prompt: "Which phrase means “\(meaning(third))”?",
                                   choices: [target(first), target(third), target(second)], answer: target(third),
                                   explanation: "“\(target(third))” means “\(meaning(third))”. \(explanation)")
                } else {
                    use = Exercise(id: "say", prompt: "Listen, then say “\(target(third))”.", choices: [],
                                   answer: target(third), explanation: "The phrase means “\(meaning(third))”. \(explanation)",
                                   kind: .speaking, audioText: target(third))
                }

                return Lesson(id: "\(base)-\(lesson.id)", title: lesson.title, objective: lesson.objective,
                              symbol: unit.symbol, exercises: [recognition, build, use])
            }
            return CourseUnit(id: base, title: unit.title, symbol: unit.symbol, lessons: lessons)
        }
    }
}

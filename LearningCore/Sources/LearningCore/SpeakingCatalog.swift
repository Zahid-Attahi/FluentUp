public enum SpeakingCatalog {
    public static func prompts(for language: Language, kind: SpeakingPrompt.Kind) -> [SpeakingPrompt] {
        switch (language, kind) {
        case (.english, .shadowing): english
        case (.spanish, .shadowing): spanish
        case (.english, .pronunciation): pronunciation
        case (.english, .challenge): challenges
        default: []
        }
    }

    private static func phrase(_ slug: String, _ language: Language, _ topic: String, _ level: Level,
                               _ text: String) -> SpeakingPrompt {
        .init(id: "shadowing/\(language.id)/\(slug)", language: language, kind: .shadowing,
              topic: topic, level: level, text: text, guidance: nil, examples: [], challenge: nil)
    }

    private static func sound(_ slug: String, topic: String, promptID: String? = nil, text: String,
                              tip: String, words: [String], challenge: String) -> SpeakingPrompt {
        let existing = Language.english.pronunciationPrompts.first { $0.id == promptID }
        return .init(id: "sound/english/\(slug)", language: .english, kind: .pronunciation, topic: topic,
                     level: .a1, text: existing?.text ?? text, guidance: tip, examples: words, challenge: challenge)
    }

    private static func challenge(_ slug: String, topic: String, missionID: String? = nil, text: String,
                                  objective: String, preparation: String) -> SpeakingPrompt {
        let scenario = MissionCatalog.missions(for: .english).first { $0.slug == missionID }
        let setup = scenario.map { $0.introduction + " " } ?? ""
        return .init(id: "challenge/english/\(slug)", language: .english, kind: .challenge,
                     topic: topic, level: scenario?.level ?? .a2, text: text, guidance: preparation,
                     examples: [], challenge: setup + objective)
    }

    private static let english: [SpeakingPrompt] = [
        phrase("greet", .english, "Introductions", .a1, "It's nice to meet you."),
        phrase("nearby", .english, "Introductions", .a1, "I live near the park."),
        phrase("introduction", .english, "Introductions", .a2, "I'm new to this neighborhood, so I'm still getting to know the area and the people who live here."),
        phrase("window", .english, "Coffee shop", .a1, "Can we sit by the window?"),
        phrase("order", .english, "Coffee shop", .a1, "I'd like a small coffee with milk, please."),
        phrase("recommend-menu", .english, "Coffee shop", .a2, "I haven't tried anything here before, so could you recommend something that goes well with a coffee?"),
        phrase("station", .english, "Directions", .a1, "Which way is the station?"),
        phrase("corner", .english, "Directions", .a1, "Turn left at the corner and look for the blue sign."),
        phrase("park", .english, "Directions", .a2, "If you walk past the park and turn right at the next light, the library will be on your left."),
        phrase("seat", .english, "Classmates", .a1, "Is anyone sitting here?"),
        phrase("notes", .english, "Classmates", .a1, "Could you share your notes from yesterday's lecture with me?"),
        phrase("class", .english, "Classmates", .a2, "I missed the beginning of class because the bus was late, so I'm going to ask what the assignment is."),
        phrase("help", .english, "Asking for help", .a1, "Could you help me, please?"),
        phrase("repeat", .english, "Asking for help", .a1, "I didn't catch the last part. Could you say it again?"),
        phrase("phone", .english, "Asking for help", .a2, "My phone ran out of battery on the way here, and I need to find a place where I can charge it."),
        phrase("appointment", .english, "Appointments", .a1, "Do you have anything on Friday?"),
        phrase("time", .english, "Appointments", .a1, "I can't come in the morning, but two o'clock works for me."),
        phrase("reschedule", .english, "Appointments", .a2, "I need to reschedule my appointment because I have a meeting at the same time, and I won't be able to leave early."),
        phrase("plane", .english, "Travel", .a1, "Has boarding started yet?"),
        phrase("carry-on", .english, "Travel", .a1, "I'd like to check whether this bag fits under the seat."),
        phrase("connection", .english, "Travel", .a2, "My first flight arrived late, so could you tell me where I should go to catch my connecting flight?"),
        phrase("size", .english, "Shopping", .a1, "Does this come in blue?"),
        phrase("return", .english, "Shopping", .a1, "Can I return this if it doesn't fit?"),
        phrase("try-on", .english, "Shopping", .a2, "I usually wear a medium, but this shirt feels tight around the shoulders, so I'd like to try a larger size."),
        phrase("early", .english, "Daily life", .a1, "I got up early today."),
        phrase("evening", .english, "Daily life", .a1, "After work, I picked up groceries and made dinner at home."),
        phrase("weekend", .english, "Daily life", .a2, "On weekends, I like to go for a long walk before breakfast because the streets are quiet and the air is cooler."),
        phrase("agree", .english, "Opinions", .a1, "That sounds good to me."),
        phrase("reason", .english, "Opinions", .a2, "I prefer taking the train because I can read on the way."),
        phrase("different-opinion", .english, "Opinions", .a2, "I see why that option is cheaper, but I'd rather spend a little more if it means we can get there sooner.")
    ]

    private static let spanish: [SpeakingPrompt] = [
        phrase("greet", .spanish, "Introductions", .a1, "Hola, mucho gusto."),
        phrase("nearby", .spanish, "Introductions", .a1, "Me llamo Ana y vivo cerca de aquí."),
        phrase("neighborhood", .spanish, "Introductions", .a2, "Me mudé a esta colonia hace poco y todavía estoy buscando un lugar tranquilo para tomar café los fines de semana."),
        phrase("coffee", .spanish, "Coffee shop", .a1, "Un café, por favor."),
        phrase("order", .spanish, "Coffee shop", .a1, "¿Me da un café con leche para llevar?"),
        phrase("recommend-menu", .spanish, "Coffee shop", .a2, "Es la primera vez que vengo a este café, así que me gustaría saber qué me recomienda para desayunar."),
        phrase("station", .spanish, "Directions", .a1, "¿Dónde está la estación?"),
        phrase("corner", .spanish, "Directions", .a1, "Sigue derecho dos cuadras y da vuelta a la izquierda."),
        phrase("park", .spanish, "Directions", .a2, "Cuando llegues al parque, cruza la calle y busca la biblioteca que está junto a la entrada principal."),
        phrase("seat", .spanish, "Classmates", .a1, "¿Está ocupado este lugar?"),
        phrase("notes", .spanish, "Classmates", .a2, "¿Me prestas tus apuntes de la clase de ayer?"),
        phrase("class", .spanish, "Classmates", .a2, "Llegué tarde porque el autobús se tardó más de lo normal y no alcancé a escuchar las instrucciones del trabajo."),
        phrase("help", .spanish, "Asking for help", .a1, "¿Me puede ayudar, por favor?"),
        phrase("repeat", .spanish, "Asking for help", .a1, "Perdón, no entendí la última parte. ¿Lo puede repetir?"),
        phrase("gate", .spanish, "Travel", .a1, "¿A qué hora empieza el abordaje?"),
        phrase("connection", .spanish, "Travel", .a2, "Mi vuelo llegó tarde y necesito saber cómo llegar a la otra terminal antes de que cierren la puerta."),
        phrase("appointment", .spanish, "Appointments", .a1, "¿Tiene alguna cita disponible para el viernes?"),
        phrase("daily", .spanish, "Daily life", .a1, "Hoy salí temprano del trabajo y pasé al mercado."),
        phrase("agree", .spanish, "Opinions", .a1, "A mí me parece bien."),
        phrase("opinion", .spanish, "Opinions", .a2, "Entiendo que el autobús cuesta menos, pero prefiero tomar el tren si así podemos llegar con tiempo para comer.")
    ]

    private static let pronunciation: [SpeakingPrompt] = [
        sound("r", topic: "American R", promptID: "en-r", text: "Red, road, right.",
              tip: "Raise or bunch your tongue without closing the airflow. Either tongue shape can work. Keep the tip from tapping the roof of your mouth.",
              words: ["red", "road", "right", "around"], challenge: "Say the three words slowly, then read them in one smooth breath."),
        sound("th", topic: "Voiced and voiceless TH", promptID: "en-th", text: "Think about this.",
              tip: "Rest the tongue tip lightly between the teeth and let air pass. Feel your throat vibrate in ‘this’ but not in ‘think.’",
              words: ["think", "thin", "this", "then"], challenge: "Alternate ‘thin’ and ‘then,’ then repeat the sentence without pausing."),
        sound("vowels", topic: "Vowel contrasts", promptID: "en-vowels", text: "Sit down in this seat.",
              tip: "For ‘seat,’ lift the tongue a little higher and farther forward than for ‘sit.’ Listen for vowel quality as well as length.",
              words: ["sit", "seat", "ship", "sheep"], challenge: "Compare the first and last stressed words in the sentence."),
        sound("word-stress", topic: "Word stress", promptID: "en-stress", text: "I need a record. Please record it.",
              tip: "A stressed syllable is more prominent. The noun ‘record’ stresses the first syllable. The verb stresses the second.",
              words: ["record", "present", "invite"], challenge: "Repeat the sentence and move the stress from the noun to the verb."),
        sound("sentence-stress", topic: "Sentence stress", text: "I asked for a small coffee, not a large one.",
              tip: "Give contrasting information more prominence. Here, ‘small’ and ‘large’ are the important words.",
              words: ["small", "large", "not"], challenge: "Emphasize ‘small’ and ‘large’ while keeping the surrounding words easy to hear."),
        sound("connected", topic: "Connected speech", text: "What do you want to do after class?",
              tip: "In casual speech, short function words often flow together. Start with a clear version and gradually bring the words closer together.",
              words: ["what", "you", "after"], challenge: "Say the question once with clear spacing, then again as one continuous thought."),
        sound("linking", topic: "Linking", text: "Pick it up and bring it inside.",
              tip: "Let the last consonant in ‘pick’ flow into the first vowel of ‘it.’ Keep both words intelligible.",
              words: ["pick", "it", "up"], challenge: "Practice ‘pick it up’ as one group, then add the rest of the sentence."),
        sound("schwa", topic: "Reduced vowels and schwa", text: "We can meet at about seven.",
              tip: "In many unstressed syllables, the tongue and jaw relax toward a neutral vowel, as in the first syllable of ‘about.’",
              words: ["about", "again", "away"], challenge: "Say ‘about’ with a light first syllable, then emphasize ‘meet’ and ‘seven.’"),
        sound("rhythm", topic: "Natural rhythm", promptID: "en-rhythm", text: "I can meet you at the station.",
              tip: "Try keeping ‘meet’ and ‘station’ prominent while the shorter words take less time. The timing can vary naturally.",
              words: ["meet", "station"], challenge: "Tap on ‘meet’ and the first syllable of ‘station’ as you say the whole sentence."),
        sound("intonation", topic: "Intonation", text: "Are you coming with us? I can meet you outside.",
              tip: "An inviting yes-or-no question often rises. A complete statement often falls. Use the pitch movement that fits what you mean.",
              words: ["coming", "outside"], challenge: "Try a gentle rise on the question and a fall on the final statement.")
    ]

    private static let challenges: [SpeakingPrompt] = [
        challenge("intro", topic: "Introduce yourself", missionID: "intro",
                  text: "Hi, I'm Sam. I just moved here from Toronto, and I love walking around the neighborhood.",
                  objective: "Give your name, say where you’re from, and share one detail.", preparation: "Prepare a name, place, and interest. For a personal reply, compare by ear."),
        challenge("interview", topic: "Answer an interview question", missionID: "interview",
                  text: "I worked on a small team. When we had a problem, I kept everyone informed and helped us find a solution.",
                  objective: "Explain your contribution with one concrete example.", preparation: "Name a situation, what you did, and what changed."),
        challenge("classmates", topic: "Talk with classmates", missionID: "campus",
                  text: "I'm in your history class. Would you like to compare notes after the lecture?",
                  objective: "Introduce a shared connection and suggest an activity.", preparation: "Use ‘Would you like to’ to make an invitation."),
        challenge("help", topic: "Ask for help",
                  text: "Excuse me, I can't find the library entrance. Could you point me in the right direction?",
                  objective: "Explain your problem and ask for specific help.", preparation: "Open politely, describe the problem, and make one clear request."),
        challenge("food", topic: "Order food", missionID: "coffee",
                  text: "Could I have the soup and a small coffee, please? I'll have them here.",
                  objective: "Place an order and clarify whether it’s for here or to go.", preparation: "Choose a food and a drink. Use ‘Could I have’ to order politely."),
        challenge("appointments", topic: "Make an appointment",
                  text: "I'd like to make an appointment for Friday afternoon. Do you have anything after two?",
                  objective: "Give a preferred day and ask about a time.", preparation: "Choose a day and a time range before you speak."),
        challenge("day", topic: "Describe your day",
                  text: "I finished work early, picked up some groceries, and made dinner with my sister.",
                  objective: "Connect three events in past tense.", preparation: "Pick three events and put them in the order they happened."),
        challenge("opinion", topic: "Explain an opinion",
                  text: "I'd rather take the train because it's more comfortable, even though the bus costs less.",
                  objective: "State a preference, give a reason, and acknowledge another option.", preparation: "Try ‘I’d rather,’ ‘because,’ and ‘even though’ to connect your ideas.")
    ]
}

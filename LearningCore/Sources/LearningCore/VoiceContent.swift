public struct VoicePrompt: Identifiable, Equatable {
    public let id: String
    public let topic: String
    public let text: String
    public let tip: String
}

public struct VoiceScenario: Identifiable, Equatable {
    public let id: String
    public let title: String
    public let prompt: String
    public let cue: String
}

extension Language {
    public var voiceLocale: String? {
        switch self {
        case .english: "en-US"
        case .spanish: "es-MX"
        default: nil
        }
    }

    public var pronunciationPrompts: [VoicePrompt] {
        switch self {
        case .english: [
            .init(id: "en-r", topic: "American R", text: "Red, road, right.",
                  tip: "For /ɹ/, raise the tongue without closing the airflow. You may raise the tip or bunch the tongue body. Compare red / led, road / load, and right / light. For /l/, the tongue tip typically touches just behind the upper teeth."),
            .init(id: "en-th", topic: "TH sounds", text: "Think about this.",
                  tip: "Place the tongue tip lightly between the teeth. Let air pass for /θ/ in think. Add voice for /ð/ in this."),
            .init(id: "en-vowels", topic: "Vowels", text: "Sit down in this seat.",
                  tip: "Compare /ɪ/ in sit and /i/ in seat. The tongue is higher and farther forward for /i/."),
            .init(id: "en-stress", topic: "Word stress", text: "I need a record. Please record it.",
                  tip: "Emphasize the first syllable for the noun record and the second for the verb record."),
            .init(id: "en-rhythm", topic: "Rhythm", text: "I can meet you at the station.",
                  tip: "Give meet and station more time and emphasis. Let the smaller words flow between them."),
            .init(id: "en-w", topic: "Rounded W", text: "We walked west after work.",
                  tip: "Round your lips for w, then open quickly into the next vowel without touching your upper teeth to your lower lip.")
        ]
        case .spanish: [
            .init(id: "es-vowels", topic: "Steady vowels", text: "Hola, mucho gusto.",
                  tip: "Keep each vowel steady through the syllable. The h in hola is silent."),
            .init(id: "es-r", topic: "Tap and trill", text: "Pero, perro.",
                  tip: "Try one quick tongue tap for pero and repeated tongue vibrations for perro."),
            .init(id: "es-stress", topic: "Word stress", text: "Un café, por favor.",
                  tip: "Emphasize the final syllable of café and favor."),
            .init(id: "es-ny", topic: "Ñ and N", text: "Mi niña cumple años mañana.",
                  tip: "For ñ, raise the middle of your tongue toward the hard palate and let air flow through your nose. For n, place the tip near the ridge behind your upper teeth."),
            .init(id: "es-rhythm", topic: "Sentence rhythm", text: "Nos vemos mañana en la estación.",
                  tip: "Keep the unstressed vowels clear. Give the final syllable of estación the strongest beat.")
        ]
        default: []
        }
    }

    public var voiceScenarios: [VoiceScenario] {
        switch self {
        case .english: [
            .init(id: "intro", title: "Introductions", prompt: "Hi! What’s your name, and where are you from?",
                  cue: "Introduce yourself in one or two sentences."),
            .init(id: "cafe", title: "At a café", prompt: "Good morning. What would you like to order?",
                  cue: "Order a drink and say whether it’s for here or to go."),
            .init(id: "directions", title: "Asking for directions", prompt: "Hello. Can I help you find something?",
                  cue: "Ask how to get to a place nearby."),
            .init(id: "interview", title: "Job interview", prompt: "Which part of your previous work prepared you for this role?", cue: "Talk about your experience or give an example."),
            .init(id: "university", title: "At university", prompt: "Hi! Are you here for the lecture or to meet your study group?", cue: "Say what brought you to campus."),
            .init(id: "shopping", title: "Shopping", prompt: "Hi! Can I help you find anything?", cue: "Ask for another size or check the price."),
            .init(id: "travel", title: "Traveling", prompt: "Good afternoon. How can I help you with your trip?", cue: "Ask about your train or your luggage."),
            .init(id: "social", title: "Making plans", prompt: "Are you free this weekend?", cue: "Suggest an activity or offer another day.")
        ]
        case .spanish: [
            .init(id: "intro", title: "Introductions", prompt: "¡Hola! ¿Cómo te llamas y de dónde eres?",
                  cue: "Introduce yourself and say where you’re from."),
            .init(id: "cafe", title: "At a café", prompt: "Buenos días. ¿Qué desea tomar?",
                  cue: "Order a drink politely."),
            .init(id: "directions", title: "Asking for directions", prompt: "Hola, ¿buscas algún lugar?",
                  cue: "Ask where the nearest station is."),
            .init(id: "interview", title: "Job interview", prompt: "¿Qué experiencia le ha ayudado a prepararse para este puesto?", cue: "Talk about working with customers or on a team."),
            .init(id: "university", title: "At university", prompt: "¡Hola! ¿Vienes a clase o quedaste de reunirte con tu grupo de estudio?", cue: "Say why you are on campus."),
            .init(id: "shopping", title: "Shopping", prompt: "¡Hola! ¿Le puedo ayudar a encontrar algo?", cue: "Ask about size or price."),
            .init(id: "travel", title: "Traveling", prompt: "Buenas tardes. ¿En qué le puedo ayudar con su viaje?", cue: "Ask about the train or luggage."),
            .init(id: "social", title: "Making plans", prompt: "¿Tienes tiempo este fin de semana?", cue: "Suggest Saturday or offer Sunday.")
        ]
        default: []
        }
    }
}


public struct ScriptedChoice: Identifiable, Sendable {
    public let text: String
    public let reply: String
    public var id: String { text }
}

extension Language {
    func scriptedChoices(for scenario: String) -> [ScriptedChoice] {
        switch (self, scenario) {
        case (.english, "intro"):
            [.init(text: "I’m from Mexico.", reply: "What part of Mexico are you from?"),
             .init(text: "I’m from Canada.", reply: "What part of Canada are you from?")]
        case (.english, "cafe"):
            [.init(text: "I’d like a coffee.", reply: "Would you like milk in your coffee?"),
             .init(text: "I’d like a tea.", reply: "We have black and green tea. Which would you prefer?")]
        case (.english, "directions"):
            [.init(text: "I’m looking for the station.", reply: "The station is two blocks east. Are you walking?"),
             .init(text: "I’m looking for the library.", reply: "The library is next to the park. Can you see the park from here?")]
        case (.english, "interview"):
            [.init(text: "I worked with customers.", reply: "Can you tell me about a time you helped a customer?"),
             .init(text: "I worked on a team.", reply: "What was your role on the team?")]
        case (.english, "university"):
            [.init(text: "I’m here for the lecture.", reply: "It starts in ten minutes in room 204. Do you know where that is?"),
             .init(text: "I’m meeting my study group.", reply: "The library has quiet rooms. How many people are in your group?")]
        case (.english, "shopping"):
            [.init(text: "Do you have this in a smaller size?", reply: "Yes, I can check the stockroom. What size do you need?"),
             .init(text: "How much does this cost?", reply: "It’s twenty dollars. Would you like to try it on?")]
        case (.english, "travel"):
            [.init(text: "Where does my train leave from?", reply: "It leaves from platform six. What time is your train?"),
             .init(text: "Where can I leave my luggage?", reply: "There are lockers near the entrance. How many bags do you have?")]
        case (.english, "social"):
            [.init(text: "Let’s get coffee on Saturday.", reply: "Sounds good. What time works for you?"),
             .init(text: "I’m only free on Sunday.", reply: "Sunday works for me. Would you like to go for a walk?")]
        case (.spanish, "intro"):
            [.init(text: "Soy de México.", reply: "¿De qué parte de México eres?"),
             .init(text: "Soy de Canadá.", reply: "¿De qué parte de Canadá eres?")]
        case (.spanish, "cafe"):
            [.init(text: "Quisiera un café.", reply: "¿Le pongo leche al café?"),
             .init(text: "Quisiera un té.", reply: "Tenemos té negro y té verde. ¿Cuál prefiere?")]
        case (.spanish, "directions"):
            [.init(text: "Busco la estación.", reply: "La estación queda a dos cuadras hacia el este. ¿Vas a pie?"),
             .init(text: "Busco la biblioteca.", reply: "La biblioteca está junto al parque. ¿Ves el parque desde aquí?")]
        case (.spanish, "interview"):
            [.init(text: "Trabajé en atención al cliente.", reply: "¿Me cuenta de alguna vez que ayudó a un cliente?"),
             .init(text: "Trabajé en equipo.", reply: "¿Cuál era su función en el equipo?")]
        case (.spanish, "university"):
            [.init(text: "Vengo a la clase.", reply: "Empieza en diez minutos en el salón 204. ¿Sabes dónde está?"),
             .init(text: "Vengo a estudiar con mi grupo.", reply: "Hay salas de estudio en la biblioteca. ¿Cuántas personas son?")]
        case (.spanish, "shopping"):
            [.init(text: "¿Tiene una talla más pequeña?", reply: "Voy a revisar. ¿Qué talla busca?"),
             .init(text: "¿Cuánto cuesta esto?", reply: "Cuesta doscientos pesos. ¿Se lo quiere probar?")]
        case (.spanish, "travel"):
            [.init(text: "¿De dónde sale mi tren?", reply: "Sale del andén seis. ¿A qué hora sale su tren?"),
             .init(text: "¿Dónde puedo dejar mi equipaje?", reply: "Hay casilleros cerca de la entrada. ¿Cuántas maletas trae?")]
        case (.spanish, "social"):
            [.init(text: "Vamos por un café el sábado.", reply: "¡Va! ¿A qué hora te queda bien?"),
             .init(text: "Solo puedo el domingo.", reply: "El domingo me queda bien. ¿Quieres salir a caminar?")]
        default: []
        }
    }
}

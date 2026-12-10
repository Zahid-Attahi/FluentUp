public enum MissionCatalog {
    public static func missions(for language: Language) -> [Mission] {
        switch language {
        case .english: english
        case .spanish: spanish
        default: []
        }
    }

    public static func suggested(for level: Level, from missions: [Mission]) -> Mission? {
        let levels = Level.allCases
        let limit = levels.firstIndex(of: level) ?? 0
        let available = missions.filter { (levels.firstIndex(of: $0.level) ?? 0) <= limit }
        return available.first { $0.level == level } ?? available.first
    }

    private static func mission(_ slug: String, _ language: Language, _ title: String, _ symbol: String, _ level: Level,
                                objective: String, introduction: String, character: String,
                                vocabulary: [(String, String)], opening: String, routes: [Mission.Route],
                                openingMistake: String, correction: String, challenge: Mission.Turn) -> Mission {
        let choices = routes.enumerated().map { index, route in
            Mission.Route(response: Mission.Option(id: "route-\(index)", text: route.response.text,
                                                  explanation: route.response.explanation, accepts: true),
                          followUp: route.followUp)
        }
        return Mission(slug: slug, language: language, title: title, symbol: symbol, level: level,
                       objective: objective, introduction: introduction,
                       vocabulary: vocabulary.map { .init(term: $0.0, meaning: $0.1) }, character: character,
                       opening: opening, routes: choices,
                       openerCorrection: .init(id: "opening-retry", text: openingMistake, explanation: correction, accepts: false),
                       challenge: challenge)
    }

    private static func route(_ response: String, responseWhy: String, prompt: String, answer: String, why: String,
                              mistake: String, correction: String) -> Mission.Route {
        .init(response: .init(id: "", text: response, explanation: responseWhy, accepts: true),
              followUp: turn(prompt, answer: answer, why: why, mistake: mistake, correction: correction))
    }

    private static func turn(_ prompt: String, answer: String, why: String,
                             mistake: String, correction: String) -> Mission.Turn {
        .init(prompt: prompt, options: [.init(id: "continue", text: answer, explanation: why, accepts: true),
                                       .init(id: "retry", text: mistake, explanation: correction, accepts: false)])
    }

    private static let english: [Mission] = [
        mission("coffee", .english, "Coffee shop", "cup.and.saucer", .a1,
                objective: "Order a drink and confirm how you want it.",
                introduction: "The barista is ready to take your order.", character: "Barista",
                vocabulary: [("to go", "to take away"), ("with milk", "with milk added")],
                opening: "What can I get for you?", routes: [
                route("I'd like a coffee, please.", responseWhy: "“I’d like” is a polite way to order.",
                      prompt: "Would you like milk in your coffee?",
                      answer: "Black, please.", why: "Black describes coffee without milk.",
                      mistake: "No, I am milk.", correction: "Say “Black, please” to decline milk."),
                route("Could I have a tea, please?", responseWhy: "“Could I have” makes a polite request.",
                      prompt: "Of course. Black tea or green tea?",
                      answer: "Green tea, please.", why: "Name the variety you want, followed by “please.”",
                      mistake: "I have green.", correction: "“Green tea, please” answers the question directly.")
                ], openingMistake: "Give me a drink.", correction: "“I'd like” and “Could I have” make polite, specific orders.",
                challenge: turn("The barista asks whether you'll drink it here. You're leaving. What do you say?", answer: "To go, please.",
                                why: "“To go” tells the barista to pack it for you.",
                                mistake: "For here, please.", correction: "“For here” means you are staying. Say “To go, please.”")),
        mission("intro", .english, "Introducing yourself", "hand.wave", .a1,
                objective: "Introduce yourself and keep a first conversation going.",
                introduction: "You meet someone at a community event.", character: "Alex",
                vocabulary: [("nice to meet you", "a friendly greeting for a first meeting"), ("from", "indicates origin")],
                opening: "Hi! I’m Alex. What’s your name?", routes: [
                route("I'm Sam. Nice to meet you.", responseWhy: "“I’m” is the natural contraction of “I am.”",
                      prompt: "Nice to meet you too. Where are you from?",
                      answer: "I'm from Toronto.", why: "Use “I'm from” before a place.",
                      mistake: "I from Toronto.", correction: "Add the verb “am”: “I'm from Toronto.”"),
                route("My name's Sam. How about you?", responseWhy: "“How about you?” returns the question to the other person.",
                      prompt: "I'm Alex. Do you live nearby?",
                      answer: "Yes, I live nearby.", why: "Use the present simple for where you live.",
                      mistake: "Yes, I am live nearby.", correction: "Use “I live” on its own.")
                ], openingMistake: "My name are Sam.", correction: "“Name” is singular, so say “My name is Sam” or “My name's Sam.”",
                challenge: turn("Alex is about to leave. Close the conversation warmly.", answer: "It was nice meeting you.",
                                why: "“Nice meeting you” works as a farewell after a first meeting.",
                                mistake: "Where you from?", correction: "That does not close the conversation. Say “It was nice meeting you.”")),
        mission("interview", .english, "First job interview", "briefcase", .a2,
                objective: "Describe relevant experience and ask about the role.",
                introduction: "You’re interviewing for an entry-level role.", character: "Interviewer",
                vocabulary: [("team", "people working together"), ("feedback", "comments to help someone improve")],
                opening: "Tell me about your previous experience.", routes: [
                route("I worked with customers.", responseWhy: "“Worked with” describes who you helped at a previous job.",
                      prompt: "How did you handle a difficult request?",
                      answer: "I listened and offered a solution.", why: "Use past tense to describe actions in a specific example.",
                      mistake: "I listen yesterday.", correction: "Use past forms: “I listened and offered a solution.”"),
                route("I worked on a small team.", responseWhy: "“On a team” describes how you worked.",
                      prompt: "What was your role on the team?",
                      answer: "I helped the team stay organized.", why: "“Helped” describes a contribution in the past.",
                      mistake: "I am help the team.", correction: "Say “I helped the team stay organized.”")
                ], openingMistake: "I work yesterday with team.", correction: "“Yesterday” calls for the past tense, and “a team” needs an article.",
                challenge: turn("The interviewer asks whether you have a question. Ask about training.", answer: "What training is available for new employees?",
                                why: "“What training is available” is a clear, polite question.",
                                mistake: "You training me?", correction: "Ask “What training is available for new employees?”")),
        mission("campus", .english, "Classmates at university", "graduationcap", .a2,
                objective: "Join a campus conversation and arrange a study session.",
                introduction: "A classmate greets you before class.", character: "Classmate",
                vocabulary: [("lecture", "a class led by a speaker"), ("study group", "classmates who study together")],
                opening: "Are you here for the lecture or to meet your study group?", routes: [
                route("I'm here for the lecture.", responseWhy: "“Here for” gives the reason you came.",
                      prompt: "Do you know which room it's in?",
                      answer: "It's in room 204.", why: "Use “in” for a room.",
                      mistake: "It's on room 204.", correction: "Say “in room 204.”"),
                route("I'm meeting my study group.", responseWhy: "“I’m meeting” can refer to a plan you already made.",
                      prompt: "Where are you meeting?",
                      answer: "We're meeting in the library.", why: "The present continuous can describe a planned arrangement.",
                      mistake: "We meeting library.", correction: "Say “We're meeting in the library.”")
                ], openingMistake: "I here lecture.", correction: "Use “I'm here for the lecture” to give your reason.",
                challenge: turn("Suggest a time and check whether it works for your classmate.", answer: "Could we meet after class?",
                                why: "“Could we” makes a collaborative suggestion.",
                                mistake: "You meet after class.", correction: "This sounds like an instruction. Say “Could we meet after class?”")),
        mission("shopping", .english, "Shopping at a store", "bag", .a1,
                objective: "Ask about a size or price and decide what to do next.",
                introduction: "You’ve found a shirt you like.", character: "Store assistant",
                vocabulary: [("size", "how big an item is"), ("try on", "put clothing on to see if it fits")],
                opening: "Can I help you with that shirt?", routes: [
                route("Do you have this in a smaller size?", responseWhy: "“Do you have” politely asks what is available.",
                      prompt: "Yes, we have a small. Would you like to try it on?",
                      answer: "Yes, please. Where are the fitting rooms?", why: "Ask “Where are” for plural “fitting rooms.”",
                      mistake: "Where is the fitting rooms?", correction: "Use “are” with plural “rooms.”"),
                route("How much does this cost?", responseWhy: "Use “does” with the base verb “cost.”",
                      prompt: "It's twenty dollars. Would you like to buy it?",
                      answer: "I'll think about it, thanks.", why: "“I'll think about it” is a polite way to postpone the decision.",
                      mistake: "I thinking it.", correction: "Say “I'll think about it, thanks.”")
                ], openingMistake: "How many does this cost?", correction: "Use “how much” for an amount of money.",
                challenge: turn("The shirt fits and you want to buy it.", answer: "I'll take it, please.",
                                why: "“I'll take it” tells the assistant you’ve decided to buy it.",
                                mistake: "I'll try it on again, please.", correction: "If you’re ready to buy, say “I'll take it, please.”")),
        mission("directions", .english, "Asking for directions", "signpost.right", .a1,
                objective: "Ask for a place and confirm a landmark.",
                introduction: "You’re downtown and stop to ask for help.", character: "Passerby",
                vocabulary: [("block", "the distance between two streets"), ("across from", "on the opposite side")],
                opening: "Hello! Which place are you looking for?", routes: [
                route("I'm looking for the train station.", responseWhy: "“Looking for” tells the listener the place you need to find.",
                      prompt: "Walk straight for two blocks. It's on your left.",
                      answer: "So it's on the left after two blocks?", why: "Repeating the instruction helps confirm the distance and side.",
                      mistake: "So it's on the right after two blocks?", correction: "The speaker said left. Confirm “on the left.”"),
                route("I'm looking for the library.", responseWhy: "“Looking for” tells the listener the place you need to find.",
                      prompt: "It's across from the park. Can you see the park?",
                      answer: "Yes, I can see it.", why: "Use “can” to say you’re able to see the landmark.",
                      mistake: "Yes, I see can it.", correction: "Put “can” before the verb: “I can see it.”")
                ], openingMistake: "I look train station.", correction: "Use “I'm looking for” followed by the place.",
                challenge: turn("You missed the last instruction. Ask the speaker to repeat it.", answer: "Could you say that again, please?",
                                why: "“Could you” is a polite request.",
                                mistake: "Say again now.", correction: "Use “Could you say that again, please?” for a polite request.")),
        mission("airport", .english, "At the airport", "airplane", .a2,
                objective: "Ask for airport help and confirm what to do before boarding.",
                introduction: "You’re at the airport information desk.", character: "Airport agent",
                vocabulary: [("gate", "where passengers board"), ("carry-on", "a bag taken into the cabin")],
                opening: "How can I help with your flight?", routes: [
                route("Where is the gate for my flight?", responseWhy: "“For my flight” identifies which gate you need.",
                      prompt: "It's gate 12. Follow the signs for Terminal B.",
                      answer: "So I should go to Terminal B, gate 12?", why: "“Should” helps confirm the action you need to take.",
                      mistake: "Do I go Terminal A?", correction: "The agent said Terminal B. Confirm Terminal B and gate 12."),
                route("Can I take this bag on board?", responseWhy: "“Can I” asks for permission.",
                      prompt: "Yes, if it fits under the seat. How big is it?",
                      answer: "It's small enough to fit under the seat.", why: "“Enough” follows the adjective “small.”",
                      mistake: "It's enough small.", correction: "Say “small enough,” with “enough” after the adjective.")
                ], openingMistake: "Where my flight go?", correction: "Use a question with an auxiliary. Ask “Where is the gate for my flight?”",
                challenge: turn("You need to know when boarding begins. Ask the agent.", answer: "What time does boarding start?",
                                why: "Use “does” with the base verb “start.”",
                                mistake: "What time does boarding starts?", correction: "After “does,” use “start,” without an s.")),
        mission("friends", .english, "Making new friends", "person.2", .a2,
                objective: "Make plans and confirm the details.",
                introduction: "You’re getting to know someone in your neighborhood.", character: "Jamie",
                vocabulary: [("free", "available"), ("works for me", "that plan suits me")],
                opening: "Are you free this weekend?", routes: [
                route("Let's get coffee on Saturday.", responseWhy: "“Let’s” suggests doing something together.",
                      prompt: "Great idea. Does ten o'clock work for you?",
                      answer: "Yes, ten works for me.", why: "“Works for me” is a natural way to accept a time.",
                      mistake: "Yes, ten work for me.", correction: "“Ten” refers to one time, so say “works.”"),
                route("I'm only free on Sunday.", responseWhy: "“Only” limits the days you’re available.",
                      prompt: "Sunday works. Would you like to go for a walk?",
                      answer: "I'd love to. Where should we meet?", why: "“I'd love to” accepts the invitation warmly.",
                      mistake: "I love. Where we meet?", correction: "Say “I'd love to. Where should we meet?”")
                ], openingMistake: "I free maybe weekend.", correction: "Add the verb “am”: “I'm free this weekend.”",
                challenge: turn("Confirm that you’ll see Jamie at the agreed time.", answer: "Sounds good. See you then!",
                                why: "“See you then” refers to an agreed time.",
                                mistake: "See you yesterday.", correction: "“Yesterday” is in the past. Say “See you then.”"))
    ]

    private static let spanish: [Mission] = [
        mission("coffee", .spanish, "Coffee shop", "cup.and.saucer", .a1,
                objective: "Order a drink and say if it’s to go.",
                introduction: "The barista is taking your order at a café in Mexico.", character: "Barista",
                vocabulary: [("para llevar", "to go"), ("leche", "milk")],
                opening: "Buenos días. ¿Qué le sirvo?", routes: [
                route("Quisiera un café, por favor.", responseWhy: "“Quisiera” makes an order courteous.",
                      prompt: "Claro. ¿Con leche o sin leche?",
                      answer: "Sin leche, por favor.", why: "“Sin” means without. It answers the question directly.",
                      mistake: "No soy leche.", correction: "Say “Sin leche, por favor” to order coffee without milk."),
                route("¿Me da un té, por favor?", responseWhy: "“¿Me da…?” is a polite way to order in Mexico.",
                      prompt: "Sí. ¿Prefiere té negro o verde?",
                      answer: "Té verde, por favor.", why: "“Verde” follows the noun “té.”",
                      mistake: "Soy verde.", correction: "Order “Té verde, por favor,” using the name of the drink.")
                ], openingMistake: "Dame una bebida.", correction: "In this setting, “Quisiera…” or “¿Me da…?” makes a polite, specific order.",
                challenge: turn("You’re leaving with the drink. Tell the barista.", answer: "Para llevar, por favor.",
                                why: "“Para llevar” means the order should be packed to go.",
                                mistake: "Para aquí, por favor.", correction: "“Para aquí” means you’ll stay. Say “Para llevar, por favor.”")),
        mission("intro", .spanish, "Introducing yourself", "hand.wave", .a1,
                objective: "Give your name and ask a friendly follow-up.",
                introduction: "You meet someone at a community event.", character: "Alex",
                vocabulary: [("mucho gusto", "nice to meet you"), ("de", "from, when talking about origin")],
                opening: "¡Hola! Me llamo Alex. ¿Cómo te llamas?", routes: [
                route("Me llamo Sam. Mucho gusto.", responseWhy: "“Me llamo” introduces your name.",
                      prompt: "Igualmente. ¿De dónde eres?",
                      answer: "Soy de Toronto.", why: "Use “ser de” to say where you’re from.",
                      mistake: "Estoy de Toronto.", correction: "Say “Soy de Toronto” for origin."),
                route("Soy Sam. ¿Vives por aquí?", responseWhy: "“¿Vives por aquí?” is an informal question about where someone lives.",
                      prompt: "Sí, vivo cerca del parque. ¿Y tú?",
                      answer: "Yo también vivo cerca.", why: "“También” means “also.”",
                      mistake: "Vivo tampoco cerca.", correction: "Use “también” to agree with a positive statement.")
                ], openingMistake: "Me llama Sam.", correction: "For your own name, say “Me llamo Sam.”",
                challenge: turn("Alex is leaving. Say goodbye warmly.", answer: "Mucho gusto. ¡Hasta luego!",
                                why: "“Hasta luego” is a friendly way to say goodbye.",
                                mistake: "¿De dónde eres?", correction: "That starts a new topic. Say “¡Hasta luego!”")),
        mission("interview", .spanish, "First job interview", "briefcase", .a2,
                objective: "Describe work experience and ask about training.",
                introduction: "You’re at an interview for a first job.", character: "Interviewer",
                vocabulary: [("equipo", "team"), ("capacitación", "training")],
                opening: "¿Qué experiencia tiene?", routes: [
                route("Trabajé en atención al cliente.", responseWhy: "“Trabajé” describes a completed past job.",
                      prompt: "¿Cómo resolvió un problema con un cliente?",
                      answer: "Escuché al cliente y busqué una solución.", why: "“Escuché” and “busqué” describe finished past actions.",
                      mistake: "Escucho ayer.", correction: "For a completed action yesterday, use “escuché.”"),
                route("Trabajé en un equipo pequeño.", responseWhy: "Use “en un equipo” to describe working on a team.",
                      prompt: "¿Qué hacía en el equipo?",
                      answer: "Ayudaba a organizar las tareas.", why: "“Ayudaba” describes a repeated past responsibility.",
                      mistake: "Ayudo ayer siempre.", correction: "Say “Ayudaba a organizar las tareas” for an ongoing past role.")
                ], openingMistake: "Trabajo ayer en equipo.", correction: "Use the past tense for yesterday, as in “Ayer trabajé en equipo.”",
                challenge: turn("Ask whether the company offers training to new hires.", answer: "¿Ofrecen capacitación para el personal nuevo?",
                                why: "“Ofrecen” asks what the company provides.",
                                mistake: "¿Capacitación tú?", correction: "Ask “¿Ofrecen capacitación para el personal nuevo?”")),
        mission("campus", .spanish, "Classmates at university", "graduationcap", .a2,
                objective: "Find your class and arrange where to meet.",
                introduction: "You run into a classmate on campus.", character: "Classmate",
                vocabulary: [("salón", "classroom"), ("biblioteca", "library")],
                opening: "¡Hola! ¿Vienes a clase o vas a estudiar con tu grupo?", routes: [
                route("Vengo a clase.", responseWhy: "“Vengo a” gives your reason for coming.",
                      prompt: "¿Sabes en qué salón es?",
                      answer: "Es en el salón 204.", why: "For an event location, “Es en…” is natural.",
                      mistake: "Está en salón 204 la clase.", correction: "“Es en el salón 204” gives the location and includes “el.”"),
                route("Voy a estudiar con mi grupo.", responseWhy: "“Voy a estudiar” expresses a plan.",
                      prompt: "¿Dónde van a estudiar?",
                      answer: "Vamos a estudiar en la biblioteca.", why: "“Vamos a” introduces a plan; “en” gives the location.",
                      mistake: "Vamos estudiar biblioteca.", correction: "Say “Vamos a estudiar en la biblioteca,” with “a” and “en.”")
                ], openingMistake: "Voy estudio clase.", correction: "Use “Vengo a clase” for coming to class, or “Voy a estudiar” for your plan.",
                challenge: turn("Suggest meeting after class.", answer: "¿Nos vemos después de clase?",
                                why: "“Nos vemos” is a natural way to suggest meeting.",
                                mistake: "Tú ver después clase.", correction: "Say “¿Nos vemos después de clase?”")),
        mission("shopping", .spanish, "Shopping at a store", "bag", .a1,
                objective: "Ask for a size or price and make a purchase.",
                introduction: "You’re looking at a shirt in a clothing store.", character: "Store assistant",
                vocabulary: [("talla", "clothing size"), ("probador", "fitting room")],
                opening: "Hola. ¿Le ayudo con esa camisa?", routes: [
                route("¿Tiene una talla más pequeña?", responseWhy: "“¿Tiene…?” is a courteous question in a shop.",
                      prompt: "Sí. ¿Se la quiere probar?",
                      answer: "Sí, ¿dónde están los probadores?", why: "Use “están” with plural “los probadores.”",
                      mistake: "¿Dónde está los probadores?", correction: "Say “¿Dónde están los probadores?” for the plural."),
                route("¿Cuánto cuesta esta camisa?", responseWhy: "“¿Cuánto cuesta…?” asks for the price of one item.",
                      prompt: "Cuesta doscientos pesos. ¿Se la lleva?",
                      answer: "Voy a pensarlo, gracias.", why: "“Voy a pensarlo” means you’ll think about it.",
                      mistake: "Voy pienso eso.", correction: "Use “voy a” followed by an infinitive, as in “Voy a pensarlo.”")
                ], openingMistake: "¿Cuántos cuesta esta camisa?", correction: "Use “cuánto” to ask the cost: “¿Cuánto cuesta?”",
                challenge: turn("The shirt fits and you want to buy it.", answer: "Me la llevo, gracias.",
                                why: "“La” refers back to the feminine noun “camisa.”",
                                mistake: "Me lo llevo, gracias.", correction: "Use “la” for “la camisa”: “Me la llevo.”")),
        mission("directions", .spanish, "Asking for directions", "signpost.right", .a1,
                objective: "Ask where a place is and confirm a landmark.",
                introduction: "You stop to ask for directions downtown.", character: "Passerby",
                vocabulary: [("cuadra", "city block"), ("enfrente de", "across from")],
                opening: "Hola, ¿qué lugar buscas?", routes: [
                route("Busco la estación.", responseWhy: "“Busco” means “I’m looking for” here.",
                      prompt: "Sigue derecho dos cuadras. Está a la izquierda.",
                      answer: "¿A la izquierda después de dos cuadras?", why: "Repeating “a la izquierda” confirms which side.",
                      mistake: "¿A la derecha después de dos cuadras?", correction: "The speaker said left, “a la izquierda.”"),
                route("Busco la biblioteca.", responseWhy: "Use “la” with the feminine noun “biblioteca.”",
                      prompt: "Está enfrente del parque. ¿Ves el parque?",
                      answer: "Sí, lo veo.", why: "“Lo” refers to “el parque.”",
                      mistake: "Sí, la veo.", correction: "Use “lo” for the masculine noun “parque.”")
                ], openingMistake: "Estoy busco estación.", correction: "Use “Busco la estación” or “Estoy buscando la estación.”",
                challenge: turn("Ask the speaker to repeat the last instruction.", answer: "¿Me lo puedes repetir, por favor?",
                                why: "“¿Me lo puedes repetir?” is a friendly request to hear it again.",
                                mistake: "¿Me lo puedes repites?", correction: "After “puedes,” use the infinitive “repetir.”")),
        mission("airport", .spanish, "At the airport", "airplane", .a2,
                objective: "Find your gate and clarify boarding details.",
                introduction: "You’re at the airport information desk.", character: "Airport agent",
                vocabulary: [("puerta", "boarding gate"), ("equipaje de mano", "carry-on luggage")],
                opening: "Buenas tardes. ¿En qué le ayudo?", routes: [
                route("¿Dónde está la puerta de mi vuelo?", responseWhy: "“¿Dónde está…?” asks the location of something specific.",
                      prompt: "Es la puerta doce, en la terminal B.",
                      answer: "Entonces voy a la terminal B, ¿verdad?", why: "“¿Verdad?” asks for confirmation.",
                      mistake: "Entonces voy a la terminal A.", correction: "The agent said terminal B. Repeat “terminal B” to confirm."),
                route("¿Puedo subir con esta maleta?", responseWhy: "“¿Puedo…?” asks permission politely.",
                      prompt: "Sí, si cabe debajo del asiento.",
                      answer: "Es pequeña. Cabe debajo del asiento.", why: "“Cabe” is the third-person form of “caber.”",
                      mistake: "Es pequeña. Caba debajo.", correction: "Use “cabe” to say it fits.")
                ], openingMistake: "¿Dónde mi vuelo salida?", correction: "Use a complete question, such as “¿Dónde está la puerta de mi vuelo?”",
                challenge: turn("Ask what time boarding begins.", answer: "¿A qué hora empieza el abordaje?",
                                why: "“¿A qué hora…?” asks for a time of day.",
                                mistake: "¿Qué hora empieza el abordaje?", correction: "Include “a”: “¿A qué hora empieza el abordaje?”")),
        mission("friends", .spanish, "Making new friends", "person.2", .a2,
                objective: "Suggest a plan and confirm the time or place.",
                introduction: "You’re making weekend plans with a new friend.", character: "Friend",
                vocabulary: [("¿te queda bien?", "does that work for you?"), ("nos vemos", "see you")],
                opening: "¿Tienes tiempo este fin de semana?", routes: [
                route("Vamos por un café el sábado.", responseWhy: "“Vamos por un café” is an informal invitation.",
                      prompt: "¡Va! ¿Te queda bien a las diez?",
                      answer: "Sí, a las diez me queda bien.", why: "Use “a las” with the time “las diez.”",
                      mistake: "Sí, en las diez me queda bien.", correction: "Say “a las diez,” not “en las diez.”"),
                route("Solo puedo el domingo.", responseWhy: "“Solo puedo” gives the day you’re available.",
                      prompt: "El domingo puedo. ¿Quieres salir a caminar?",
                      answer: "Sí, ¿dónde nos vemos?", why: "“¿Dónde nos vemos?” checks the meeting place.",
                      mistake: "Sí, ¿dónde vemos?", correction: "Use “nos” when asking where to meet each other.")
                ], openingMistake: "Soy libre en domingo.", correction: "For availability, say “Solo puedo el domingo” or “Estoy libre el domingo.”",
                challenge: turn("Confirm you’ll see your friend at the agreed time.", answer: "¡Perfecto! Nos vemos entonces.",
                                why: "“Entonces” refers back to the agreed time.",
                                mistake: "Nos vemos ayer.", correction: "“Ayer” means yesterday. Say “Nos vemos entonces.”"))
    ]
}

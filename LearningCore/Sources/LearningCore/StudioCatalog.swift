import Foundation
public enum StudioCatalog {
    public static func scenarios(for language: Language) -> [StudioScenario] {
        switch language {
        case .english: english
        case .spanish: spanish
        default: []
        }
    }

    private static let english = parse(englishSource, language: .english)
    private static let spanish = parse(spanishSource, language: .spanish)

    private static func parse(_ source: String, language: Language) -> [StudioScenario] {
        let lines = source.split(separator: "\n").map(String.init)
        return stride(from: 0, to: lines.count, by: 3).map { index in
            let info = lines[index].components(separatedBy: "|")
            let mission = MissionCatalog.missions(for: language).first { $0.slug == info[5] }
            let vocabulary = info[6].components(separatedBy: ";") + (mission?.vocabulary.map { "\($0.term) — \($0.meaning)" } ?? [])
            let rounds = lines[(index + 1)...(index + 2)].map { line in
                let parts = line.components(separatedBy: "|")
                let intents: [StudioScenario.Intent] = (3...4).map { number in
                    let fields = parts[number].components(separatedBy: ";")
                    return .init(id: "intent-\(number - 3)", sample: fields[0],
                                 patterns: fields[1].components(separatedBy: ","), reply: fields[2])
                }
                let note = parts.count > 5 ? parts[5].components(separatedBy: ";") : []
                let correction: StudioScenario.Correction? = note.count == 4
                    ? .init(original: note[0], improvement: note[1], explanation: note[2], example: note[3])
                    : nil
                return StudioScenario.Round(prompts: Array(parts.prefix(3)), intents: intents, correction: correction)
            }
            return StudioScenario(slug: info[1], language: language, title: info[2], partner: info[3],
                                  icon: info[4], vocabulary: vocabulary, rounds: rounds)
        }
    }

    private static let englishSource = """
en|intro|Introducing yourself|Alex|person.wave.2|intro|nice to meet you;I’m from
Where are you from?|Tell me where you’re from, and what brought you here.|How would you introduce where you’re from to someone you’ve just met?|I’m from Mexico.;from mexico;Nice! My neighbor grew up in Puebla.|I’m from Canada.;from canada;Oh, nice! I’ve always wanted to visit Montréal.|I from Mexico.;I’m from Mexico.;Use “am” with “I” before “from.”;I’m from a small town.
What do you like to do?|What do you enjoy doing in your free time?|Tell me about an interest you could share with someone new.|I like hiking.;like hiking,enjoy hiking;There’s a trail group that meets near here.|I like cooking.;like cooking,enjoy cooking;We swap recipes at the community center on Sundays.
en|friends|Making friends|Jamie|person.2|friends|works for me;free this weekend
Are you free this weekend?|What would you like to do together this weekend?|Suggest a weekend plan that would give us time to talk.|Let’s get coffee.;get coffee,grab coffee;Sounds good. There’s a quiet café near the park.|Let’s go for a walk.;for a walk,take a walk;Great idea. The river path is nice in the morning.
When should we meet?|What time works for you?|Propose a time that would work for you and confirm the plan.|Saturday morning works for me.;saturday morning;Saturday morning it is. See you then!|Sunday afternoon works for me.;sunday afternoon;Perfect. I’ll keep Sunday afternoon free.
en|campus|University conversations|Morgan|graduationcap|campus|lecture;study group
What brings you to campus?|Are you heading to class or meeting someone?|Tell me what you’re here for so I can point you in the right direction.|I’m here for a lecture.;for a lecture,for the lecture;Most lectures today are in the main hall.|I’m meeting my study group.;study group;The library has rooms you can book for a group.
What else do you need?|What could help you prepare for class?|Ask for one practical thing you need before your next class.|Could I borrow your notes?;borrow your notes,share your notes;Of course. I’ll send you my notes after class.|Where is room 204?;where is room,room two oh four,room 204;It’s upstairs, opposite the stairwell.
en|interview|Job interview|Jordan|briefcase|interview|work experience;training
Tell me about your experience.|What part of your experience prepared you for this role?|Give a specific area of experience that would help you in this job.|I worked with customers.;worked with customers,customer service;That could be useful when speaking with clients.|I worked on a small team.;worked on a,worked in a team,small team;We work in small teams here, too.|I work yesterday with team.;I worked on a team yesterday.;Use the past tense with “yesterday” and add an article before “team.”;I worked with a team last summer.
Do you have a question?|What would you like to know about the job?|Ask a question that will help you understand the role before deciding.|What training is available?;what training,offer training;New hires spend their first week with a mentor.|What does a typical day look like?;typical day;It usually starts with a short team meeting, then client work.
en|food|Ordering food|Taylor|fork.knife|coffee|to go;for here
What can I get for you?|What would you like to order today?|Place your order politely and specify what you’d like.|I’d like the soup, please.;like the soup,have the soup,order soup;The soup today is tomato. I’ll put that in for you.|I’d like a sandwich, please.;like a sandwich,have a sandwich;Our sandwiches come with a small salad.|I want soup give me.;I’d like the soup, please.;“I’d like” makes a polite request.;I’d like a sandwich, please.
For here or to go?|Will you be eating here or taking it with you?|Tell me how to pack the order before I ring it up.|For here, please.;for here,eating here;I’ll bring it to your table.|To go, please.;to go,take it with me;I’ll pack it in a bag for you.
en|shopping|Shopping|Casey|bag|shopping|fitting room;receipt
Can I help you?|What are you looking for today?|Ask a specific question about the shirt before deciding whether to buy it.|Do you have a smaller size?;smaller size,size small;Yes, I’ll get a small from the rack.|How much does this cost?;how much,price of;It’s twenty dollars today.
What would you like to do?|Would you like to try it on or buy it?|Tell me whether you want to try it on or go straight to the register.|I’d like to try it on.;try it on,try this on;The fitting rooms are at the back.|I’ll take it, thanks.;take it,buy it;Great, I’ll print your receipt.
en|directions|Asking for directions|Riley|signpost.right|directions|across from;two blocks
Where are you going?|Which place are you trying to find?|Specify your destination so I can give you the right directions.|I’m looking for the station.;the station,train station;The station is two blocks east.|I’m looking for the library.;the library,public library;The library is across from the park.
Did you get that?|Would you like me to repeat or clarify anything?|Ask a practical follow-up or request that I repeat the directions.|Could you say that again?;say that again,repeat that;Of course. I’ll go through the directions more slowly.|Is it far on foot?;far on foot,how long to walk;It’s about a five-minute walk from here.
en|airport|Airport travel|Avery|airplane|airport|gate;carry-on
How can I help?|What do you need to know about your flight?|Ask for airport information that will help you get ready to board.|Where is my gate?;my gate,boarding gate;Check the monitors for gate 12 in Terminal B.|Can I bring a carry-on?;bring a carry-on,take this bag,carry on;Yes, as long as it meets the airline’s size limit.
What else do you need?|Do you need the boarding time or the terminal route?|Ask the next question you need answered before leaving the desk.|What time does boarding start?;boarding start,boarding time;Boarding starts at 2:30 this afternoon.|How do I get to Terminal B?;get to terminal b,terminal b;Follow the blue signs past security to reach Terminal B.
en|hotel|Hotel check-in|Drew|bed.double|-|reservation;check-out
Do you have a reservation?|What name is the reservation under?|Give me the reservation name, or ask about an available room.|I have a reservation under Lee.;reservation under,reservation for;Thanks. I found the booking. I’ll get your key.|Do you have a room available?;room available,any rooms;Yes, we have a room with two beds tonight.
Do you have a question?|What would you like to know about your stay?|Ask for a detail that will help you plan your stay.|What time is check-out?;check-out,check out;Check-out is at eleven tomorrow morning.|Is breakfast included?;breakfast included,include breakfast;Yes, it’s served downstairs from seven.
en|doctor|Doctor’s appointment|Receptionist|cross.case|-|appointment;check in
How can I help at the front desk?|Are you here to check in or schedule a visit?|Tell me whether you need to check in or arrange an appointment.|I’m here to check in.;here to check in,check in for;Of course. Please have a seat after signing in.|I’d like to make an appointment.;make an appointment,schedule a visit;Certainly. I can look at the schedule with you.
What information do you need?|What can I clarify before we finish?|Ask about an appointment time or what to bring to a visit.|Is there a morning appointment?;morning appointment,morning slot;There’s an opening at ten on Thursday.|What should I bring?;should i bring,bring with me;Please bring your ID and the forms we sent you.
en|work|Workplace conversations|Robin|building.2|-|deadline;priority
What are you working on?|Which part of the project are you handling?|Give me a quick update on the part of the project you’re handling.|I’m writing the report.;writing the report,working on the report;Thanks. Send me a draft when it’s ready.|I’m preparing the presentation.;preparing the presentation,working on the presentation;Good. I can look at your slides with you tomorrow.
Is anything unclear?|What would help you plan the rest of your work?|Ask to clarify either the deadline or what needs to be done first.|When is the deadline?;when is the deadline,what is the deadline;Please send it to me by Friday afternoon.|What should I do first?;do first,top priority;Start with the summary. The other sections can wait.
en|opinions|Expressing opinions|Quinn|bubble.left.and.bubble.right|-|I’d rather;even though
Train or bus?|Would you rather go by train or by bus?|Explain which option you prefer and, if you can, why.|I’d rather take the train.;take the train,prefer the train;The train gives us more room, but it costs a little more.|I’d rather take the bus.;take the bus,prefer the bus;The bus is cheaper, though the ride takes longer.
What matters most to you?|Which factor matters more when choosing?|Explain whether cost or comfort matters more to you on this trip.|The price matters more to me.;price matters,cost matters,cheaper option;Then the bus sounds like the better fit.|Comfort matters more to me.;comfort matters,more comfortable;Then I’d suggest the train.
"""

    private static let spanishSource = """
es|intro|Introducing yourself|Alex|person.wave.2|intro|mucho gusto;soy de
¿De dónde eres?|Cuéntame de dónde eres.|Presenta tu lugar de origen como lo harías al conocer a alguien.|Soy de México.;de mexico;¡Qué bien! Un vecino mío creció en Puebla.|Soy de Canadá.;de canada;¡Qué bien! Siempre he querido conocer Montreal.|Estoy de México.;Soy de México.;Usa “ser de” para indicar tu lugar de origen.;Soy de un pueblo cerca de Puebla.
¿Qué te gusta hacer?|¿Qué haces en tu tiempo libre?|Cuéntame de una actividad que podríamos compartir.|Me gusta caminar.;gusta caminar,gusta pasear;Hay un grupo que sale a caminar los domingos.|Me gusta cocinar.;gusta cocinar,disfruto cocinar;En el centro comunitario intercambiamos recetas.
es|friends|Making friends|Jamie|person.2|friends|¿te queda bien?;nos vemos
¿Tienes tiempo este fin de semana?|¿Qué te gustaría hacer este fin de semana?|Propón un plan que nos dé tiempo para platicar.|Vamos por un café.;por un cafe,tomar un cafe;¡Va! Hay un café tranquilo cerca del parque.|Vamos a caminar.;vamos a caminar,salir a caminar;Buena idea. El camino junto al río está bonito por la mañana.
¿Cuándo nos vemos?|¿Qué día y a qué hora te queda bien?|Propón un horario que te convenga para confirmar el plan.|El sábado en la mañana.;sabado en la mañana,sabado por la mañana;Va, nos vemos el sábado en la mañana.|El domingo en la tarde.;domingo en la tarde,domingo por la tarde;Perfecto, aparto la tarde del domingo.
es|campus|University conversations|Dani|graduationcap|campus|apuntes;salón
¿A qué vienes?|¿Vienes a clase o a estudiar con tu grupo?|Dime qué te trae a la universidad para que pueda orientarte.|Vengo a clase.;vengo a clase,para la clase;La mayoría de las clases de hoy son en el edificio principal.|Vengo a estudiar con mi grupo.;con mi grupo,grupo de estudio;En la biblioteca hay salas que pueden reservar.
¿Qué más necesitas?|¿Qué necesitas antes de la clase?|Pídeme algo que te ayude a prepararte para la próxima clase.|¿Me prestas tus apuntes?;prestas tus apuntes,compartes tus apuntes;Claro. Te los mando después de clase.|¿Dónde está el salón 204?;donde esta el salon,salon 204;Está arriba, enfrente de las escaleras.
es|interview|Job interview|Andrea|briefcase|interview|atención al cliente;capacitación
¿Qué experiencia tiene?|¿Qué parte de su experiencia le serviría para este puesto?|Cuénteme qué experiencia podría aportar a este trabajo.|Trabajé en atención al cliente.;atencion al cliente;Eso podría servirle para hablar con nuestros clientes.|Trabajé en un equipo pequeño.;equipo pequeño,trabaje en equipo;Aquí también trabajamos en equipos pequeños.|Trabajo ayer con un equipo.;Ayer trabajé con un equipo.;Usa el pasado para una acción que terminó ayer.;Ayer trabajé con un cliente.
¿Tiene alguna pregunta?|¿Qué le gustaría saber del puesto?|Haga una pregunta que le ayude a entender mejor el trabajo.|¿Ofrecen capacitación?;ofrecen capacitacion,hay capacitacion;Sí. Durante la primera semana, una persona del equipo le enseña el trabajo.|¿Cómo es un día típico?;dia tipico,dia normal;Empezamos con una reunión breve y luego atendemos a los clientes.
es|food|Ordering food|Camarera|fork.knife|coffee|para llevar;para aquí
¿Qué le sirvo?|¿Qué le gustaría pedir hoy?|Haga su pedido con cortesía y diga qué platillo quiere.|Quisiera la sopa, por favor.;quisiera la sopa,me da la sopa;La sopa de hoy es de jitomate. Enseguida se la traigo.|Quisiera un sándwich, por favor.;quisiera un sandwich,me da un sandwich;El sándwich viene con una ensalada.
¿Para aquí o para llevar?|¿Va a comer aquí o se lo preparo para llevar?|Dígame si quiere que sirva el pedido en la mesa o se lo empaque.|Para aquí, por favor.;para aqui,comer aqui;Muy bien, se lo llevo a la mesa.|Para llevar, por favor.;para llevar,me lo llevo;Se lo empaco en un momento.
es|shopping|Shopping|Carmen|bag|shopping|talla;probador
¿Le puedo ayudar?|¿Busca algo en particular?|Pregunte algo sobre la camisa antes de decidir si la compra.|¿Tiene una talla más pequeña?;talla mas pequena,talla chica;Sí. Voy a traerle una talla chica.|¿Cuánto cuesta esta camisa?;cuanto cuesta,que precio;Hoy cuesta doscientos pesos.
¿Qué prefiere hacer?|¿Se la quiere probar o se la lleva?|Dígame si quiere probarse la camisa o pasar a la caja.|Me la quiero probar.;quiero probar,puedo probar;Los probadores están al fondo.|Me la llevo, gracias.;me la llevo,la voy a comprar;Claro, le preparo su recibo.
es|directions|Asking for directions|Luz|signpost.right|directions|cuadra;enfrente de
¿Adónde vas?|¿Qué lugar estás buscando?|Dime qué lugar necesitas encontrar para darte indicaciones.|Busco la estación.;la estacion,estacion de tren;La estación queda a dos cuadras hacia el este.|Busco la biblioteca.;la biblioteca,biblioteca publica;La biblioteca queda enfrente del parque.
¿Quedó claro?|¿Quieres que te aclare algo?|Pide que repita las indicaciones o pregunta cuánto te tomaría caminar.|¿Me lo puedes repetir?;puedes repetir,me lo repites;Claro. Te lo explico otra vez, más despacio.|¿Está lejos a pie?;lejos a pie,cuanto se tarda caminando;Son unos cinco minutos a pie.
es|airport|Airport travel|Agente|airplane|airport|puerta;equipaje de mano
¿En qué le ayudo?|¿Qué necesita saber de su vuelo?|Pida la información que le haga falta para prepararse para el abordaje.|¿Dónde está mi puerta de abordaje?;mi puerta,puerta de abordaje;Busque la puerta doce de la terminal B en las pantallas.|¿Puedo llevar equipaje de mano?;llevar equipaje de mano,subir con esta maleta;Sí, siempre que cumpla con el tamaño permitido.
¿Qué más necesita?|¿Busca la hora de abordaje o la terminal?|Haga la próxima pregunta que necesite resolver antes de salir del mostrador.|¿A qué hora empieza el abordaje?;empieza el abordaje,hora de abordaje;El abordaje empieza a las dos y media.|¿Cómo llego a la terminal B?;llego a la terminal,terminal b;Siga los letreros azules después del control de seguridad.
es|hotel|Hotel check-in|Recepción|bed.double|-|reservación;hora de salida
¿Tiene una reservación?|¿A nombre de quién está la reservación?|Dígame el nombre de su reservación o pregunte si hay una habitación disponible.|Tengo una reservación a nombre de Lee.;reservacion a nombre,reserva a nombre;Gracias. Ya encontré su reservación. Le entrego su llave.|¿Tiene una habitación disponible?;habitacion disponible,cuarto disponible;Sí. Esta noche tenemos un cuarto con dos camas.
¿Tiene alguna pregunta?|¿Qué le gustaría saber de su estancia?|Pregunte algún detalle que le ayude a planear su estancia.|¿A qué hora hay que dejar el cuarto?;dejar el cuarto,hora de salida;La salida es mañana a las once.|¿El desayuno está incluido?;desayuno esta incluido,incluye el desayuno;Sí. Se sirve abajo a partir de las siete.
es|doctor|Doctor’s appointment|Recepcionista|cross.case|-|cita;identificación
¿En qué puedo ayudarle?|¿Viene a registrarse o quiere programar una cita?|Dígame si ya tiene una cita o necesita programar una.|Vengo a registrarme.;vengo a registrarme,ya tengo cita;Claro. Después de registrarse, tome asiento, por favor.|Quisiera hacer una cita.;hacer una cita,programar una cita;Con gusto. Vamos a revisar los horarios disponibles.
¿Qué más necesita saber?|¿Quiere saber el horario o qué documentos traer?|Pregunte por un horario o por los documentos que necesita llevar.|¿Hay una cita por la mañana?;cita por la mañana,cita en la mañana;Hay un espacio el jueves a las diez.|¿Qué debo traer?;debo traer,necesito llevar;Traiga su identificación y los formularios que le enviamos.
es|work|Workplace conversations|Mar|building.2|-|fecha límite;prioridad
¿En qué estás trabajando?|¿Qué parte del proyecto estás preparando?|Dame una actualización breve sobre la parte del proyecto que te toca.|Estoy redactando el informe.;redactando el informe,preparando el informe;Gracias. Mándame un borrador cuando lo tengas.|Estoy preparando la presentación.;preparando la presentacion,trabajando en la presentacion;Bien. Mañana podemos revisar las diapositivas.
¿Tienes alguna duda?|¿Qué necesitas saber para organizar el resto del trabajo?|Aclara cuál es el plazo o qué debes hacer primero.|¿Cuál es la fecha límite?;fecha limite,cuando se entrega;Mándamelo el viernes por la tarde, por favor.|¿Qué debo hacer primero?;hacer primero,es la prioridad;Empieza por el resumen. Lo demás puede esperar.
es|opinions|Expressing opinions|Cris|bubble.left.and.bubble.right|-|prefiero;aunque
¿Tren o autobús?|¿Prefieres ir en tren o en autobús?|Explica qué medio de transporte prefieres y, si puedes, por qué.|Prefiero ir en tren.;ir en tren,prefiero el tren;En el tren tenemos más espacio, aunque el boleto cuesta más.|Prefiero ir en autobús.;ir en autobus,prefiero el autobus;El autobús sale más barato, aunque tarda más.
¿Qué te importa más?|¿Qué pesa más para ti al decidir?|Explica si el precio o la comodidad te importa más para este viaje.|Me importa más el precio.;mas el precio,mas barato;Entonces el autobús parece la mejor opción.|Me importa más la comodidad.;mas la comodidad,mas comodo;En ese caso, te recomendaría el tren.
"""
}

#if canImport(CoreGraphics)
import Foundation
import CoreGraphics
import PackingCore

// What the templates of 0.143 are filled with (his picks 6, 8, 9, 10, 14 and 22 of 30 Dec 2026): ten words of a
// language, a front page with a photo, the emergency page in the language of a country; and ready-made notebooks.

/// Everything a part can be filled with, beside its lines and boxes.
public struct NotebookFill: @unchecked Sendable {
    /// The language of "Ten words to learn", a code of `LearnWords.languages`.
    public var language: String
    public var card: EmergencyCard?
    public var coverTitle: String
    public var coverPhoto: CGImage?
    /// What is printed on a To do page's lines, or a Habits page's three names (0.144).
    public var rows: [String] = []
    /// The month of a Habits page, "2027-01"; "" = 31 days.
    public var month = ""
    /// His own templates, packing lists, birthdays, training and course (0.148).
    public var extras = NotebookExtras()
    /// The pictures of his own templates made from a photo, by the template's id.
    public var photos: [String: CGImage] = [:]
    public init(language: String = "es", card: EmergencyCard? = nil, coverTitle: String = "", coverPhoto: CGImage? = nil) {
        self.language = LearnWords.languages.contains { $0.code == language } ? language : "es"
        self.card = card; self.coverTitle = coverTitle; self.coverPhoto = coverPhoto
    }
}

// MARK: - Ten words to learn (10)

public enum LearnWords {
    public static let languages: [(code: String, name: String)] = [("es", "Spanish"), ("sv", "Swedish"), ("fr", "French"), ("it", "Italian"), ("de", "German"), ("pt", "Portuguese")]
    public static func name(_ code: String) -> String { languages.first { $0.code == code }?.name ?? "Spanish" }

    /// Ten sets of ten. A notebook's number and the part say which: the next notebook has the next ten, and two parts of one never the same.
    static func set(_ seed: Int) -> Int { let page = (seed - 1) % 8, number = (seed - 1) / 8; return (max(0, number - 1) + 3 * page) % sets.count }

    public static func ten(_ set: Int, _ code: String) -> (title: String, words: [(word: String, means: String)]) {
        let s = sets[set % sets.count], column = (languages.firstIndex { $0.code == code } ?? 0) + 1
        return (s.title, s.rows.map { r in let c = r.split(separator: "|").map(String.init); return (c[column], c[0]) })
    }

    // English | Spanish | Swedish | French | Italian | German | Portuguese
    static let sets: [(title: String, rows: [String])] = [
        ("First words", ["Hello|Hola|Hej|Bonjour|Ciao|Hallo|Olá", "Goodbye|Adiós|Hej då|Au revoir|Arrivederci|Auf Wiedersehen|Adeus",
                         "Please|Por favor|Snälla|S\u{2019}il vous plaît|Per favore|Bitte|Por favor", "Thank you|Gracias|Tack|Merci|Grazie|Danke|Obrigado, obrigada",
                         "Yes|Sí|Ja|Oui|Sì|Ja|Sim", "No|No|Nej|Non|No|Nein|Não", "Excuse me|Perdone|Ursäkta|Excusez-moi|Mi scusi|Entschuldigung|Com licença",
                         "Good morning|Buenos días|God morgon|Bonjour|Buongiorno|Guten Morgen|Bom dia", "Good night|Buenas noches|God natt|Bonne nuit|Buonanotte|Gute Nacht|Boa noite",
                         "I do not understand|No entiendo|Jag förstår inte|Je ne comprends pas|Non capisco|Ich verstehe nicht|Não compreendo"]),
        ("In the restaurant", ["The menu, please|La carta, por favor|Menyn, tack|La carte, s\u{2019}il vous plaît|Il menù, per favore|Die Karte, bitte|A ementa, por favor",
                               "The bill, please|La cuenta, por favor|Notan, tack|L\u{2019}addition, s\u{2019}il vous plaît|Il conto, per favore|Die Rechnung, bitte|A conta, por favor",
                               "A table for two|Una mesa para dos|Ett bord för två|Une table pour deux|Un tavolo per due|Ein Tisch für zwei|Uma mesa para dois",
                               "Breakfast|El desayuno|Frukost|Le petit déjeuner|La colazione|Das Frühstück|O pequeno-almoço", "Lunch|El almuerzo|Lunch|Le déjeuner|Il pranzo|Das Mittagessen|O almoço",
                               "Dinner|La cena|Middag|Le dîner|La cena|Das Abendessen|O jantar", "A glass|Un vaso|Ett glas|Un verre|Un bicchiere|Ein Glas|Um copo",
                               "A fork|Un tenedor|En gaffel|Une fourchette|Una forchetta|Eine Gabel|Um garfo", "A knife|Un cuchillo|En kniv|Un couteau|Un coltello|Ein Messer|Uma faca",
                               "Delicious|Delicioso|Utsökt|Délicieux|Delizioso|Köstlich|Delicioso"]),
        ("To drink", ["Water|El agua|Vatten|L\u{2019}eau|L\u{2019}acqua|Das Wasser|A água", "Coffee|El café|Kaffe|Le café|Il caffè|Der Kaffee|O café", "Tea|El té|Te|Le thé|Il tè|Der Tee|O chá",
                      "Milk|La leche|Mjölk|Le lait|Il latte|Die Milch|O leite", "Juice|El zumo|Juice|Le jus|Il succo|Der Saft|O sumo", "Beer|La cerveza|Öl|La bière|La birra|Das Bier|A cerveja",
                      "Red wine|El vino tinto|Rött vin|Le vin rouge|Il vino rosso|Der Rotwein|O vinho tinto", "White wine|El vino blanco|Vitt vin|Le vin blanc|Il vino bianco|Der Weißwein|O vinho branco",
                      "With ice|Con hielo|Med is|Avec des glaçons|Con ghiaccio|Mit Eis|Com gelo", "Without sugar|Sin azúcar|Utan socker|Sans sucre|Senza zucchero|Ohne Zucker|Sem açúcar"]),
        ("To eat", ["Bread|El pan|Bröd|Le pain|Il pane|Das Brot|O pão", "Butter|La mantequilla|Smör|Le beurre|Il burro|Die Butter|A manteiga", "Cheese|El queso|Ost|Le fromage|Il formaggio|Der Käse|O queijo",
                    "Fish|El pescado|Fisk|Le poisson|Il pesce|Der Fisch|O peixe", "Meat|La carne|Kött|La viande|La carne|Das Fleisch|A carne", "Chicken|El pollo|Kyckling|Le poulet|Il pollo|Das Hähnchen|O frango",
                    "Vegetables|Las verduras|Grönsaker|Les légumes|Le verdure|Das Gemüse|Os legumes", "Fruit|La fruta|Frukt|Les fruits|La frutta|Das Obst|A fruta",
                    "Salt|La sal|Salt|Le sel|Il sale|Das Salz|O sal", "An egg|Un huevo|Ett ägg|Un \u{0153}uf|Un uovo|Ein Ei|Um ovo"]),
        ("On the way", ["Where is\u{2026}?|¿Dónde está\u{2026}?|Var är\u{2026}?|Où est\u{2026} ?|Dov\u{2019}è\u{2026}?|Wo ist\u{2026}?|Onde fica\u{2026}?", "Left|A la izquierda|Till vänster|À gauche|A sinistra|Links|À esquerda",
                        "Right|A la derecha|Till höger|À droite|A destra|Rechts|À direita", "Straight on|Todo recto|Rakt fram|Tout droit|Sempre dritto|Geradeaus|Em frente",
                        "The station|La estación|Stationen|La gare|La stazione|Der Bahnhof|A estação", "The airport|El aeropuerto|Flygplatsen|L\u{2019}aéroport|L\u{2019}aeroporto|Der Flughafen|O aeroporto",
                        "The bus|El autobús|Bussen|Le bus|L\u{2019}autobus|Der Bus|O autocarro", "The train|El tren|Tåget|Le train|Il treno|Der Zug|O comboio",
                        "A ticket|Un billete|En biljett|Un billet|Un biglietto|Eine Fahrkarte|Um bilhete", "The street|La calle|Gatan|La rue|La strada|Die Straße|A rua"]),
        ("At the hotel", ["The room|La habitación|Rummet|La chambre|La camera|Das Zimmer|O quarto", "The key|La llave|Nyckeln|La clé|La chiave|Der Schlüssel|A chave", "The bed|La cama|Sängen|Le lit|Il letto|Das Bett|A cama",
                          "The towel|La toalla|Handduken|La serviette|L\u{2019}asciugamano|Das Handtuch|A toalha", "The shower|La ducha|Duschen|La douche|La doccia|Die Dusche|O duche",
                          "The lift|El ascensor|Hissen|L\u{2019}ascenseur|L\u{2019}ascensore|Der Aufzug|O elevador", "A double room|Una habitación doble|Ett dubbelrum|Une chambre double|Una camera doppia|Ein Doppelzimmer|Um quarto duplo",
                          "One night|Una noche|En natt|Une nuit|Una notte|Eine Nacht|Uma noite", "The window|La ventana|Fönstret|La fenêtre|La finestra|Das Fenster|A janela", "Quiet|Tranquilo|Lugnt|Calme|Tranquillo|Ruhig|Sossegado"]),
        ("In the shop", ["How much is it?|¿Cuánto cuesta?|Vad kostar det?|Combien ça coûte ?|Quanto costa?|Was kostet das?|Quanto custa?", "Too expensive|Demasiado caro|För dyrt|Trop cher|Troppo caro|Zu teuer|Demasiado caro",
                         "Open|Abierto|Öppet|Ouvert|Aperto|Geöffnet|Aberto", "Closed|Cerrado|Stängt|Fermé|Chiuso|Geschlossen|Fechado", "Cheap|Barato|Billigt|Bon marché|Economico|Günstig|Barato",
                         "Big|Grande|Stor|Grand|Grande|Groß|Grande", "Small|Pequeño|Liten|Petit|Piccolo|Klein|Pequeno", "Cash|En efectivo|Kontanter|En espèces|In contanti|Bargeld|Em dinheiro",
                         "A bag|Una bolsa|En påse|Un sac|Un sacchetto|Eine Tüte|Um saco", "The market|El mercado|Marknaden|Le marché|Il mercato|Der Markt|O mercado"]),
        ("One to ten", ["One|Uno|Ett|Un|Uno|Eins|Um", "Two|Dos|Två|Deux|Due|Zwei|Dois", "Three|Tres|Tre|Trois|Tre|Drei|Três", "Four|Cuatro|Fyra|Quatre|Quattro|Vier|Quatro", "Five|Cinco|Fem|Cinq|Cinque|Fünf|Cinco",
                        "Six|Seis|Sex|Six|Sei|Sechs|Seis", "Seven|Siete|Sju|Sept|Sette|Sieben|Sete", "Eight|Ocho|Åtta|Huit|Otto|Acht|Oito", "Nine|Nueve|Nio|Neuf|Nove|Neun|Nove", "Ten|Diez|Tio|Dix|Dieci|Zehn|Dez"]),
        ("Time", ["Today|Hoy|I dag|Aujourd\u{2019}hui|Oggi|Heute|Hoje", "Tomorrow|Mañana|I morgon|Demain|Domani|Morgen|Amanhã", "Yesterday|Ayer|I går|Hier|Ieri|Gestern|Ontem", "Now|Ahora|Nu|Maintenant|Adesso|Jetzt|Agora",
                  "Later|Más tarde|Senare|Plus tard|Più tardi|Später|Mais tarde", "The morning|La mañana|Morgonen|Le matin|La mattina|Der Morgen|A manhã", "The evening|La tarde|Kvällen|Le soir|La sera|Der Abend|A noite",
                  "The week|La semana|Veckan|La semaine|La settimana|Die Woche|A semana", "The month|El mes|Månaden|Le mois|Il mese|Der Monat|O mês", "The year|El año|Året|L\u{2019}année|L\u{2019}anno|Das Jahr|O ano"]),
        ("When something is wrong", ["Help!|¡Socorro!|Hjälp!|Au secours !|Aiuto!|Hilfe!|Socorro!", "A doctor|Un médico|En läkare|Un médecin|Un medico|Ein Arzt|Um médico", "The pharmacy|La farmacia|Apoteket|La pharmacie|La farmacia|Die Apotheke|A farmácia",
                                     "The police|La policía|Polisen|La police|La polizia|Die Polizei|A polícia", "The hospital|El hospital|Sjukhuset|L\u{2019}hôpital|L\u{2019}ospedale|Das Krankenhaus|O hospital",
                                     "Pain|Dolor|Smärta|La douleur|Dolore|Schmerzen|Dor", "Fever|Fiebre|Feber|La fièvre|Febbre|Fieber|Febre", "Lost|Perdido|Borttappat|Perdu|Perso|Verloren|Perdido",
                                     "Broken|Roto|Trasigt|Cassé|Rotto|Kaputt|Partido", "The toilet|El baño|Toaletten|Les toilettes|Il bagno|Die Toilette|A casa de banho"]),
    ]
}

// MARK: - The emergency page in another language (22)

/// One page for a helper who may not read English: the country's numbers, a plea for help, who to call, and what he wrote.
public struct EmergencyCard: Equatable, Sendable {
    public struct Number: Equatable, Sendable { public var name: String; public var number: String }
    public var country: String
    /// "Spanish"
    public var language: String
    public var title: String
    /// One without a name = for everything.
    public var numbers: [Number]
    public var help: String, speaks: String
    /// The call for help in the country's other languages (Belgium, Switzerland, Canada).
    public var others: [String]
    public var callTitle: String
    public var contacts: [EmergencyContact]
    public var medicalTitle: String
    /// His own words, never changed.
    public var medical: [String]
    /// "nuts = frutos secos": words of his that the app knows for sure.
    public var known: [String]
}

public enum EmergencyAbroad {
    struct Country { var code: String, name: String, language: String, all: String, three: [String], zones: [String] }

    /// `all`: one number for everything; else ambulance, police, fire. Checked 30 Dec 2026 (Wikipedia, gov.uk); 112 in the EU by its law.
    /// 🚨 Left out where the sources do not agree: Maldives, Morocco, Indonesia. Never add a country on a guess.
    static let countries: [Country] = {
        func eu(_ code: String, _ name: String, _ language: String, _ zones: String...) -> Country { Country(code: code, name: name, language: language, all: "112", three: [], zones: zones.map { "Europe/\($0)" }) }
        func one(_ code: String, _ name: String, _ language: String, _ number: String, _ zones: [String]) -> Country { Country(code: code, name: name, language: language, all: number, three: [], zones: zones) }
        func three(_ code: String, _ name: String, _ language: String, _ numbers: [String], _ zones: [String]) -> Country { Country(code: code, name: name, language: language, all: "", three: numbers, zones: zones) }
        return [
            one("AU", "Australia", "en", "000", ["Australia/"]), eu("AT", "Austria", "de", "Vienna"), eu("BE", "Belgium", "fr", "Brussels"), eu("BG", "Bulgaria", "en", "Sofia"),
            one("CA", "Canada", "en", "911", ["America/St_Johns", "America/Halifax", "America/Glace_Bay", "America/Moncton", "America/Goose_Bay", "America/Blanc-Sablon", "America/Toronto", "America/Iqaluit", "America/Atikokan", "America/Winnipeg", "America/Resolute", "America/Rankin_Inlet", "America/Regina", "America/Swift_Current", "America/Edmonton", "America/Cambridge_Bay", "America/Inuvik", "America/Vancouver", "America/Creston", "America/Dawson_Creek", "America/Fort_Nelson", "America/Whitehorse", "America/Dawson", "America/Montreal", "America/Yellowknife", "America/Thunder_Bay", "America/Nipigon", "America/Rainy_River", "America/Pangnirtung"]),
            eu("HR", "Croatia", "hr", "Zagreb"), one("CY", "Cyprus", "el", "112", ["Asia/Nicosia"]), eu("CZ", "Czechia", "cs", "Prague"), eu("DK", "Denmark", "da", "Copenhagen"),
            three("EG", "Egypt", "en", ["123", "122", "180"], ["Africa/Cairo"]), eu("EE", "Estonia", "en", "Tallinn"), eu("FI", "Finland", "fi", "Helsinki", "Mariehamn"), eu("FR", "France", "fr", "Paris"),
            eu("DE", "Germany", "de", "Berlin", "Busingen"), eu("GR", "Greece", "el", "Athens"), eu("HU", "Hungary", "en", "Budapest"), one("IS", "Iceland", "en", "112", ["Atlantic/Reykjavik"]),
            eu("IE", "Ireland", "en", "Dublin"), eu("IT", "Italy", "it", "Rome"), three("JP", "Japan", "en", ["119", "110", "119"], ["Asia/Tokyo"]), eu("LV", "Latvia", "en", "Riga"), eu("LT", "Lithuania", "en", "Vilnius"),
            eu("LU", "Luxembourg", "fr", "Luxembourg"), eu("MT", "Malta", "en", "Malta"),
            one("MX", "Mexico", "es", "911", ["America/Mexico_City", "America/Cancun", "America/Merida", "America/Monterrey", "America/Matamoros", "America/Chihuahua", "America/Ciudad_Juarez", "America/Ojinaga", "America/Mazatlan", "America/Bahia_Banderas", "America/Hermosillo", "America/Tijuana"]),
            eu("NL", "Netherlands", "nl", "Amsterdam"), one("NZ", "New Zealand", "en", "111", ["Pacific/Auckland", "Pacific/Chatham"]), three("NO", "Norway", "nb", ["113", "112", "110"], ["Europe/Oslo"]),
            eu("PL", "Poland", "pl", "Warsaw"), one("PT", "Portugal", "pt", "112", ["Europe/Lisbon", "Atlantic/Madeira", "Atlantic/Azores"]), eu("RO", "Romania", "en", "Bucharest"), eu("SK", "Slovakia", "en", "Bratislava"),
            eu("SI", "Slovenia", "en", "Ljubljana"), three("ZA", "South Africa", "en", ["10177", "10111", "10177"], ["Africa/Johannesburg"]),
            one("ES", "Spain", "es", "112", ["Europe/Madrid", "Atlantic/Canary", "Africa/Ceuta"]), eu("SE", "Sweden", "sv", "Stockholm"),
            three("CH", "Switzerland", "de", ["144", "117", "118"], ["Europe/Zurich"]), three("TH", "Thailand", "en", ["1669", "191", "199"], ["Asia/Bangkok"]), one("TR", "Turkey", "tr", "112", ["Europe/Istanbul"]),
            three("AE", "United Arab Emirates", "en", ["998", "999", "997"], ["Asia/Dubai"]), one("GB", "United Kingdom", "en", "999", ["Europe/London"]),
            one("US", "United States", "en", "911", ["America/New_York", "America/Detroit", "America/Kentucky/Louisville", "America/Kentucky/Monticello", "America/Indiana/Indianapolis", "America/Indiana/Vincennes", "America/Indiana/Winamac", "America/Indiana/Marengo", "America/Indiana/Petersburg", "America/Indiana/Vevay", "America/Chicago", "America/Indiana/Tell_City", "America/Indiana/Knox", "America/Menominee", "America/North_Dakota/Center", "America/North_Dakota/New_Salem", "America/North_Dakota/Beulah", "America/Denver", "America/Boise", "America/Phoenix", "America/Los_Angeles", "America/Anchorage", "America/Juneau", "America/Sitka", "America/Metlakatla", "America/Yakutat", "America/Nome", "America/Adak", "Pacific/Honolulu"]),
        ]
    }()

    /// Spoken by many there too.
    static let also = ["BE": ["nl"], "CH": ["fr", "it"], "CA": ["fr"]]

    public static var choices: [(code: String, name: String)] { countries.map { ($0.code, $0.name) } }
    public static func name(_ code: String) -> String { countries.first { $0.code == code }?.name ?? "" }

    /// The country a device's time zone is in; "" = not one of these. No place is asked for.
    public static func country(zone: String) -> String { countries.first { c in c.zones.contains { $0.hasSuffix("/") ? zone.hasPrefix($0) : $0 == zone } }?.code ?? "" }

    struct Words { var name: String, title: String, help: String, call: String, medical: String, ambulance: String, police: String, fire: String, speaks: String }
    static let words: [String: Words] = [
        "en": .init(name: "English", title: "Emergency", help: "I need a doctor. Please call an ambulance.", call: "Please call", medical: "Allergies and medicines", ambulance: "Ambulance", police: "Police", fire: "Fire", speaks: ""),
        "es": .init(name: "Spanish", title: "Emergencia", help: "Necesito un médico. Por favor, llame a una ambulancia.", call: "Por favor, llame a", medical: "Alergias y medicamentos", ambulance: "Ambulancia", police: "Policía", fire: "Bomberos", speaks: "Hablo inglés."),
        "pt": .init(name: "Portuguese", title: "Emergência", help: "Preciso de um médico. Por favor, chame uma ambulância.", call: "Por favor, ligue para", medical: "Alergias e medicamentos", ambulance: "Ambulância", police: "Polícia", fire: "Bombeiros", speaks: "Falo inglês."),
        "fr": .init(name: "French", title: "Urgence", help: "J\u{2019}ai besoin d\u{2019}un médecin. Appelez une ambulance, s\u{2019}il vous plaît.", call: "Merci d\u{2019}appeler", medical: "Allergies et médicaments", ambulance: "Ambulance", police: "Police", fire: "Pompiers", speaks: "Je parle anglais."),
        "it": .init(name: "Italian", title: "Emergenza", help: "Ho bisogno di un medico. Per favore, chiami un\u{2019}ambulanza.", call: "Per favore, chiamare", medical: "Allergie e farmaci", ambulance: "Ambulanza", police: "Polizia", fire: "Vigili del fuoco", speaks: "Parlo inglese."),
        "de": .init(name: "German", title: "Notfall", help: "Ich brauche einen Arzt. Bitte rufen Sie einen Krankenwagen.", call: "Bitte anrufen", medical: "Allergien und Medikamente", ambulance: "Krankenwagen", police: "Polizei", fire: "Feuerwehr", speaks: "Ich spreche Englisch."),
        "nl": .init(name: "Dutch", title: "Noodgeval", help: "Ik heb een dokter nodig. Bel alstublieft een ambulance.", call: "Bel alstublieft", medical: "Allergieën en medicijnen", ambulance: "Ambulance", police: "Politie", fire: "Brandweer", speaks: "Ik spreek Engels."),
        "da": .init(name: "Danish", title: "Nødsituation", help: "Jeg har brug for en læge. Ring venligst efter en ambulance.", call: "Ring venligst til", medical: "Allergier og medicin", ambulance: "Ambulance", police: "Politi", fire: "Brandvæsen", speaks: "Jeg taler engelsk."),
        "nb": .init(name: "Norwegian", title: "Nødsituasjon", help: "Jeg trenger en lege. Vennligst ring etter en ambulanse.", call: "Vennligst ring", medical: "Allergier og medisiner", ambulance: "Ambulanse", police: "Politi", fire: "Brann", speaks: "Jeg snakker engelsk."),
        "fi": .init(name: "Finnish", title: "Hätätilanne", help: "Tarvitsen lääkärin. Olkaa hyvä ja soittakaa ambulanssi.", call: "Olkaa hyvä ja soittakaa", medical: "Allergiat ja lääkkeet", ambulance: "Ambulanssi", police: "Poliisi", fire: "Palokunta", speaks: "Puhun englantia."),
        "sv": .init(name: "Swedish", title: "Nödsituation", help: "Jag behöver en läkare. Ring efter en ambulans, tack.", call: "Ring till", medical: "Allergier och mediciner", ambulance: "Ambulans", police: "Polis", fire: "Brandkår", speaks: "Jag talar engelska."),
        "el": .init(name: "Greek", title: "Έκτακτη ανάγκη", help: "Χρειάζομαι γιατρό. Παρακαλώ καλέστε ασθενοφόρο.", call: "Παρακαλώ καλέστε", medical: "Αλλεργίες και φάρμακα", ambulance: "Ασθενοφόρο", police: "Αστυνομία", fire: "Πυροσβεστική", speaks: "Μιλάω αγγλικά."),
        "hr": .init(name: "Croatian", title: "Hitan slučaj", help: "Trebam liječnika. Molim vas, pozovite hitnu pomoć.", call: "Molim vas, nazovite", medical: "Alergije i lijekovi", ambulance: "Hitna pomoć", police: "Policija", fire: "Vatrogasci", speaks: "Govorim engleski."),
        "pl": .init(name: "Polish", title: "Nagły wypadek", help: "Potrzebuję lekarza. Proszę wezwać karetkę.", call: "Proszę zadzwonić", medical: "Alergie i leki", ambulance: "Karetka", police: "Policja", fire: "Straż pożarna", speaks: "Mówię po angielsku."),
        "cs": .init(name: "Czech", title: "Nouzová situace", help: "Potřebuji lékaře. Prosím, zavolejte sanitku.", call: "Prosím, zavolejte", medical: "Alergie a léky", ambulance: "Sanitka", police: "Policie", fire: "Hasiči", speaks: "Mluvím anglicky."),
        "tr": .init(name: "Turkish", title: "Acil durum", help: "Doktora ihtiyacım var. Lütfen ambulans çağırın.", call: "Lütfen arayın", medical: "Alerjiler ve ilaçlar", ambulance: "Ambulans", police: "Polis", fire: "İtfaiye", speaks: "İngilizce konuşuyorum."),
    ]

    /// Words he may have written, in English, Swedish or German, and what each is called. Only whole words count.
    private static let order = ["es", "pt", "fr", "it", "de", "nl", "da", "nb", "fi", "sv", "el", "hr", "pl", "cs", "tr"]
    static let medical: [(his: [String], is: String)] = [
        (["penicillin", "penicillins"], "penicilina|penicilina|pénicilline|penicillina|Penicillin|penicilline|penicillin|penicillin|penisilliini|penicillin|πενικιλίνη|penicilin|penicylina|penicilin|penisilin"),
        (["peanut", "peanuts", "jordnötter", "erdnüsse"], "cacahuetes|amendoins|cacahuètes|arachidi|Erdnüsse|pinda\u{2019}s|jordnødder|peanøtter|maapähkinät|jordnötter|αραχίδες|kikiriki|orzeszki ziemne|arašídy|yer fıstığı"),
        (["nuts", "nut", "nötter", "nüsse"], "frutos secos|frutos de casca rija|fruits à coque|frutta a guscio|Nüsse|noten|nødder|nøtter|pähkinät|nötter|ξηροί καρποί|orašasti plodovi|orzechy|ořechy|sert kabuklu yemişler"),
        (["shellfish", "skaldjur", "schalentiere"], "marisco|marisco|crustacés et mollusques|crostacei e molluschi|Schalentiere|schaal- en schelpdieren|skaldyr|skalldyr|äyriäiset|skaldjur|οστρακοειδή|rakovi i školjke|skorupiaki i mięczaki|korýši a měkkýši|kabuklu deniz ürünleri"),
        (["fish", "fisk", "fisch"], "pescado|peixe|poisson|pesce|Fisch|vis|fisk|fisk|kala|fisk|ψάρι|riba|ryby|ryby|balık"),
        (["milk", "mjölk", "milch"], "leche|leite|lait|latte|Milch|melk|mælk|melk|maito|mjölk|γάλα|mlijeko|mleko|mléko|süt"),
        (["egg", "eggs", "ägg", "eier"], "huevo|ovo|\u{0153}uf|uovo|Ei|ei|æg|egg|kananmuna|ägg|αυγό|jaje|jajko|vejce|yumurta"),
        (["gluten"], "gluten|glúten|gluten|glutine|Gluten|gluten|gluten|gluten|gluteeni|gluten|γλουτένη|gluten|gluten|lepek|gluten"),
        (["latex"], "látex|látex|latex|lattice|Latex|latex|latex|lateks|lateksi|latex|λάτεξ|lateks|lateks|latex|lateks"),
        (["bee sting", "bee stings", "bistick", "bienenstich", "bienenstiche"], "picadura de abeja|picada de abelha|piqûre d\u{2019}abeille|puntura d\u{2019}ape|Bienenstich|bijensteek|bistik|bistikk|mehiläisen pisto|bistick|τσίμπημα μέλισσας|ubod pčele|użądlenie pszczoły|bodnutí včelou|arı sokması"),
        (["pollen"], "polen|pólen|pollen|polline|Pollen|pollen|pollen|pollen|siitepöly|pollen|γύρη|pelud|pyłki|pyl|polen"),
        (["aspirin"], "aspirina|aspirina|aspirine|aspirina|Aspirin|aspirine|aspirin|aspirin|aspiriini|aspirin|ασπιρίνη|aspirin|aspiryna|aspirin|aspirin"),
        (["ibuprofen"], "ibuprofeno|ibuprofeno|ibuprofène|ibuprofene|Ibuprofen|ibuprofen|ibuprofen|ibuprofen|ibuprofeeni|ibuprofen|ιβουπροφαίνη|ibuprofen|ibuprofen|ibuprofen|ibuprofen"),
        (["asthma", "astma"], "asma|asma|asthme|asma|Asthma|astma|astma|astma|astma|astma|άσθμα|astma|astma|astma|astım"),
        (["diabetes"], "diabetes|diabetes|diabète|diabete|Diabetes|diabetes|diabetes|diabetes|diabetes|diabetes|διαβήτης|šećerna bolest|cukrzyca|cukrovka|diyabet"),
        (["insulin"], "insulina|insulina|insuline|insulina|Insulin|insuline|insulin|insulin|insuliini|insulin|ινσουλίνη|inzulin|insulina|inzulin|insülin"),
        (["epilepsy", "epilepsi", "epilepsie"], "epilepsia|epilepsia|épilepsie|epilessia|Epilepsie|epilepsie|epilepsi|epilepsi|epilepsia|epilepsi|επιληψία|epilepsija|padaczka|epilepsie|epilepsi"),
        (["pacemaker", "herzschrittmacher"], "marcapasos|pacemaker|stimulateur cardiaque|pacemaker|Herzschrittmacher|pacemaker|pacemaker|pacemaker|sydämentahdistin|pacemaker|βηματοδότης|srčani stimulator|rozrusznik serca|kardiostimulátor|kalp pili"),
        (["high blood pressure", "högt blodtryck", "bluthochdruck"], "hipertensión|hipertensão|hypertension|ipertensione|Bluthochdruck|hoge bloeddruk|højt blodtryk|høyt blodtrykk|korkea verenpaine|högt blodtryck|υψηλή αρτηριακή πίεση|visoki krvni tlak|nadciśnienie|vysoký krevní tlak|yüksek tansiyon"),
        (["blood thinner", "blood thinners", "blodförtunnande", "blutverdünner"], "anticoagulante|anticoagulante|anticoagulant|anticoagulante|Blutverdünner|bloedverdunner|blodfortyndende medicin|blodfortynnende medisin|verenohennuslääke|blodförtunnande medicin|αντιπηκτικό|lijek protiv zgrušavanja krvi|lek przeciwzakrzepowy|lék na ředění krvi|kan sulandırıcı"),
        (["heart disease", "hjärtsjukdom", "herzkrankheit"], "enfermedad del corazón|doença cardíaca|maladie cardiaque|malattia cardiaca|Herzkrankheit|hartziekte|hjertesygdom|hjertesykdom|sydänsairaus|hjärtsjukdom|καρδιοπάθεια|bolest srca|choroba serca|onemocnění srdce|kalp hastalığı"),
        (["blood group", "blood type", "blodgrupp", "blutgruppe"], "grupo sanguíneo|grupo sanguíneo|groupe sanguin|gruppo sanguigno|Blutgruppe|bloedgroep|blodtype|blodtype|veriryhmä|blodgrupp|ομάδα αίματος|krvna grupa|grupa krwi|krevní skupina|kan grubu"),
    ]

    private static let no: Set<String> = ["no", "not", "never", "none", "without", "free", "don", "doesn", "isn", "ingen", "inga", "inget", "inte", "ej", "utan", "kein", "keine", "keinen", "nicht", "ohne", "nie"]

    /// "nuts = frutos secos" for each word of his the app knows; one that is the same in both is left out.
    /// 🚨 A sentence with a "no" in it gives none: a helper who reads only his own language would take "No nut allergy" for one.
    static func known(_ text: String, _ language: String) -> [String] {
        guard let column = order.firstIndex(of: language) else { return [] }
        // In small steps: as one expression GitHub's machine could not compile it.
        var plain: [String] = []
        for sentence in text.lowercased().split(whereSeparator: { (c: Character) -> Bool in c.isNewline || c == "." || c == ";" }) {
            let words: [String] = sentence.split(whereSeparator: { (c: Character) -> Bool in !c.isLetter }).map { String($0) }
            if no.isDisjoint(with: words) { plain.append(" " + words.joined(separator: " ") + " ") }
        }
        return medical.compactMap { m in
            guard let his = m.his.first(where: { h in plain.contains { $0.contains(" \(h) ") } }) else { return nil }
            let word = m.is.split(separator: "|").map(String.init)[column]
            return word.lowercased() == his ? nil : "\(his) = \(word)"
        }
    }

    static func card(_ code: String, info: EmergencyInfo) -> EmergencyCard? {
        guard let c = countries.first(where: { $0.code == code }), let w = words[c.language] else { return nil }
        let medical = info.medical.split(whereSeparator: \.isNewline).map { jsTrim(String($0)) }.filter { !$0.isEmpty }
        let numbers = c.all.isEmpty ? zip([w.ambulance, w.police, w.fire], c.three).map { EmergencyCard.Number(name: $0, number: $1) } : [.init(name: "", number: c.all)]
        return EmergencyCard(country: c.name, language: w.name, title: w.title, numbers: numbers, help: w.help, speaks: w.speaks, others: (also[code] ?? []).compactMap { words[$0]?.help }, callTitle: w.call,
                             contacts: info.contacts, medicalTitle: w.medical, medical: medical, known: known(info.medical, c.language))
    }
}

extension Library {
    /// His emergency page for a country; nil = not one of the app's countries.
    public func emergencyCard(country: String) -> EmergencyCard? { EmergencyAbroad.card(country, info: emergency()) }
}

// MARK: - Ready-made notebooks (6) and next week's (9)

/// All eight parts in one tap.
public struct NotebookSet: Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var parts: [Int: NotebookTemplate]
    /// A week on part 1.
    public var week: Bool
    /// The pouch whose list is on part 8 ("" = none).
    public var pouch = ""
    /// Saved by him.
    public var own: Bool
    public init(id: String, name: String, parts: [Int: NotebookTemplate], week: Bool, pouch: String = "", own: Bool = false) {
        self.id = id; self.name = name; self.parts = parts; self.week = week; self.pouch = pouch; self.own = own
    }

    private static func made(_ id: String, _ name: String, week: Bool = false, _ list: [NotebookTemplate?]) -> NotebookSet {
        NotebookSet(id: id, name: name, parts: Dictionary(uniqueKeysWithValues: list.enumerated().compactMap { n, t in t.map { (n + 1, $0) } }), week: week, own: false)
    }
    public static let ready: [NotebookSet] = [
        made("week", "My week", week: true, [nil, .todo, .meals, .shopping, .habits, .trainingWeek, .words, nil]),
        made("race", "Race weekend", [.raceDay, .packing, .travelDay, .todo, .meals, .expenses, .contacts, .journal]),
        made("dive", "Dive trip", [.dive, .dive, .dive, .dive, .packing, .travelDay, .emergency, .journal]),
        made("golf", "Golf day", [.golf, .golf, .score, .todo, .expenses, .contacts, nil, nil]),
        made("meeting", "Meeting day", [.day, .meeting, .meeting, .cornell, .call, .contacts, .todo, nil]),
    ]
    public static let longest = 24
}

extension Library {
    static let notebookSetPrefix = "notebookSet:"

    /// The notebooks he saved, by name. One note each, so two devices never write over each other.
    public func ownNotebookSets() -> [NotebookSet] {
        meta.compactMap { key, v in
            guard key.hasPrefix(Library.notebookSetPrefix), let name = v["name"]?.stringValue, !name.isEmpty else { return nil }
            return NotebookSet(id: String(key.dropFirst(Library.notebookSetPrefix.count)), name: name, parts: NotebookTemplate.parts(v["parts"]?.stringValue ?? ""),
                               week: v["week"]?.boolValue ?? false, pouch: v["pouch"]?.stringValue ?? "", own: true)
        }.sorted { ($0.name.lowercased(), $0.id) < ($1.name.lowercased(), $1.id) }
    }

    /// Returns what is wrong ("" = saved).
    public mutating func saveNotebookSet(name: String, parts: [Int: NotebookTemplate], week: Bool, pouch: String = "") -> String {
        let clean = String(jsTrim(name).prefix(NotebookSet.longest))
        if clean.isEmpty { return "Give it a name first." }
        if (ownNotebookSets() + NotebookSet.ready).contains(where: { $0.name.lowercased() == clean.lowercased() }) { return "There is one called \u{201C}\(clean)\u{201D} already." }
        var note: [String: JSONValue] = ["name": .string(clean), "parts": .string(NotebookTemplate.kept(parts))]
        if week { note["week"] = .bool(true) }
        if !pouch.isEmpty { note["pouch"] = .string(pouch) }
        meta[Library.notebookSetPrefix + PackingEnv.makeId()] = .object(note)
        return ""
    }

    public mutating func removeNotebookSet(id: String) { meta[Library.notebookSetPrefix + id] = nil }
}

/// The page on a Sunday evening: which week is "next week". Opened later, from Monday on, it is the one under way.
public func sundayNotebookWeek(today: String) -> Int { (daysBetween("2026-01-04", today) ?? 1) % 7 == 0 ? 1 : 0 }
#endif

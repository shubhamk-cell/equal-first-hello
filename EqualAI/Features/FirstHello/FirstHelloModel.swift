//
//  FirstHelloModel.swift
//  EqualAI
//
//  LOCAL BUILD: sample people and the words of the simulated first call. Nothing here
//  dials: the call is a scripted demo until the outbound-call service is wired in.
//

import DesignSystem
import SwiftUI

enum FirstHelloStep: String, CaseIterable {
    case rehearsal
    case ringing
    case live
    case celebration
    /// The hello went as a WhatsApp message: this stands where the call's summary does.
    case message
    case instruction
    /// The ending: the instruction is set and the introduction is complete.
    case done

    static let storyCount = 4

    /// The story bar counts four beats; ringing and live are one call. A message takes
    /// the place of the call and its summary together.
    var storyIndex: Int {
        switch self {
        case .rehearsal: 0
        case .ringing, .live: 1
        case .celebration, .message: 2
        case .instruction, .done: 3
        }
    }
}

enum FirstHelloLanguage: String, CaseIterable, Identifiable {
    case english
    case hindi

    var id: String {
        rawValue
    }

    var label: String {
        switch self {
        case .english: "English"
        case .hindi: "हिंदी"
        }
    }
}

enum FirstHelloSpeaker {
    case equal
    case person
}

struct FirstHelloLine: Identifiable, Equatable {
    let id = UUID()
    let speaker: FirstHelloSpeaker
    let text: String

    var words: [String] {
        text.split(separator: " ").map(String.init)
    }
}

struct FirstHelloNote: Identifiable, Equatable {
    let id: String
    /// What the chip says. A suggested action leads with an emoji, never an icon (D17).
    let label: String
    /// How Equal passes it on, and what comes back.
    let said: String
    let reply: String
}

/// One of the faces on the favourites card: a stand-in for a contact the user calls often.
struct FirstHelloFace: Identifiable, Equatable {
    let id: String
    let name: String
    let photo: ImageResource
    /// The little greeting that floats by this face.
    let hello: String
}

/// A card in the first-hello stack. Most are a person Equal can call for the user; two
/// are the other things a new user can do from here: meet Equal, and invite a friend.
struct FirstHelloPerson: Identifiable, Equatable {
    enum Kind {
        /// One person, known up front: Equal calls them.
        case call
        /// Someone the user picks from the people they call most. The card's face keeps changing.
        case favourites
        /// Meet Your Assistant: Equal calls the user.
        case assistant
        /// Invite a friend: the user shares Equal.
        case invite
    }

    enum Tint {
        case lilac
        case sky
        case blush
        /// The dashboard's Meet Your Assistant card colours.
        case mint
    }

    let id: String
    var kind = Kind.call
    /// The name on screen ("Maa"), and how Equal greets them on the call.
    var name: String
    var salutation: String
    var portraits: [ImageResource]
    /// Favourites: the faces the card moves through.
    var faces: [FirstHelloFace] = []
    /// Meet Your Assistant and Invite a friend: an illustration in place of a portrait.
    var art: ImageResource?
    let tint: Tint
    /// A few words over the title that say what kind of card this is.
    var eyebrow = ""
    var cardTitle: String
    var cardDetail: String
    /// The card's button, and the little greeting that floats by the portrait.
    var cta = ""
    var hello = ""
    /// A favourite can't be guessed, so the user picks one from contacts.
    var needsContact = false
    /// Shown in place of a photo for someone picked from contacts.
    var initials: String?
    var firstReply = ""
    var message = ""
    var notes: [FirstHelloNote] = []

    /// Equal can call this card's person. The other cards do something else.
    var isCall: Bool {
        kind == .call || kind == .favourites
    }

    static func == (lhs: FirstHelloPerson, rhs: FirstHelloPerson) -> Bool {
        lhs.id == rhs.id
    }

    func greeting(from user: String, in language: FirstHelloLanguage) -> String {
        switch language {
        case .english:
            "Namaste \(salutation). I'm Equal, and I answer \(user)'s phone when it can't be picked up. \(user) asked me to call and say hello, and that you're missed."
        case .hindi:
            "नमस्ते \(salutation). मैं Equal हूँ। मेरा काम \(user) के कॉल उठाना है, जब फ़ोन उठाना मुमकिन न हो। \(user) ने कहा है कि आपको बता दूँ, आपकी बहुत याद आ रही है।"
        }
    }

    func explanation(from user: String) -> String {
        "I work on \(user)'s phone. On a busy day I answer, take your message and pass it on straight away."
    }
}

extension String {
    /// Sample lines name the user with a `{user}` marker.
    func firstHelloFilled(user: String) -> String {
        replacingOccurrences(of: "{user}", with: user)
    }
}

extension FirstHelloPerson {
    static let maa = FirstHelloPerson(
        id: "maa",
        name: "Maa",
        salutation: "Aunty",
        portraits: [.coverMom],
        tint: .lilac,
        eyebrow: "A first call",
        cardTitle: "Introduce Equal to Maa",
        cardDetail: "Equal calls Maa, says hello from you and explains it answers when you can't.",
        cta: "Call Maa",
        hello: "Namaste 🙏",
        firstReply: "Arre, and who is this speaking?",
        message: "Tell {user} I'm proud. And to eat properly.",
        notes: [
            FirstHelloNote(
                id: "sunday",
                label: "🗓️ I'll visit on Sunday",
                said: "One more thing: {user} will visit on Sunday.",
                reply: "Sunday? Then I'll make kheer."
            ),
            FirstHelloNote(
                id: "tablet",
                label: "💊 Ask about the BP tablet",
                said: "And {user} is asking, did you take your BP tablet today?",
                reply: "Yes, yes. Morning and night. No need to worry."
            )
        ]
    )

    static let favourite = FirstHelloPerson(
        id: "favourite",
        kind: .favourites,
        name: "Papa",
        salutation: "Uncle",
        portraits: [.coverDad],
        // Stand-ins until the faces come from the phone's contacts.
        faces: [
            FirstHelloFace(id: "papa", name: "Papa", photo: .coverDad, hello: "Hello Papa ❤️"),
            FirstHelloFace(id: "priya", name: "Priya", photo: .coverFriend, hello: "Hey Priya 👋"),
            FirstHelloFace(id: "arjun", name: "Arjun", photo: .coverYou, hello: "Hi Arjun 🙌"),
            FirstHelloFace(id: "meera", name: "Meera", photo: .coverTeacher, hello: "Namaste Meera 🙏")
        ],
        tint: .blush,
        eyebrow: "The people you call most",
        cardTitle: "Introduce Equal to your favourites",
        cardDetail: "Equal finds the people you call most. Pick one, and one short call later they know who's answering for you.",
        cta: "Choose a favourite",
        hello: "Hello ❤️",
        needsContact: true,
        firstReply: "Hello? Who is this, please?",
        message: "Tell {user} to call when there's time. Nothing urgent.",
        notes: [
            FirstHelloNote(
                id: "weekend",
                label: "📞 I'll call this weekend",
                said: "{user} will call you this weekend.",
                reply: "Good. Sunday morning suits me."
            ),
            FirstHelloNote(
                id: "health",
                label: "🚶 Ask how things are",
                said: "And {user} is asking how things are with you.",
                reply: "All fine here. Walking every morning."
            )
        ]
    )

    /// Meet Your Assistant, as a card in the stack. Its words are the dashboard card's own.
    static func assistant(title: String, detail: String, cta: String) -> FirstHelloPerson {
        FirstHelloPerson(
            id: "assistant",
            kind: .assistant,
            name: "Equal",
            salutation: "",
            portraits: [],
            // The app's own calling mascot, cropped to the mascot: its speech bubble is
            // drawn live by the card, so the voice in it can move.
            art: .firstHelloMascotCall,
            tint: .mint,
            eyebrow: "A call for you",
            cardTitle: title,
            cardDetail: detail,
            cta: cta
        )
    }

    /// Invite a friend, as a card in the stack. Its words follow the invite card in Settings.
    static let invite = FirstHelloPerson(
        id: "invite",
        kind: .invite,
        name: "",
        salutation: "",
        portraits: [],
        // The app's mascot in a pose of its own, with a gift: made with Figma AI from a
        // close description of the mascot and checked against it side by side.
        art: .firstHelloMascotInvite,
        tint: .sky,
        eyebrow: "Share Equal",
        cardTitle: "Invite a friend",
        cardDetail: "Know someone who misses calls? Send them Equal, and it picks up for them too.",
        cta: "Invite a friend"
    )

    /// The people Equal can call.
    static let all: [FirstHelloPerson] = [.maa, .favourite]
}

// MARK: - Contacts

/// A contact the user can pick for the favourites card. Sample people here;
/// the real list comes from the phone's contacts.
struct FirstHelloContact: Identifiable, Equatable {
    let id: String
    let name: String
    let numbers: [String]
    var isFavourite = false
    /// How many times the user called them this month, when call history is shared.
    var callsThisMonth = 0
    /// Their contact photo, when they have one. Sample photos stand in for the phone's own.
    var photo: ImageResource?

    var firstName: String {
        name.split(separator: " ").first.map(String.init) ?? name
    }

    var initials: String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
    }

    static let samples: [FirstHelloContact] = [
        FirstHelloContact(
            id: "sunita",
            name: "Sunita Sharma",
            numbers: ["+91 98201 44552", "+91 99301 08871"],
            isFavourite: true,
            callsThisMonth: 9,
            photo: .coverMom
        ),
        FirstHelloContact(
            id: "rajesh",
            name: "Rajesh Sharma",
            numbers: ["+91 98200 11572"],
            isFavourite: true,
            callsThisMonth: 41,
            photo: .coverDad
        ),
        FirstHelloContact(id: "neha", name: "Neha Sharma", numbers: ["+91 99877 20411"], isFavourite: true),
        FirstHelloContact(id: "ananya", name: "Ananya Iyer", numbers: ["+91 98450 66231"]),
        FirstHelloContact(id: "kavita", name: "Kavita Aunty", numbers: ["+91 98402 62180"]),
        FirstHelloContact(id: "priya", name: "Priya Nair", numbers: ["+91 97390 41822"], callsThisMonth: 27, photo: .coverFriend),
        FirstHelloContact(id: "rahul", name: "Rahul Khanna", numbers: ["+91 98110 53904", "+91 80 4112 7700"]),
        FirstHelloContact(id: "vikram", name: "Vikram Rao", numbers: ["+91 99000 12766"], callsThisMonth: 16)
    ]

    /// The people called most, most first.
    static var mostCalled: [FirstHelloContact] {
        samples.filter { $0.callsThisMonth > 0 }.sorted { $0.callsThisMonth > $1.callsThisMonth }
    }
}

extension FirstHelloPerson {
    /// The same card, now about the contact the user picked.
    func with(_ contact: FirstHelloContact) -> FirstHelloPerson {
        var person = self
        person.name = contact.firstName
        person.salutation = contact.firstName
        person.kind = .call
        // Their own photo goes with them onto the call, when they have one.
        person.portraits = contact.photo.map { [$0] } ?? []
        person.faces = []
        person.initials = contact.initials
        person.needsContact = false
        return person
    }
}

struct FirstHelloInstruction: Identifiable, Equatable {
    let id: String
    let title: String
    let detail: String

    static func options(for person: FirstHelloPerson) -> [FirstHelloInstruction] {
        [
            FirstHelloInstruction(
                id: "message",
                title: "Take a message",
                detail: "Equal answers, takes \(person.name)'s message and sends it to you straight away."
            ),
            FirstHelloInstruction(
                id: "callback",
                title: "Say when you'll call back",
                detail: "Equal tells \(person.name) you'll call back within the hour."
            ),
            FirstHelloInstruction(
                id: "urgent",
                title: "Ring you if it's urgent",
                detail: "Equal asks if it can wait. If it can't, your phone rings again."
            )
        ]
    }
}

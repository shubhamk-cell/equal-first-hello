//
//  FirstHelloFlow.swift
//  EqualAI
//
//  LOCAL BUILD: state for the new-user experience, and the clock that plays the
//  simulated call line by line.
//

import Foundation
import Observation

@MainActor
@Observable
final class FirstHelloFlow {
    /// Script pacing, not interface motion: how fast words are "spoken".
    private enum Pace {
        static let word: Duration = .milliseconds(150)
        static let breath: Duration = .milliseconds(900)
        static let ring: Duration = .milliseconds(2_800)
        static let noteWindow: Duration = .milliseconds(4_500)
        static let noteTick: Duration = .milliseconds(150)
        static let second: Duration = .seconds(1)
    }

    let userName: String

    let person: FirstHelloPerson
    private(set) var step: FirstHelloStep
    var language: FirstHelloLanguage = .english
    /// Greetings the user has rewritten, by language.
    private var ownGreetings: [FirstHelloLanguage: String] = [:]

    /// Call
    private(set) var lines: [FirstHelloLine] = []
    /// Words of the last line already spoken.
    private(set) var spokenWords = 0
    private(set) var seconds = 0
    /// What is happening on the call just now, in a few words. It is all the call screen
    /// says: the words themselves are kept for the transcript afterwards.
    private(set) var moment = ""
    /// The user has stepped into the call themselves.
    private(set) var hasJoined = false
    private(set) var passedNotes: [String] = []
    private var queuedNote: FirstHelloNote?

    // Afterwards
    var rating: Int?
    var instructionID = "message"
    private(set) var isInstructionSet = false

    // Haptic triggers
    private(set) var tapCount = 0
    private(set) var landCount = 0
    private(set) var successCount = 0

    private var callTask: Task<Void, Never>?
    private var clockTask: Task<Void, Never>?
    /// Reduce Motion: lines arrive whole instead of word by word.
    var arrivesWhole = false

    var greeting: String {
        ownGreetings[language] ?? suggestedGreeting
    }

    /// The greeting Equal wrote, before any edit.
    var suggestedGreeting: String {
        person.greeting(from: userName, in: language)
    }

    var hasOwnGreeting: Bool {
        ownGreetings[language] != nil
    }

    /// What a voice note to Equal turns into, in this demo.
    var voiceNoteGreeting: String {
        switch language {
        case .english:
            "Namaste \(person.salutation). I'm Equal, and I answer \(userName)'s phone when it can't be picked up. \(userName) says hello, and will call you this evening."
        case .hindi:
            "नमस्ते \(person.salutation). मैं Equal हूँ। मेरा काम \(userName) के कॉल उठाना है। \(userName) ने नमस्ते कहा है, और आज शाम आपको फ़ोन करेंगे।"
        }
    }

    /// The greeting as a message the user can send themselves, when a call can wait:
    /// one line from them, then Equal's hello as it would be spoken.
    var whatsAppMessage: String {
        let lead = switch language {
        case .english:
            "Hi \(person.name), I've started using Equal. It answers my phone when I can't pick up, and it wanted to say hello to you first:"
        case .hindi:
            "नमस्ते \(person.name), मैंने Equal इस्तेमाल करना शुरू किया है। जब मुझसे फ़ोन न उठ पाए, तो यह उठाता है। यह सबसे पहले आपको नमस्ते कहना चाहता है:"
        }
        return "\(lead)\n\n“\(greeting)”"
    }

    var speaker: FirstHelloSpeaker? {
        step == .live ? lines.last?.speaker : nil
    }

    var hasQueuedNote: Bool {
        queuedNote != nil
    }

    var instructions: [FirstHelloInstruction] {
        FirstHelloInstruction.options(for: person)
    }

    /// Everything said on the call, line by line, for the transcript afterwards. A call
    /// that was not played here (a screenshot run) still has its three main lines.
    var transcript: [FirstHelloLine] {
        guard lines.isEmpty else { return lines }
        return [
            FirstHelloLine(speaker: .equal, text: greeting),
            FirstHelloLine(speaker: .person, text: person.firstReply),
            FirstHelloLine(speaker: .person, text: message)
        ]
    }

    /// The call as it was, for the person's chat. After a message instead of a call,
    /// the chat has the message and no call.
    var call: FirstHelloCall {
        FirstHelloCall(
            person: person,
            lines: wasSentAsMessage ? [] : transcript,
            note: callNote,
            message: wasSentAsMessage ? whatsAppMessage : nil,
            end: .now,
            seconds: seconds
        )
    }

    /// What Equal will do from now on, in one line, for the ending.
    var promise: String {
        switch instructionID {
        case "callback": "If you miss \(person.name)'s call, Equal says you'll call back within the hour."
        case "urgent": "If you miss \(person.name)'s call, Equal checks if it can wait, and rings you again if it can't."
        default: "If you miss \(person.name)'s call, Equal takes a message and sends it to you straight away."
        }
    }

    /// How the call went, in general and in short. Not what was said.
    var callNote: String {
        "It was really nice talking to \(person.name), and the call went well."
    }

    /// The words of `callNote` that carry its warmth. The page lights them in the action colour.
    var callNoteWarm: String {
        "really nice"
    }

    /// Everything said on the call, for the recording on the summary.
    var fullCallText: String {
        let said = lines.map(\.text)
        return (said.isEmpty ? [greeting, person.firstReply, message] : said).joined(separator: " ")
    }

    var openNotes: [FirstHelloNote] {
        person.notes.filter { !passedNotes.contains($0.id) }
    }

    var message: String {
        person.message.firstHelloFilled(user: userName)
    }

    /// The call is done once the celebration has been reached.
    /// The person has been introduced to Equal, by a call or by a message. Either one
    /// finishes their card: a message is never followed by a request to call as well.
    var isIntroduced: Bool {
        step == .celebration || step == .message || step == .instruction || step == .done
    }

    /// The hello went as a WhatsApp message, so there was no call.
    private(set) var wasSentAsMessage = false

    /// How many steps the bar at the top counts. A call's way has four: the greeting,
    /// the call, its summary, the instruction. A message's way has three: the greeting,
    /// the message, the instruction.
    var storyCount: Int {
        wasSentAsMessage ? FirstHelloStep.storyCount - 1 : FirstHelloStep.storyCount
    }

    /// Which of those steps this is.
    var storyIndex: Int {
        guard wasSentAsMessage else { return step.storyIndex }
        return switch step {
        case .rehearsal: 0
        case .ringing, .live, .celebration, .message: 1
        case .instruction, .done: 2
        }
    }

    /// Where WhatsApp opens with the greeting written out, ready to send to anyone.
    var whatsAppLink: URL? {
        var link = URLComponents()
        link.scheme = "https"
        link.host = "wa.me"
        link.path = "/"
        link.queryItems = [URLQueryItem(name: "text", value: whatsAppMessage)]
        return link.url
    }

    init(userName: String, person: FirstHelloPerson, startingAt step: FirstHelloStep = .rehearsal) {
        self.userName = userName
        self.person = person
        self.step = step
        if step == .live || step == .ringing {
            Task { [weak self] in self?.startCall() }
        }
    }

    // MARK: - Greeting

    func setGreeting(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        ownGreetings[language] = trimmed.isEmpty || trimmed == suggestedGreeting ? nil : trimmed
        tapCount += 1
    }

    // MARK: - Call

    func startCall() {
        stopCall()
        lines = []
        moment = ""
        spokenWords = 0
        seconds = 0
        passedNotes = []
        queuedNote = nil
        hasJoined = false
        step = .ringing
        tapCount += 1
        callTask = Task { [weak self] in await self?.playCall() }
    }

    /// A note can be handed over at any point in the call; Equal says it at the next pause.
    func pass(_ note: FirstHelloNote) {
        guard step == .live, queuedNote == nil else { return }
        queuedNote = note
        passedNotes.append(note.id)
        tapCount += 1
    }

    /// Join: the user steps into the call. Simulated here; the script carries on.
    func joinCall() {
        guard step == .live, !hasJoined else { return }
        hasJoined = true
        landCount += 1
    }

    /// A note in the user's own words, typed into the composer.
    func passOwn(_ text: String) {
        guard step == .live, queuedNote == nil else { return }
        queuedNote = FirstHelloNote(
            id: UUID().uuidString,
            label: text,
            said: "\(userName) also says: \(text)",
            reply: "Okay. Tell \(userName) I heard that."
        )
        tapCount += 1
    }

    /// A voice note in this demo stands for the next suggested note.
    func passVoiceNote() {
        if let note = openNotes.first {
            pass(note)
        } else {
            passOwn("Talk soon.")
        }
    }

    func endCall() {
        stopCall()
        successCount += 1
        step = .celebration
    }

    func stopCall() {
        callTask?.cancel()
        clockTask?.cancel()
        callTask = nil
        clockTask = nil
    }

    // MARK: - Afterwards

    func rate(_ value: Int) {
        rating = value
        tapCount += 1
    }

    func showInstruction() {
        tapCount += 1
        step = .instruction
    }

    /// The instruction is set: on to the ending.
    func showDone() {
        landCount += 1
        step = .done
    }

    /// WhatsApp has opened with the greeting: the flow moves on, as it does after a call.
    func showMessageSent() {
        stopCall()
        wasSentAsMessage = true
        successCount += 1
        step = .message
    }

    func pick(_ instruction: FirstHelloInstruction) {
        guard !isInstructionSet else { return }
        instructionID = instruction.id
        tapCount += 1
    }

    func setInstruction() {
        guard !isInstructionSet else { return }
        isInstructionSet = true
        successCount += 1
    }

    // MARK: - Script

    private func playCall() async {
        guard await pause(Pace.ring) else { return }
        landCount += 1
        step = .live
        startClock()

        let name = person.name
        guard await say(.equal, greeting, during: "Saying hello from you"),
              await say(.person, person.firstReply, during: "\(name) is answering"),
              await say(.equal, person.explanation(from: userName), during: "Explaining how Equal picks up for you"),
              await passNotes(),
              await say(.person, message, during: "\(name) has something for you"),
              await pause(Pace.breath)
        else { return }
        endCall()
    }

    /// One note at a time, for as long as the user keeps passing them.
    private func passNotes() async -> Bool {
        while !openNotes.isEmpty || queuedNote != nil {
            guard let note = await waitForNote() else { break }
            guard await say(.equal, note.said.firstHelloFilled(user: userName), during: "Passing on your note"),
                  await say(.person, note.reply, during: "\(person.name) is answering")
            else { return false }
        }
        return !Task.isCancelled
    }

    private func say(_ speaker: FirstHelloSpeaker, _ text: String, during moment: String) async -> Bool {
        let line = FirstHelloLine(speaker: speaker, text: text)
        self.moment = moment
        lines.append(line)
        if arrivesWhole {
            spokenWords = line.words.count
            guard await pause(Pace.breath * 2) else { return false }
        } else {
            spokenWords = 0
            for count in 1 ... max(line.words.count, 1) {
                guard await pause(Pace.word) else { return false }
                spokenWords = count
            }
        }
        return await pause(Pace.breath)
    }

    private func waitForNote() async -> FirstHelloNote? {
        moment = "Anything to add? Tap a note below"
        var waited: Duration = .zero
        while queuedNote == nil, waited < Pace.noteWindow {
            guard await pause(Pace.noteTick) else { return nil }
            waited += Pace.noteTick
        }
        let note = queuedNote
        queuedNote = nil
        return note
    }

    private func startClock() {
        clockTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Pace.second)
                if Task.isCancelled {
                    return
                }
                self?.seconds += 1
            }
        }
    }

    /// False when the call was cancelled while waiting.
    private func pause(_ duration: Duration) async -> Bool {
        do {
            try await Task.sleep(for: duration)
            return !Task.isCancelled
        } catch {
            return false
        }
    }
}

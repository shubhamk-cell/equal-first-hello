//
//  FirstHelloGate.swift
//  EqualAI
//
//  LOCAL BUILD: the state behind the new-user experience ("First hello"). Off by
//  default, so nothing changes until the Developer switch in Settings turns it on.
//

import DesignSystem
import Observation
import SwiftUI

/// Where the first-hello cards live.
enum FirstHelloPhase: String {
    /// A new user's Home: the deck sits under the dashboard carousel.
    case deck
    /// Calls have started arriving: one card in the dashboard carousel opens the rest.
    case carousel
}

/// How the first-hello cards are laid out, on Home and over it. Chosen in Settings.
enum FirstHelloLayout: String, CaseIterable, Identifiable {
    /// The fanned stack: a swipe sends the front card to the back.
    case stack
    /// A looping carousel that moves on by itself, with a progress indicator under it.
    case carousel

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .stack: "Stack"
        case .carousel: "Carousel"
        }
    }
}

/// How each card is drawn. Chosen in Settings.
enum FirstHelloCardStyle: String, CaseIterable, Identifiable {
    /// A round photo with the words and the button centred under it.
    case classic
    /// A poster: the picture across the top, the words on the leading edge.
    case poster

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .classic: "Classic"
        case .poster: "Poster"
        }
    }
}

/// Decides where the cards show, which call is on the stage, and plays the moves
/// between states so Settings can show each one.
@MainActor
@Observable
final class FirstHelloGate {
    private enum Key {
        static let enabled = "first_hello_enabled"
        static let phase = "first_hello_phase"
        static let finished = "first_hello_finished"
        /// Also a launch argument for the Simulator: `-first_hello_layout carousel`.
        static let layout = "first_hello_layout"
        static let callHistory = "first_hello_call_history"
        static let cardStyle = "first_hello_card_style"
    }

    /// Launch arguments for the Simulator: `-firstHelloOn YES` turns the switch on,
    /// `-firstHelloStep <step>` opens Maa's call at one step.
    private enum Argument {
        static let enabled = "firstHelloOn"
        static let step = "firstHelloStep"
    }

    /// Pacing of the moves Settings can replay.
    private enum Beat {
        static let settle: Duration = .milliseconds(550)
        static let flight: Duration = .milliseconds(480)
    }

    static let shared = FirstHelloGate()

    /// The person whose call is on the stage; nil while Home is showing.
    var active: FirstHelloPerson?
    /// The remaining cards are open over Home.
    var isOverlayOpen = false

    var isEnabled: Bool {
        didSet {
            defaults.set(isEnabled, forKey: Key.enabled)
            if isEnabled {
                reset()
            } else {
                isOverlayOpen = false
            }
        }
    }

    private(set) var phase: FirstHelloPhase {
        didSet { defaults.set(phase.rawValue, forKey: Key.phase) }
    }

    /// People Equal has already said hello to.
    private(set) var finished: Set<String> {
        didSet { defaults.set(Array(finished), forKey: Key.finished) }
    }

    /// The layout of the cards. Remembered, and Home follows it straight away.
    var layout: FirstHelloLayout {
        didSet { defaults.set(layout.rawValue, forKey: Key.layout) }
    }

    /// How each card is drawn. Remembered, and the cards follow it straight away.
    var cardStyle: FirstHelloCardStyle {
        didSet { defaults.set(cardStyle.rawValue, forKey: Key.cardStyle) }
    }

    /// The user's answer to "may Equal see who you call most?": nil until they have
    /// answered. A stand-in for the real permission, which this build does not have.
    var sharesCallHistory: Bool? {
        didSet {
            if let sharesCallHistory {
                defaults.set(sharesCallHistory, forKey: Key.callHistory)
            } else {
                defaults.removeObject(forKey: Key.callHistory)
            }
        }
    }

    /// The onboarding's welcome is replaying over Home; the deck waits behind it.
    private(set) var isWelcoming = false
    /// The deck is on its way up into the carousel.
    private(set) var isMovingUp = false
    /// Bumped to deal the deck in again, to send Home to Chats, and when the card lands.
    private(set) var arrivalCount = 0
    private(set) var chatsRequestCount = 0
    private(set) var landingCount = 0
    /// Calls that have been made, by the id their chat goes by, so the chat page can show them.
    private(set) var calls: [String: FirstHelloCall] = [:]
    /// The chat to open in the Chats tab, and a count bumped each time one is asked for.
    private(set) var chatToOpen: ConversationTimelineRecord?
    private(set) var openChatCount = 0
    /// What the user told Equal to do when a first-hello person calls, by their chat's id.
    private(set) var instructions: [String: FirstHelloSavedInstruction] = [:]
    /// The call screen is on its way out to show a chat. A sheet the chat opens has to
    /// wait for it, or it is dropped.
    private(set) var isClearingCallScreen = false
    /// The flow is taking the user to a chat, one step at a time: back to Chats, into
    /// the conversation, then the instruction sheet. Each step waits for the one before.
    private(set) var isOpeningChat = false
    /// The last arrival the deck has played, so a tab switch does not replay it.
    var playedArrivalCount = 0

    /// The step a screenshot run asked for, if any.
    private(set) var launchStep: FirstHelloStep?

    private let defaults: UserDefaults
    private var scene: Task<Void, Never>?

    var remaining: [FirstHelloPerson] {
        FirstHelloPerson.all.filter { !finished.contains($0.id) }
    }

    var showsHomeDeck: Bool {
        isEnabled && phase == .deck && !remaining.isEmpty
    }

    /// The stack on a new user's Home: the people still to call, then Meet Your
    /// Assistant when the dashboard has it, then Invite a friend.
    func deck(assistant: FirstHelloPerson?) -> [FirstHelloPerson] {
        remaining + [assistant, .invite].compactMap { $0 }
    }

    var showsCarouselCard: Bool {
        isEnabled && (phase == .carousel || isMovingUp) && !remaining.isEmpty
    }

    var owesArrival: Bool {
        playedArrivalCount != arrivalCount
    }

    private init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isEnabled = defaults.bool(forKey: Key.enabled) || defaults.bool(forKey: Argument.enabled)
        phase = defaults.string(forKey: Key.phase).flatMap(FirstHelloPhase.init(rawValue:)) ?? .deck
        finished = Set(defaults.stringArray(forKey: Key.finished) ?? [])
        layout = defaults.string(forKey: Key.layout).flatMap(FirstHelloLayout.init(rawValue:)) ?? .stack
        sharesCallHistory = defaults.object(forKey: Key.callHistory) as? Bool
        cardStyle = defaults.string(forKey: Key.cardStyle).flatMap(FirstHelloCardStyle.init(rawValue:)) ?? .classic
        launchStep = defaults.string(forKey: Argument.step).flatMap(FirstHelloStep.init(rawValue:))
    }

    // MARK: - Calls

    /// A card's button: put that person's call on the stage.
    func start(_ person: FirstHelloPerson) {
        guard active == nil else { return }
        active = person
    }

    /// The stage closed. A finished call takes that person's card away; the first one
    /// also sends what is left up into the carousel, as a real call arriving would.
    func close(_ person: FirstHelloPerson, isCallDone: Bool) {
        active = nil
        launchStep = nil
        guard isCallDone else { return }
        finished.insert(person.id)
        if remaining.isEmpty {
            isOverlayOpen = false
        } else if phase == .deck {
            play { await self.moveUp() }
        }
    }

    /// "Add your own instruction": the person's own chat opens in the Chats tab, with the
    /// call in it, and the app's instruction sheet then opens over it.
    func openChat(for call: FirstHelloCall) {
        calls[call.callerId] = call
        var record = call.record
        // The app's own way into its instruction sheet: the chat opens on that action,
        // as it does from an instruction chip.
        record.entryPostCallAction = PostCallAction(
            rawType: PostCallActionType.instructAssistant.rawValue,
            label: "Add an instruction",
            rank: 1,
            oneLiner: nil,
            sheetTitle: "Instruction for \(call.person.name)"
        )
        record.entryChipSource = .timeline
        // A new arrival each time, so a chat that is already open still opens the sheet.
        record.arrivalId = UUID()
        chatToOpen = record
        isClearingCallScreen = active != nil
        isOpeningChat = true
        openChatCount += 1
    }

    /// The chat that was asked for, handed over once: the shell opens it when the Chats
    /// page has had its moment.
    func takeChatToOpen() -> ConversationTimelineRecord? {
        defer { chatToOpen = nil }
        return chatToOpen
    }

    /// The call screen has left the screen.
    func callScreenCleared() {
        isClearingCallScreen = false
    }

    /// The last step of the way to a chat: the conversation has opened, and its sheet
    /// waits here before it rises. It waits for the call screen to be gone (a sheet asked
    /// for while that is leaving is dropped; three seconds at most), then gives the
    /// conversation a beat to be seen, with its transcript and its summary. Every other
    /// chat in the app gets its sheet straight away.
    func callScreenGone() async {
        guard isOpeningChat else { return }
        isOpeningChat = false
        var checks = 0
        while isClearingCallScreen, checks < 60 {
            try? await Task.sleep(for: .milliseconds(50))
            checks += 1
        }
        isClearingCallScreen = false
        try? await Task.sleep(for: .milliseconds(1_100))
    }

    func save(_ instruction: FirstHelloSavedInstruction, for callerId: String) {
        instructions[callerId] = instruction
    }

    /// Home appeared on a screenshot run: open the step it asked for.
    func openLaunchStepIfAsked() {
        guard isEnabled, launchStep != nil, active == nil else { return }
        active = .maa
    }

    // MARK: - States, for Settings

    /// Onboarding just finished: all three cards, dealt in on Home.
    func onboardingFinished() {
        reset()
    }

    /// Settings: the moment after onboarding. The orb's welcome plays, then Home comes
    /// up with the deck dealing in.
    func replayArrival() {
        scene?.cancel()
        isOverlayOpen = false
        finished = []
        phase = .deck
        isWelcoming = true
        arrivalCount += 1
        chatsRequestCount += 1
    }

    /// The welcome has handed over to Home.
    func welcomeFinished() {
        withAnimation(DSMotion.emphasized) { isWelcoming = false }
    }

    /// Settings: a call comes in, the list starts to fill, and the deck goes up into
    /// the carousel as one card.
    func replayMoveUp() {
        isOverlayOpen = false
        if remaining.isEmpty {
            finished = []
        }
        phase = .deck
        playedArrivalCount = arrivalCount
        chatsRequestCount += 1
        play { await self.moveUp() }
    }

    /// Settings, and the carousel card: the cards still to do, over Home.
    func openRemaining() {
        if remaining.isEmpty {
            finished = []
        }
        guard phase == .carousel, !isOverlayOpen else {
            phase = .carousel
            chatsRequestCount += 1
            play { withAnimation(DSMotion.spring) { self.isOverlayOpen = true } }
            return
        }
    }

    func openOverlay() {
        withAnimation(DSMotion.spring) { isOverlayOpen = true }
    }

    func closeOverlay() {
        withAnimation(DSMotion.standard) { isOverlayOpen = false }
    }

    /// Settings: tick one person off, or bring everyone back.
    func toggleFinished(_ person: FirstHelloPerson) {
        if finished.contains(person.id) {
            finished.remove(person.id)
        } else {
            finished.insert(person.id)
        }
    }

    // MARK: - Moves

    private func reset() {
        finished = []
        sharesCallHistory = nil
        phase = .deck
        isOverlayOpen = false
        arrivalCount += 1
    }

    /// Runs one move after Home has had a beat to come on screen.
    private func play(_ move: @escaping @MainActor () async -> Void) {
        scene?.cancel()
        scene = Task {
            try? await Task.sleep(for: Beat.settle)
            if Task.isCancelled {
                return
            }
            await move()
        }
    }

    private func moveUp() async {
        guard phase == .deck, !remaining.isEmpty else { return }
        withAnimation(DSMotion.emphasized) { isMovingUp = true }
        try? await Task.sleep(for: Beat.flight)
        withAnimation(DSMotion.standard) {
            phase = .carousel
            isMovingUp = false
        }
        landingCount += 1
    }
}

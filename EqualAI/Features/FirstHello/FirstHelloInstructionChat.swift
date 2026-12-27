//
//  FirstHelloInstructionChat.swift
//  EqualAI
//
//  LOCAL BUILD: "Add your own instruction" opens the person's chat and, over it, the
//  app's own assistant sheet, the one a chat's instruction chip opens. That sheet talks
//  to the server, which knows nothing about a simulated call. This plays Equal's side
//  of it instead, in the frames the server would send: it asks what to do, turns the
//  answer into an instruction card, and saves it when the user confirms.
//

import Foundation
import Networking

/// An instruction the user gave for a first-hello person, and when.
struct FirstHelloSavedInstruction: Equatable {
    let text: String
    let date: Date
}

@MainActor
final class FirstHelloInstructionChat: AssistantChatServiceProtocol {
    weak var delegate: AssistantChatServiceDelegate?
    private(set) var isSessionOpen = false
    /// Nothing to rejoin: a retry starts the chat again.
    let canResume = false
    let chatSessionId: String? = "first-hello"

    private var callerId = ""
    /// What the user last asked for, waiting to be saved.
    private var draft = ""

    private static let action = PostCallActionType.instructAssistant.rawValue
    private static let editLabel = "Edit"

    private var name: String {
        FirstHelloGate.shared.calls[callerId]?.person.name ?? "them"
    }

    // MARK: - Starting

    func start(actionType _: String, callerId: String?, entryPoint _: AssistantChatEntryPoint) async {
        await open(callerId)
        ask("What should I do when \(name) calls and you can't pick up?")
    }

    func start(text: String, callerId: String?, entryPoint _: AssistantChatEntryPoint) async {
        await open(callerId)
        await propose(text)
    }

    func start(callerId: String?, entryPoint _: AssistantChatEntryPoint) async {
        await open(callerId)
    }

    func start(nudgeId _: String) async {
        await open(nil)
    }

    func start(actionType: String, nudgeId _: String, entryPoint: AssistantChatEntryPoint) async {
        await start(actionType: actionType, callerId: nil, entryPoint: entryPoint)
    }

    func start(actionType: String, preset _: AssistantChatPreset) async {
        await start(actionType: actionType, callerId: nil, entryPoint: .instructions)
    }

    func reconnect(resending _: String?) async {}

    func stop(userDismissed _: Bool) async {
        isSessionOpen = false
    }

    // MARK: - Turns

    func sendUserInput(_ text: String) async {
        // A card's Edit arrives as a turn of its own: ask what to change.
        if text.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(Self.editLabel) == .orderedSame {
            try? await Task.sleep(for: .milliseconds(500))
            ask("What should I do instead?")
        } else {
            await propose(text)
        }
    }

    func sendUserConfirm(fields _: [AssistantChatConfirmField]) async {
        try? await Task.sleep(for: .milliseconds(500))
        let saved = FirstHelloSavedInstruction(text: draft, date: .now)
        FirstHelloGate.shared.save(saved, for: callerId)
        delegate?.chatReceived(message(text: nil, card: card(
            state: "completed",
            title: "Instruction saved",
            body: "When \(name) calls: \(draft)"
        )))
        delegate?.chatConversationsUpdated(callerId: callerId)
        delegate?.chatSessionClosed(reason: "completed")
        isSessionOpen = false
    }

    /// Voice notes need the server to turn them into words, so the sheet is opened
    /// without them. These are here only to complete the protocol.
    func uploadVoiceClip(fileURL _: URL) async throws -> String {
        ""
    }

    func sendVoiceInput(objectKey _: String, durationSeconds _: Double) async {
        ask("I couldn't catch that. Type it for me?")
    }

    // MARK: - Script

    private func open(_ callerId: String?) async {
        self.callerId = callerId ?? ""
        try? await Task.sleep(for: .milliseconds(500))
        isSessionOpen = true
        delegate?.chatSessionReady(transcripts: [])
    }

    /// Equal asks, and offers three common answers to tap.
    private func ask(_ question: String) {
        delegate?.chatReceived(message(text: question, card: nil))
        delegate?.chatReceivedNudges([
            AssistantChatNudge(shortNudge: "Say I'll call back", detailedNudge: "Tell \(name) I'll call back as soon as I'm free."),
            AssistantChatNudge(shortNudge: "Take a message", detailedNudge: "Take a message from \(name) and send it to me right away."),
            AssistantChatNudge(shortNudge: "Ask if it's urgent", detailedNudge: "Ask \(name) if it's urgent, and alert me if it is.")
        ])
    }

    /// The user's words come back as an instruction to save or change.
    private func propose(_ text: String) async {
        draft = text.trimmingCharacters(in: .whitespacesAndNewlines)
        try? await Task.sleep(for: .milliseconds(700))
        delegate?.chatReceived(message(text: "Save this instruction?", card: card(
            state: "proposed",
            title: "When \(name) calls",
            body: draft,
            ctas: [
                AssistantChatCardCTA(subAction: "edit", ctaLabel: Self.editLabel),
                AssistantChatCardCTA(subAction: "confirm", ctaLabel: "Save")
            ]
        )))
    }

    private func message(text: String?, card: AssistantChatCard?) -> AssistantChatMessage {
        AssistantChatMessage(
            ordinal: nil,
            speaker: "AGENT",
            startTimestamp: .now,
            endTimestamp: nil,
            text: text,
            card: card,
            retryable: nil
        )
    }

    private func card(state: String, title: String, body: String, ctas: [AssistantChatCardCTA] = []) -> AssistantChatCard {
        AssistantChatCard(
            cardType: nil,
            actionType: Self.action,
            state: state,
            title: title,
            body: body,
            subText: nil,
            bullets: [],
            ctas: ctas,
            actionable: nil,
            datetime: nil,
            date: nil,
            startTime: nil,
            endTime: nil,
            name: nil,
            phone: nil,
            email: nil
        )
    }
}

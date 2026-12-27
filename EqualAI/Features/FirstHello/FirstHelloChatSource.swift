//
//  FirstHelloChatSource.swift
//  EqualAI
//
//  LOCAL BUILD: "Add your own instruction" opens the called person's own chat: the app's
//  real conversation page, pushed in the Chats tab like any other chat. A first-hello
//  call is simulated, so the server has nothing for that page to load. This hands the
//  page the call instead, in the shape the server would send it: an outbound call Equal
//  placed, with each side's turns and a short recap, and the instruction once one is
//  saved. Everything on the page is the app's own.
//

import DomainModels
import Foundation
import Networking

/// One simulated call, kept so the person's chat can show it.
struct FirstHelloCall {
    let person: FirstHelloPerson
    let lines: [FirstHelloLine]
    /// Equal's short word on how the call went.
    let note: String
    /// The hello as it went on WhatsApp, when it went as a message and there was no call.
    var message: String?
    let end: Date
    let seconds: Int

    /// The id the person's chat goes by. First-hello chats are told apart by this prefix.
    static let prefix = "first-hello-"

    var callerId: String {
        Self.prefix + person.id
    }

    /// What the app's navigation needs to open the chat.
    var record: ConversationTimelineRecord {
        ConversationTimelineRecord(
            callerId: callerId,
            callerPhoneNo: "",
            isAssistant: false,
            callerName: person.name,
            sessionId: callerId,
            conversationType: .outboundCall
        )
    }

    /// The message that went on WhatsApp, as the card a chat keeps for a sent WhatsApp.
    private var messageCard: [CompletedActionCard] {
        guard let message else { return [] }
        return [
            CompletedActionCard(
                id: callerId + "-whatsapp",
                kind: .whatsApp,
                actionType: PostCallActionType.replyWhatsapp.rawValue,
                completedAt: end,
                title: "WhatsApp · sent",
                body: message,
                subText: nil,
                bullets: [],
                ctas: [],
                chatSessionId: nil,
                name: nil,
                phone: nil,
                callSessionId: nil,
                callStatus: nil
            )
        ]
    }

    /// The call as a page of the chat's timeline. Each turn gets its own second, so the
    /// rows keep their order and their identity. A hello that went as a message has no
    /// call to show: the page has the message's card instead.
    func page(cards: [CompletedActionCard]) throws -> TimelinePage {
        guard message == nil else {
            return FirstHelloCall.page(records: [], cards: messageCard + cards, name: person.name, calls: 0)
        }
        let length = max(seconds, lines.count + 2)
        let start = end.addingTimeInterval(-Double(length))
        let gap = Double(length) / Double(lines.count + 1)
        let turns = lines.enumerated().map { index, line in
            let time = start.addingTimeInterval(gap * Double(index + 1))
            return CallEvent(
                audioUrl: nil,
                callEventType: "SPOKEN",
                metadata: nil,
                ordinal: index,
                // Equal's voice on a call is the agent; the person it rang is the caller.
                speaker: line.speaker == .equal ? "AGENT" : "CALLER",
                startTime: time,
                state: "COMPLETED",
                text: line.text,
                updatedAt: time
            )
        }
        let after = end.addingTimeInterval(1)
        let recap = CallEvent(
            audioUrl: nil,
            callEventType: "SUMMARY",
            metadata: nil,
            ordinal: lines.count,
            speaker: "SYSTEM",
            startTime: after,
            state: "COMPLETED",
            text: note,
            updatedAt: after
        )
        // The record has no initialiser of its own outside its package, so it is made
        // the way the server's would be: encoded, then decoded.
        let wire = Wire(
            sessionId: callerId,
            conversationType: "outbound_call",
            callEndTime: end,
            callStartTime: start,
            callStatus: "COMPLETED",
            duration: length,
            duringCallEvents: turns,
            postCallEvents: [recap]
        )
        let call = try JSONDecoder().decode(ConversationRecord.self, from: JSONEncoder().encode(wire))
        return FirstHelloCall.page(records: [call], cards: cards, name: person.name, calls: 1)
    }

    /// A page of the person's chat with these calls and cards on it.
    static func page(records: [ConversationRecord], cards: [CompletedActionCard], name: String, calls: Int) -> TimelinePage {
        TimelinePage(
            records: records,
            completedActionCards: cards,
            droppedActionCards: [],
            cardsTruncated: false,
            callerInfo: CallerInfo(callerAvatar: nil, callerCategory: "", callerName: name, callerPhoneNo: ""),
            nextCursor: "",
            totalCallCount: calls,
            postCallActions: nil
        )
    }

    /// The fields of a call record, under the names the record reads them by.
    private struct Wire: Encodable {
        let sessionId: String
        let conversationType: String
        let callEndTime: Date
        let callStartTime: Date
        let callStatus: String
        let duration: Int
        let duringCallEvents: [CallEvent]
        let postCallEvents: [CallEvent]
    }
}

/// Stands in for the server for a first-hello chat: it serves the simulated call, and
/// answers the page's other calls without sending anything.
@MainActor
final class FirstHelloChatSource: FetchTimelineUseCase, UpdateReadStateUseCase, MuteCallerUseCase {
    private let callerId: String
    /// The call has been handed over once, so a second first-page request is not a second call.
    private var hasServedCall = false

    /// Nil for every chat but a first-hello one, which leaves the app's own in place.
    init?(callerId: String) {
        guard callerId.hasPrefix(FirstHelloCall.prefix) else { return nil }
        self.callerId = callerId
    }

    /// The instruction the user saved for this person, as the card a chat shows for it.
    private var cards: [CompletedActionCard] {
        guard let saved = FirstHelloGate.shared.instructions[callerId] else { return [] }
        let name = FirstHelloGate.shared.calls[callerId]?.person.name ?? ""
        return [
            CompletedActionCard(
                id: callerId + "-instruction",
                kind: .instruction,
                actionType: PostCallActionType.instructAssistant.rawValue,
                completedAt: saved.date,
                title: "Instruction saved",
                body: "When \(name) calls: \(saved.text)",
                subText: nil,
                bullets: [],
                ctas: [],
                chatSessionId: nil,
                name: nil,
                phone: nil,
                callSessionId: nil,
                callStatus: nil
            )
        ]
    }

    /// The whole call on the first load. Older pages have nothing more to give, and an
    /// "anything new since?" check brings only a newly saved instruction.
    func execute(callerId: String, cursor: String?, limit _: Int, since: Date?, cardsSince _: Date?) async throws -> TimelinePage {
        let call = FirstHelloGate.shared.calls[callerId]
        let isFirstPage = since == nil && (cursor == nil || (cursor?.isEmpty == true && !hasServedCall))
        guard let call, isFirstPage else {
            return FirstHelloCall.page(
                records: [],
                cards: since == nil ? [] : cards,
                name: call?.person.name ?? "",
                calls: call == nil ? 0 : 1
            )
        }
        hasServedCall = true
        return try call.page(cards: cards)
    }

    func execute(callerId _: String) async throws -> ReadStateResult {
        ReadStateResult(success: true, appUnreadTotal: nil, updatedAt: .now)
    }

    func execute(callerId _: String, phoneNumber _: String, mute _: Bool) async throws -> String {
        ""
    }
}

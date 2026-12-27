//
//  FirstHelloChooser.swift
//  EqualAI
//
//  LOCAL BUILD: what a card's button leads to before anything is called. A favourite
//  has to be picked first, and before the picker Equal asks, each time, whether it may see who
//  the user calls most, so it can suggest them: the card says what the user gets, and
//  the ask is Android's own permission dialog. Invite a friend opens the share sheet.
//  Both layouts of the cards use this, so they behave the same.
//

import DesignSystem
import SwiftUI

/// Holds which of the sheets a card has opened.
@MainActor
@Observable
final class FirstHelloChooser {
    /// The card Equal is asking about call history for.
    var asking: FirstHelloPerson?
    /// The card whose person is being picked from contacts.
    var picking: FirstHelloPerson?
    /// Invite a friend's share sheet is up.
    var isSharing = false
    /// The picker to open once the question has gone away.
    private var next: FirstHelloPerson?

    /// Something of the cards' is open over them.
    var isBusy: Bool {
        asking != nil || picking != nil || isSharing
    }

    /// A card's button was tapped.
    func choose(_ card: FirstHelloPerson, onChoose: (FirstHelloPerson) -> Void) {
        switch card.kind {
        case .invite:
            isSharing = true
        case .favourites where card.needsContact:
            // Asked every time the card is used, so the permission dialog is always there
            // to be seen. The answer still decides what the picker suggests.
            still { asking = card }
        case .call, .favourites, .assistant:
            if card.needsContact {
                picking = card
            } else {
                onChoose(card)
            }
        }
    }

    /// The user answered. Either way the picker comes next: with suggestions, or without.
    /// Put away without an answer, nothing follows and the question is asked again next time.
    func answer(_ shares: Bool?) {
        if let shares {
            FirstHelloGate.shared.sharesCallHistory = shares
            next = asking
        }
        still { asking = nil }
    }

    /// The dialog fades by itself, so the screen that carries it changes without moving.
    private func still(_ change: () -> Void) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction, change)
    }

    /// The question has left the screen, so the picker can come up.
    func questionClosed() {
        picking = next
        next = nil
    }
}

/// What a card can open: the call history question (Android's permission dialog), the
/// contact picker and the invite share.
struct FirstHelloChoiceSheets: ViewModifier {
    @Bindable var chooser: FirstHelloChooser
    let onChoose: (FirstHelloPerson) -> Void

    /// The invite words and link the Settings invite card shares.
    private var invite: String {
        SettingsConfig.default.inviteFriend.inviteMessage(websiteURL: AppInfoConfig.default.urls.inviteUrl)
    }

    func body(content: Content) -> some View {
        content
            // Android's own permission dialog: a card over the dimmed screen, tab bar included.
            .fullScreenCover(item: $chooser.asking, onDismiss: { chooser.questionClosed() }) { _ in
                FirstHelloPermissionDialog { chooser.answer($0) }
                    .presentationBackground(.clear)
            }
            .sheet(item: $chooser.picking) { card in
                FirstHelloContactPicker(person: card) { contact in onChoose(card.with(contact)) }
            }
            .sheet(isPresented: $chooser.isSharing) {
                ActivityView(activityItems: [invite])
                    .presentationDetents([.medium, .large])
            }
    }
}

extension View {
    func firstHelloChoiceSheets(_ chooser: FirstHelloChooser, onChoose: @escaping (FirstHelloPerson) -> Void) -> some View {
        modifier(FirstHelloChoiceSheets(chooser: chooser, onChoose: onChoose))
    }
}

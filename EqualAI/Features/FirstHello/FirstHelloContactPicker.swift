//
//  FirstHelloContactPicker.swift
//  EqualAI
//
//  LOCAL BUILD: friends and favourites cannot be guessed, so the user picks one. A
//  sheet with search, the people called most as a row of faces when Equal may know
//  them, then everyone by name; a contact with two numbers asks which to call. Sample
//  contacts stand in for the phone's own.
//

import DesignSystem
import SwiftUI

struct FirstHelloContactPicker: View {
    @Environment(\.dismiss) private var dismiss

    /// The card this is for: its words name what is being picked.
    let person: FirstHelloPerson
    let onPick: (FirstHelloContact) -> Void

    @State private var query = ""
    @State private var chosen: FirstHelloContact?
    @State private var number: String?
    @FocusState private var isSearching: Bool
    // Heights of the sheet's parts, so it is only as tall as the list needs.
    @State private var topHeight: CGFloat = 0
    @State private var listHeight: CGFloat = 0
    @State private var buttonHeight: CGFloat = 0

    /// How far the close button's 44 tap area reaches past its 32 circle, on each side.
    private static let closeOverhang = (DSSize.control.minimumTapTarget - DSSize.fixed.pt32) / 2

    /// Sheet close sits 16 from the top and the side of the sheet, measured to its circle,
    /// so its tap area starts this far in.
    private static let closeInset = DSLayout.screenMargin - closeOverhang

    /// The system's grabber takes the first 10 of a sheet: 5 down, and 5 tall.
    private static let grabber = DSSpacing.small + DSSpacing.xxs

    /// The DS sheet's own spaces that the app has no name for yet: 24 under the grabber
    /// to the first element (sheet-top), and 24 from the content to its action (block-gap).
    private static let sheetTop = DSSpacing.large
    private static let blockGap = DSSpacing.large

    /// The room round a photo in the faces row for the ring that marks the chosen one.
    private static let ringRoom = DSSpacing.xxs + DSStroke.thick

    /// A title stops 64 short of the trailing edge while Sheet close shows, so the two never meet.
    private static let titleReserve = DSSize.fixed.pt64 - DSLayout.sheetMargin

    /// The measured parts, the gaps between them, and the 8 kept above the home indicator.
    private var contentHeight: CGFloat {
        topHeight + DSSpacing.medium + listHeight + Self.blockGap + buttonHeight + AdaptiveSheetMetrics.bottomInset
    }

    private var matches: [FirstHelloContact] {
        let text = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !text.isEmpty else { return FirstHelloContact.samples }
        return FirstHelloContact.samples.filter { contact in
            contact.name.lowercased().contains(text) || contact.numbers.contains { $0.replacingOccurrences(of: " ", with: "").contains(text) }
        }
    }

    /// The people the user calls most, when they have let Equal see that.
    private var suggested: [FirstHelloContact] {
        guard FirstHelloGate.shared.sharesCallHistory == true else { return [] }
        return FirstHelloContact.mostCalled.filter { contact in matches.contains { $0.id == contact.id } }
    }

    /// Everyone else, so nobody is listed twice.
    private var others: [FirstHelloContact] {
        matches.filter { contact in !suggested.contains { $0.id == contact.id } }
    }

    private var canCall: Bool {
        guard let chosen else { return false }
        return chosen.numbers.count == 1 || number != nil
    }

    /// The DS sheet, in its order: grabber, title, content, action. The title starts 24
    /// under the grabber on the sheet margin; Sheet close sits by itself in the top
    /// trailing corner, 16 from the top and the side, as on every content sheet.
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: DSSpacing.medium) {
                Text("Choose a favourite")
                    .dsText(role: .sheetTitle)
                    .foregroundStyle(DSColors.text.primary)
                    .padding(.trailing, Self.titleReserve)
                search
            }
            .padding(.top, Self.grabber + Self.sheetTop)
            .padding(.horizontal, DSLayout.sheetMargin)
            .firstHelloHeight($topHeight)
            ScrollView {
                // Sections sit a section's space apart (32).
                VStack(alignment: .leading, spacing: DSLayout.sectionSpacing) {
                    if matches.isEmpty {
                        noMatch
                            .padding(.horizontal, DSLayout.sheetMargin)
                    }
                    // With call history shared, the people called most come first.
                    mostCalled
                    // One list for everyone else, by name: no section of favourites.
                    section("All contacts", others.sorted { $0.name < $1.name })
                }
                .firstHelloHeight($listHeight)
            }
            .scrollDismissesKeyboard(.interactively)
            .padding(.top, DSSpacing.medium)
            Button {
                guard let chosen else { return }
                onPick(chosen)
                dismiss()
            } label: {
                Label(chosen.map { "Call \($0.firstName)" } ?? "Pick someone to call", dsIcon: .call)
            }
            .buttonStyle(.primary)
            .disabled(!canCall)
            .firstHelloHeight($buttonHeight)
            .padding(.top, Self.blockGap)
            .padding(.horizontal, DSLayout.sheetMargin)
        }
        // Every part keeps the sheet margin at the sides, the action included. The list
        // itself runs edge to edge, so the row of faces can scroll under both edges.
        .padding(.bottom, AdaptiveSheetMetrics.bottomInset)
        .frame(maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .topTrailing) {
            FirstHelloCloseButton { dismiss() }
                .padding(.top, Self.closeInset)
                .padding(.trailing, Self.closeInset)
        }
        .background(DSColors.background.sheet)
        .firstHelloFittedSheet(contentHeight: contentHeight)
        .sensoryFeedback(.selection, trigger: chosen)
        .sensoryFeedback(.selection, trigger: number)
    }

    /// The DS Field, for search: a 48 capsule on bg/raised with its edge, a 20 leading
    /// icon, the input role, and the placeholder in its own colour.
    private var search: some View {
        HStack(spacing: DSSpacing.small) {
            Image(dsIcon: .search)
                .resizable()
                .scaledToFit()
                .frame(width: DSSize.icon.medium, height: DSSize.icon.medium)
                .foregroundStyle(DSColors.text.secondary)
            TextField(
                "",
                text: $query,
                prompt: Text("Search contacts or numbers").foregroundStyle(DSColors.text.placeholder)
            )
            .dsText(role: .input)
            .foregroundStyle(DSColors.text.primary)
            .focused($isSearching)
            .autocorrectionDisabled()
        }
        .padding(.horizontal, DSSpacing.medium)
        .frame(minHeight: DSSize.fixed.pt48)
        .background(DSColors.background.raised, in: .capsule)
        .overlay {
            // Focus is shown in the action colour.
            Capsule().strokeBorder(isSearching ? DSColors.text.action : DSColors.stroke.medium, lineWidth: DSStroke.thin)
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ contacts: [FirstHelloContact]) -> some View {
        if !contacts.isEmpty {
            VStack(alignment: .leading, spacing: DSLayout.sectionHeaderGap) {
                Text(verbatim: title)
                    .dsText(role: .sectionHeader)
                    .foregroundStyle(DSColors.text.secondary)
                VStack(spacing: 0) {
                    ForEach(Array(contacts.enumerated()), id: \.element.id) { index, contact in
                        if index > 0 {
                            // The divider starts where the text does: row padding, avatar, gap.
                            Rectangle()
                                .fill(DSColors.stroke.medium)
                                .frame(height: DSStroke.hairline)
                                .padding(.leading, DSLayout.rowPadding + DSLayout.rowAvatar + DSLayout.rowGap)
                        }
                        row(contact)
                    }
                }
                .background(DSColors.background.raised, in: .rect(cornerRadius: DSLayout.cardRadius))
                .overlay {
                    RoundedRectangle(cornerRadius: DSLayout.cardRadius)
                        .strokeBorder(DSColors.stroke.subtle, lineWidth: DSStroke.thin)
                }
            }
            .padding(.horizontal, DSLayout.sheetMargin)
        }
    }

    /// The people called most, laid out as the app's search page lays out its recent
    /// searches: a row that scrolls sideways, each person a 56 photo with their name
    /// under it, 12 apart. A tap chooses them, shown by a ring in the action colour. If
    /// the chosen one has two numbers, the question of which to call comes under the row.
    @ViewBuilder
    private var mostCalled: some View {
        if !suggested.isEmpty {
            VStack(alignment: .leading, spacing: DSLayout.sectionHeaderGap) {
                Text("You call them most")
                    .dsText(role: .sectionHeader)
                    .foregroundStyle(DSColors.text.secondary)
                    .padding(.horizontal, DSLayout.sheetMargin)
                ScrollView(.horizontal, showsIndicators: false) {
                    // Photos sit 12 apart and start on the sheet margin, as in the search
                    // page's row; the ring's own room is taken out of both.
                    HStack(alignment: .top, spacing: DSLayout.cardSpacing - Self.ringRoom * 2) {
                        ForEach(suggested) { contact in
                            face(contact)
                        }
                    }
                    .padding(.horizontal, DSLayout.sheetMargin - Self.ringRoom)
                }
                if let chosen, chosen.numbers.count > 1, suggested.contains(chosen) {
                    whichNumber(for: chosen)
                        .padding(.horizontal, DSLayout.sheetMargin)
                        .transition(.opacity)
                }
            }
        }
    }

    /// One person in the row: the photo (or their initials), then the first name.
    private func face(_ contact: FirstHelloContact) -> some View {
        let isChosen = chosen == contact
        return Button {
            withAnimation(DSMotion.springSnappy) {
                chosen = isChosen ? nil : contact
                number = nil
            }
            isSearching = false
        } label: {
            VStack(spacing: DSSpacing.small) {
                DSContactAvatarView(content: avatar(of: contact), size: DSSize.fixed.pt56)
                    // A little air between the photo and the ring that marks the chosen one.
                    .padding(Self.ringRoom)
                    .overlay {
                        Circle().strokeBorder(isChosen ? DSColors.button.primary : .clear, lineWidth: DSStroke.thick)
                    }
                Text(verbatim: contact.firstName)
                    .dsText(role: .caption)
                    .foregroundStyle(DSColors.text.primary)
                    .lineLimit(1)
                    .frame(maxWidth: DSSize.fixed.pt64)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(contact.name), called \(contact.callsThisMonth) times this month")
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    /// A contact's photo when they have one, their initials when they do not.
    private func avatar(of contact: FirstHelloContact) -> DSContactAvatarContent {
        contact.photo.map { .photo(UIImage(resource: $0)) } ?? .initials(contact.initials)
    }

    /// Under the name: how often they are called, when Equal may know; else the number.
    private func detail(for contact: FirstHelloContact) -> String {
        if FirstHelloGate.shared.sharesCallHistory == true, contact.callsThisMonth > 0 {
            return "You called \(contact.callsThisMonth) times this month"
        }
        return contact.numbers.count > 1 ? "\(contact.numbers.count) numbers" : contact.numbers[0]
    }

    private func row(_ contact: FirstHelloContact) -> some View {
        let isChosen = chosen == contact
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(DSMotion.springSnappy) {
                    chosen = isChosen ? nil : contact
                    number = nil
                }
                isSearching = false
            } label: {
                HStack(spacing: DSLayout.rowGap) {
                    DSContactAvatarView(content: avatar(of: contact), size: DSLayout.rowAvatar)
                    VStack(alignment: .leading, spacing: DSLayout.rowTextGap) {
                        Text(verbatim: contact.name)
                            .dsText(role: .rowTitle)
                            .foregroundStyle(DSColors.text.primary)
                        Text(verbatim: detail(for: contact))
                            .dsText(role: .rowDetail)
                            .foregroundStyle(DSColors.text.secondary)
                    }
                    Spacer(minLength: 0)
                    FirstHelloRadio(isOn: isChosen)
                }
                .padding(DSLayout.rowPadding)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isChosen ? .isSelected : [])
            // Two numbers: ask which one, right under the name.
            if isChosen, contact.numbers.count > 1 {
                whichNumber(for: contact)
                    .padding([.horizontal, .bottom], DSLayout.rowPadding)
                    .transition(.opacity)
            }
        }
    }

    /// Which of a contact's numbers Equal should call.
    private func whichNumber(for contact: FirstHelloContact) -> some View {
        VStack(alignment: .leading, spacing: DSSpacing.small) {
            Text("\(contact.firstName) has \(contact.numbers.count) numbers. Which one should Equal call?")
                .dsText(role: .helper)
                .foregroundStyle(DSColors.text.secondary)
            ForEach(contact.numbers, id: \.self) { option in
                Button {
                    withAnimation(DSMotion.springSnappy) { number = option }
                } label: {
                    HStack {
                        Text(verbatim: option)
                            .dsText(role: .rowTitle)
                            .monospacedDigit()
                            .foregroundStyle(DSColors.text.primary)
                        Spacer()
                        FirstHelloRadio(isOn: number == option)
                    }
                    .padding(.horizontal, DSSpacing.compact)
                    .frame(minHeight: DSSize.control.minimumTapTarget)
                    .background(DSColors.fill.subtle, in: .rect(cornerRadius: DSRadius.s))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(number == option ? .isSelected : [])
            }
        }
    }

    /// The DS State, Kind Empty, Size Inline: a 24 icon in a 64 tile, then the words,
    /// centred, with the card's padding above and below.
    private var noMatch: some View {
        VStack(spacing: DSLayout.titleGap) {
            Image(dsIcon: .search)
                .resizable()
                .scaledToFit()
                .frame(width: DSSize.icon.large, height: DSSize.icon.large)
                .foregroundStyle(DSColors.text.secondary)
                .frame(width: DSSize.fixed.pt64, height: DSSize.fixed.pt64)
                .background(DSColors.fill.subtle, in: .rect(cornerRadius: DSLayout.cardRadius))
                .padding(.bottom, DSSpacing.small)
            Text("No one matches “\(query)”")
                .dsText(role: .cardTitle)
                .foregroundStyle(DSColors.text.primary)
            Text("Try a name or a number.")
                .dsText(role: .body)
                .foregroundStyle(DSColors.text.secondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, DSLayout.cardPadding)
    }
}

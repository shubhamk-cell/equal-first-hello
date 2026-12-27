//
//  FirstHelloDeveloperCard.swift
//  EqualAI
//
//  LOCAL BUILD: the Developer controls in Settings for the new-user experience. Each
//  row goes to Chats and shows one state or plays one move.
//

import DesignSystem
import SwiftUI

struct FirstHelloDeveloperCard: View {
    @Bindable private var gate = FirstHelloGate.shared

    var body: some View {
        SettingsGroupCard {
            DSToggleRow(
                "New-user Home",
                detail: "Chats shows the first-hello cards",
                isOn: $gate.isEnabled
            )
            Group {
                SettingsRowDivider()
                layout
                SettingsRowDivider()
                cardStyle
                SettingsRowDivider()
                row("Right after onboarding", "The cards are dealt onto Chats") { gate.replayArrival() }
                SettingsRowDivider()
                row("A call comes in", "The deck goes up into the carousel as one card") { gate.replayMoveUp() }
                SettingsRowDivider()
                row("Open the remaining cards", "The carousel card opens them over Chats") { gate.openRemaining() }
                SettingsRowDivider()
                people
            }
            .disabled(!gate.isEnabled)
            .opacity(gate.isEnabled ? DSOpacity.full : DSOpacity.disabled)
        }
    }

    /// How the cards are laid out: the fanned stack, or the looping carousel.
    private var layout: some View {
        VStack(alignment: .leading, spacing: DSSpacing.small) {
            VStack(alignment: .leading, spacing: DSLayout.rowTextGap) {
                Text("Card layout")
                    .dsText(role: .rowTitle)
                    .foregroundStyle(DSColors.text.primary)
                Text("A fanned stack, or a carousel that loops")
                    .dsText(role: .rowDetail)
                    .foregroundStyle(DSColors.text.secondary)
            }
            HStack(spacing: DSSpacing.small) {
                ForEach(FirstHelloLayout.allCases) { option in
                    let isOn = gate.layout == option
                    Button {
                        gate.layout = option
                    } label: {
                        Text(verbatim: option.title)
                            .dsText(role: .chip)
                            .foregroundStyle(isOn ? DSColors.text.onAction : DSColors.text.primary)
                            .padding(.horizontal, DSSpacing.medium)
                            .frame(minHeight: DSSize.control.minimumTapTarget)
                            .background(isOn ? DSColors.button.primary : DSColors.fill.subtle, in: .capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
        .padding(.vertical, DSLayout.rowPadding)
    }

    /// How each card is drawn: the round photo, or the poster.
    private var cardStyle: some View {
        VStack(alignment: .leading, spacing: DSSpacing.small) {
            VStack(alignment: .leading, spacing: DSLayout.rowTextGap) {
                Text("Card style")
                    .dsText(role: .rowTitle)
                    .foregroundStyle(DSColors.text.primary)
                Text("A round photo, or a poster with the picture across the top")
                    .dsText(role: .rowDetail)
                    .foregroundStyle(DSColors.text.secondary)
            }
            HStack(spacing: DSSpacing.small) {
                ForEach(FirstHelloCardStyle.allCases) { option in
                    let isOn = gate.cardStyle == option
                    Button {
                        gate.cardStyle = option
                    } label: {
                        Text(verbatim: option.title)
                            .dsText(role: .chip)
                            .foregroundStyle(isOn ? DSColors.text.onAction : DSColors.text.primary)
                            .padding(.horizontal, DSSpacing.medium)
                            .frame(minHeight: DSSize.control.minimumTapTarget)
                            .background(isOn ? DSColors.button.primary : DSColors.fill.subtle, in: .capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
        .padding(.vertical, DSLayout.rowPadding)
    }

    /// Who Equal has already called: tap a name to tick it off or bring it back.
    private var people: some View {
        VStack(alignment: .leading, spacing: DSSpacing.small) {
            Text("Already called")
                .dsText(role: .rowTitle)
                .foregroundStyle(DSColors.text.primary)
            HStack(spacing: DSSpacing.small) {
                ForEach(FirstHelloPerson.all) { person in
                    let isDone = gate.finished.contains(person.id)
                    Button {
                        gate.toggleFinished(person)
                    } label: {
                        Text(verbatim: person.name)
                            .dsText(role: .chip)
                            .foregroundStyle(isDone ? DSColors.text.onAction : DSColors.text.primary)
                            .padding(.horizontal, DSSpacing.medium)
                            .frame(minHeight: DSSize.control.minimumTapTarget)
                            .background(isDone ? DSColors.button.primary : DSColors.fill.subtle, in: .capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isDone ? .isSelected : [])
                }
            }
        }
        .padding(.vertical, DSLayout.rowPadding)
    }

    private func row(_ title: String, _ detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: DSLayout.rowGap) {
                VStack(alignment: .leading, spacing: DSLayout.rowTextGap) {
                    Text(verbatim: title)
                        .dsText(role: .rowTitle)
                        .foregroundStyle(DSColors.text.primary)
                    Text(verbatim: detail)
                        .dsText(role: .rowDetail)
                        .foregroundStyle(DSColors.text.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(dsIcon: .play)
                    .dsText(role: .rowTitle)
                    .foregroundStyle(DSColors.text.action)
            }
            .padding(.vertical, DSLayout.rowPadding)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

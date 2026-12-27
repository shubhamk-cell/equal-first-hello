//
//  FirstHelloPermissionDialog.swift
//  EqualAI
//
//  LOCAL BUILD: the call history ask, drawn the way Android asks for a permission. Only
//  Android has this permission, so this is the dialog a user there would see: a centred
//  card over a dimmed screen, the permission's icon, "Allow Equal to access your phone
//  call logs?", and the two answers stacked. A stand-in: nothing is read here, "Allow"
//  only switches the suggestions on.
//

import DesignSystem
import SwiftUI

/// equal-ds-new: Android permission dialog (a system surface, mocked). The card takes
/// the DS Dialog's surface, radius and margins; the stacked, joined answers are Android's
/// own, so D22's Primary + Text does not apply to them. One line under the question
/// says what the user gets. The real dialog cannot carry it: on Android that line
/// belongs on the screen that leads to the dialog.
struct FirstHelloPermissionDialog: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// `true` for Allow, `false` for Don't allow, nil when dismissed without an answer.
    let onAnswer: (Bool?) -> Void

    @State private var isShown = false

    var body: some View {
        ZStack {
            DSColors.background.overlay
                .ignoresSafeArea()
                .opacity(isShown ? DSOpacity.full : DSOpacity.hidden)
                // As on Android: a tap outside puts the question away, unanswered.
                .onTapGesture { leave(with: nil) }
                .accessibilityHidden(true)
            card
                .scaleEffect(isShown || reduceMotion ? 1 : 0.9)
                .opacity(isShown ? DSOpacity.full : DSOpacity.hidden)
        }
        .onAppear {
            withAnimation(DSMotion.decelerate(DSMotion.duration.standard)) { isShown = true }
        }
    }

    private var card: some View {
        VStack(spacing: DSSpacing.large) {
            VStack(spacing: DSSpacing.medium) {
                Image(dsIcon: .call)
                    .resizable()
                    .scaledToFit()
                    .frame(width: DSSize.icon.large, height: DSSize.icon.large)
                    .foregroundStyle(DSColors.text.action)
                    .accessibilityHidden(true)
                VStack(spacing: DSLayout.titleGap) {
                    Text("Allow Equal to access your phone call logs?")
                        .dsText(role: .sheetTitle)
                        .foregroundStyle(DSColors.text.primary)
                    Text("Equal uses them to suggest the people you call most. It sees who and how often, never what was said.")
                        .dsText(role: .description)
                        .foregroundStyle(DSColors.text.secondary)
                }
                .multilineTextAlignment(.center)
            }
            // Android's answers: full width, stacked, joined into one block.
            VStack(spacing: DSSpacing.xxs) {
                answer("Allow", isFirst: true) { leave(with: true) }
                answer("Don't allow", isFirst: false) { leave(with: false) }
            }
        }
        .padding(DSSpacing.large)
        .frame(maxWidth: DSSize.fixed.pt360)
        .background(DSColors.background.surface, in: .rect(cornerRadius: DSLayout.sheetRadius))
        .padding(.horizontal, DSSpacing.xl)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    /// One of the joined answers: the outer corners are round, the inner ones nearly square.
    private func answer(_ title: String, isFirst: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .dsText(role: .button)
                .foregroundStyle(DSColors.text.action)
                .frame(maxWidth: .infinity)
                .frame(height: DSSize.fixed.pt52)
                .background(
                    DSColors.fill.brandSubtle,
                    in: .rect(
                        topLeadingRadius: isFirst ? DSRadius.m : DSRadius.xs,
                        bottomLeadingRadius: isFirst ? DSRadius.xs : DSRadius.m,
                        bottomTrailingRadius: isFirst ? DSRadius.xs : DSRadius.m,
                        topTrailingRadius: isFirst ? DSRadius.m : DSRadius.xs
                    )
                )
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// The card fades out, then the answer is handed over.
    private func leave(with answer: Bool?) {
        guard isShown else { return }
        withAnimation(DSMotion.quick) { isShown = false }
        Task {
            try? await Task.sleep(for: .milliseconds(180))
            onAnswer(answer)
        }
    }
}

//
//  FirstHelloMessageSentView.swift
//  EqualAI
//
//  LOCAL BUILD: the hello went as a WhatsApp message instead of a call. This is where
//  the flow picks up when the user comes back from WhatsApp. The page is about one
//  thing, the hello on its way: a picture of it, a title, a line, and the way to send
//  it again. The message itself is not repeated: the user has just written it off. The
//  call is never asked for again: a message counts as the introduction as a call does.
//

import DesignSystem
import SwiftUI

struct FirstHelloMessageSentView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    let flow: FirstHelloFlow

    @State private var hasArrived = false
    @State private var couldNotOpen = false

    /// The picture and the words sit together a little above the middle of the page. Two
    /// actions at the bottom: the main one, and the quiet one for a message that did not
    /// go the first time (D22).
    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            VStack(spacing: DSSpacing.xl) {
                FirstHelloOnItsWay(person: flow.person, isLive: hasArrived)
                VStack(spacing: DSLayout.titleGap) {
                    Text("Your hello is on its way to \(flow.person.name)")
                        .dsText(role: .screenTitle)
                        .foregroundStyle(DSColors.text.primary)
                    Text("Once you've shared it and it's read, \(flow.person.name) knows Equal answers when you can't.")
                        .dsText(role: .description)
                        .foregroundStyle(DSColors.text.secondary)
                }
                .multilineTextAlignment(.center)
            }
            .padding(.horizontal, DSLayout.screenMargin)
            .opacity(hasArrived ? DSOpacity.full : DSOpacity.hidden)
            .offset(y: hasArrived || reduceMotion ? 0 : DSSpacing.large)
            Spacer(minLength: 0)
            Spacer(minLength: 0)
            VStack(spacing: DSSpacing.xs) {
                Button("Next") {
                    flow.showInstruction()
                }
                .buttonStyle(.primary)
                FirstHelloTextButton(title: "Send it again") {
                    sendAgain()
                }
            }
            .padding(.horizontal, DSLayout.screenMargin)
            .padding(.bottom, DSSpacing.small)
        }
        .task { arrive() }
        // The step is set as WhatsApp opens, so it has already drawn by the time the user
        // is back. It arrives again then, in front of them.
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            hasArrived = false
            arrive()
        }
        .dsToast(isPresented: $couldNotOpen, message: "WhatsApp didn't open. Try again.", icon: "exclamationmark.circle")
    }

    private func arrive() {
        withAnimation(reduceMotion ? DSMotion.quick : DSMotion.spring.delay(DSMotion.duration.quick)) { hasArrived = true }
    }

    private func sendAgain() {
        guard let link = flow.whatsAppLink else { return }
        openURL(link) { accepted in
            couldNotOpen = !accepted
        }
    }
}

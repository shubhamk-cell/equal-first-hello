//
//  FirstHelloCelebrationView.swift
//  EqualAI
//
//  LOCAL BUILD: step five. The call is done: confetti, Equal's own word on how it
//  went, the call to listen back to, and a quick "how did that feel".
//

import DesignSystem
import DSLottie
import SwiftUI

struct FirstHelloCelebrationView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let flow: FirstHelloFlow

    @State private var hasLanded = false
    @State private var showsMessage = false
    @State private var recording = FirstHelloVoice()

    private let faces = ["😕", "🙂", "😊", "😍"]

    /// The rating and Next stay put under the page, always in view. The page above them
    /// only scrolls when a small screen or large text needs it to.
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: DSSpacing.large) {
                    FirstHelloSeal(person: flow.person, hasLanded: hasLanded)
                    VStack(spacing: DSSpacing.medium) {
                        Text("\(flow.person.name) knows Equal now")
                            .dsText(role: .screenTitle)
                            .foregroundStyle(DSColors.text.primary)
                            .multilineTextAlignment(.center)
                        // Equal's own word on how the call went, general and short: not
                        // what was said. It is the warm line of the page, so it is set
                        // large, on the page itself, and signed.
                        FirstHelloEqualNote(note: flow.callNote, warm: flow.callNoteWarm, isShown: hasLanded)
                    }
                    if showsMessage {
                        fullCall
                            .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: DSSpacing.xl)))
                    }
                }
                .padding(.horizontal, DSLayout.screenMargin)
                .padding(.top, DSSpacing.xl)
                .padding(.bottom, DSSpacing.medium)
            }
            .scrollBounceBehavior(.basedOnSize)
            .firstHelloSoftTop()
            if showsMessage {
                rating
                    .padding(.horizontal, DSLayout.screenMargin)
                    .padding(.top, DSSpacing.small)
                    // The DS gap from a block to its action: 24. A picked face grows a
                    // little, so it must never be less.
                    .padding(.bottom, DSSpacing.large)
                    .transition(.opacity)
            }
            Button("Next") {
                recording.stop()
                flow.showInstruction()
            }
            .buttonStyle(.primary)
            .padding(.horizontal, DSLayout.screenMargin)
            .padding(.bottom, DSSpacing.small)
        }
        .overlay(alignment: .top) { confetti }
        .task { await arrive() }
        .onAppear { recording.load(flow.fullCallText) }
        .onDisappear { recording.stop() }
    }

    /// The whole call, to listen back to.
    private var fullCall: some View {
        VStack(alignment: .leading, spacing: DSSpacing.medium) {
            Text("The call")
                .dsText(role: .label)
                .foregroundStyle(DSColors.text.secondary)
            FirstHelloPlayer(voice: recording, text: flow.fullCallText, language: .english)
        }
        .firstHelloStageCard()
    }

    private var rating: some View {
        VStack(spacing: DSSpacing.small) {
            Text("How did that feel?")
                .dsText(role: .label)
                .foregroundStyle(DSColors.text.secondary)
            HStack(spacing: DSSpacing.compact) {
                ForEach(Array(faces.enumerated()), id: \.offset) { index, face in
                    let isPicked = flow.rating == index
                    Button {
                        withAnimation(DSMotion.springBouncy) { flow.rate(index) }
                    } label: {
                        Text(verbatim: face)
                            .dsText(role: .screenTitle)
                            .frame(width: DSSize.fixed.pt56, height: DSSize.fixed.pt56)
                            .background(
                                isPicked ? DSColors.component.firstHello.stageCardEdge : DSColors.component.firstHello.stageCard,
                                in: .circle
                            )
                            .overlay {
                                Circle().strokeBorder(isPicked ? DSColors.component.firstHello.stageAccent : .clear, lineWidth: DSStroke.medium)
                            }
                            .scaleEffect(isPicked ? 1.15 : 1)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: "\(index + 1) of \(faces.count)"))
                    .accessibilityAddTraits(isPicked ? .isSelected : [])
                }
            }
        }
    }

    @ViewBuilder
    private var confetti: some View {
        if !reduceMotion {
            LottieAnimationView(.confetti, loopMode: .playOnce)
                .frame(maxWidth: .infinity)
                .frame(height: DSSize.fixed.pt400)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    private func arrive() async {
        withAnimation(reduceMotion ? DSMotion.quick : DSMotion.springBouncy) { hasLanded = true }
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 100 : 1_200))
        withAnimation(DSMotion.spring) { showsMessage = true }
    }
}

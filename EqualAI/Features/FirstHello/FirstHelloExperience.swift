//
//  FirstHelloExperience.swift
//  EqualAI
//
//  LOCAL BUILD: the new-user experience shown after onboarding. Pick who should meet
//  Equal first, hear what Equal will say, watch the call, then teach Equal what to do
//  when that person calls. The call is simulated.
//

import DesignSystem
import SwiftUI

struct FirstHelloExperience: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var flow: FirstHelloFlow
    /// `true` when the call was finished before closing.
    private let onClose: (_ isCallDone: Bool) -> Void

    init(
        userName: String,
        person: FirstHelloPerson,
        startingAt step: FirstHelloStep = .rehearsal,
        onClose: @escaping (_ isCallDone: Bool) -> Void
    ) {
        _flow = State(initialValue: FirstHelloFlow(userName: userName, person: person, startingAt: step))
        self.onClose = onClose
    }

    /// Every step plays on the call stage: mint in light mode, deep green in dark.
    var body: some View {
        VStack(spacing: 0) {
            topBar
                // A page's light, and on a small screen its scrolled content, may fade up
                // behind the bar: the bar is drawn over it.
                .zIndex(1)
            Group {
                switch flow.step {
                case .rehearsal: FirstHelloRehearsalView(flow: flow)
                case .ringing: FirstHelloRingingView(flow: flow, onEnd: close)
                case .live: FirstHelloLiveView(flow: flow)
                case .celebration: FirstHelloCelebrationView(flow: flow)
                case .message: FirstHelloMessageSentView(flow: flow)
                case .instruction: FirstHelloInstructionView(flow: flow, onDone: close)
                case .done: FirstHelloDoneView(flow: flow, onDone: close)
                }
            }
            .transition(stepTransition)
        }
        .background { FirstHelloStage(focus: stageFocus) }
        .animation(reduceMotion ? DSMotion.quick : DSMotion.emphasized, value: flow.step)
        .sensoryFeedback(.selection, trigger: flow.tapCount)
        .sensoryFeedback(.impact(weight: .medium), trigger: flow.landCount)
        .sensoryFeedback(.success, trigger: flow.successCount)
        .onAppear { flow.arrivesWhole = reduceMotion }
        .onChange(of: reduceMotion) { _, reduced in flow.arrivesWhole = reduced }
        .onDisappear { flow.stopCall() }
    }

    /// The bar counts the steps of the way the user took: four with a call, three with a
    /// WhatsApp message.
    /// The DS Progress bar (the app's MultiStepProgressBar): one 4-tall capsule per step,
    /// 4 apart, button/primary on fill/medium. Close sits trailing, as the top bar's icon.
    private var topBar: some View {
        HStack(spacing: 0) {
            MultiStepProgressBar(segments: (0 ..< flow.storyCount).map { index in
                ProgressSegment(
                    id: "\(index)",
                    displayName: "",
                    fillPercentage: index <= flow.storyIndex ? 1 : 0,
                    state: index < flow.storyIndex ? .done : index == flow.storyIndex ? .active : .pending
                )
            })
            .accessibilityElement()
            .accessibilityLabel("Step \(flow.storyIndex + 1) of \(flow.storyCount)")
            FirstHelloCloseButton(place: .bar, action: close)
                .padding(.trailing, DSSpacing.small)
        }
        .padding(.top, DSSpacing.xs)
    }

    private var stageFocus: UnitPoint {
        switch flow.step {
        case .celebration, .message, .done: .center
        case .instruction: .bottom
        case .rehearsal, .ringing, .live: .top
        }
    }

    private var stepTransition: AnyTransition {
        reduceMotion
            ? .opacity
            : .asymmetric(
                insertion: .opacity.combined(with: .offset(y: DSSpacing.large)),
                removal: .opacity
            )
    }

    private func close() {
        // A call or a message: either one has made the introduction.
        let isIntroduced = flow.isIntroduced
        flow.stopCall()
        onClose(isIntroduced)
    }
}

#if DEBUG
    #Preview("Rehearsal") {
        FirstHelloExperience(userName: "Shubham", person: .maa) { _ in }
    }

    #Preview("Live") {
        FirstHelloExperience(userName: "Shubham", person: .maa, startingAt: .live) { _ in }
    }
#endif

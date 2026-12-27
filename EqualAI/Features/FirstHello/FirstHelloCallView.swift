//
//  FirstHelloCallView.swift
//  EqualAI
//
//  LOCAL BUILD: steps three and four. The phone rings, then the call plays line by
//  line, and the user can pass Equal a note to say while it is on.
//

import DesignSystem
import SwiftUI

// MARK: - Ringing

struct FirstHelloRingingView: View {
    let flow: FirstHelloFlow
    let onEnd: () -> Void

    var body: some View {
        VStack(spacing: DSSpacing.large) {
            Spacer()
            ZStack {
                FirstHelloRings(diameter: DSSize.fixed.pt160)
                FirstHelloPortrait(
                    person: flow.person,
                    diameter: DSSize.fixed.pt160,
                    ring: DSColors.component.firstHello.stageTop
                )
                .overlay(alignment: .bottomTrailing) {
                    FirstHelloOrb(diameter: DSSize.fixed.pt48)
                }
            }
            // Room for the rings to travel without crossing the words below.
            .frame(height: DSSize.fixed.pt320)
            VStack(spacing: DSLayout.titleGap) {
                Text("Calling \(flow.person.name)")
                    .dsText(role: .screenTitle)
                    .foregroundStyle(DSColors.text.primary)
                Text("Equal is on the line for you")
                    .dsText(role: .description)
                    .foregroundStyle(DSColors.text.secondary)
            }
            Spacer()
            Spacer()
            FirstHelloHangUpButton(diameter: DSSize.fixed.pt64, action: onEnd)
                .padding(.bottom, DSSpacing.large)
        }
        .frame(maxWidth: .infinity)
    }
}

/// End call: the one action here that cannot be undone, so it wears the danger colour.
struct FirstHelloHangUpButton: View {
    var diameter: CGFloat = DSSize.fixed.pt48
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(dsIcon: .hangUp)
                .dsText(role: .cardTitle)
                .foregroundStyle(DSColors.text.onDanger)
                .frame(width: diameter, height: diameter)
                .background(DSColors.button.danger, in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("End call")
    }
}

// MARK: - Live

struct FirstHelloLiveView: View {
    let flow: FirstHelloFlow

    @State private var isSpeakerOff = false
    /// The light on whoever has the floor: one light, shared by the two call tiles.
    @Namespace private var light

    var body: some View {
        // Top to bottom: the call's name, clock and controls; the two who are on it, in the
        // middle of the room that is left; what the user can do; the voice-first input.
        VStack(spacing: DSSpacing.large) {
            header
            Spacer(minLength: 0)
            stage
            Spacer(minLength: 0)
            // The pills are suggestions for the input under them, so the two sit together.
            // The composer keeps 20 clear above itself for its hold-to-record caption;
            // that is all the space between them, with nothing added to it.
            VStack(spacing: 0) {
                actions
                // The app's own composer, voice first, for a note in the user's words.
                FirstHelloComposer(
                    voiceLabel: "Voice note to Equal",
                    placeholder: "Type a note for Equal",
                    onText: { flow.passOwn($0) },
                    onVoice: { flow.passVoiceNote() }
                )
            }
            // The bottom of the call belongs to the voice-first input.
            .padding(.bottom, DSSpacing.small)
        }
        .padding(.horizontal, DSLayout.screenMargin)
        .padding(.top, DSSpacing.medium)
    }

    /// Who is on the call and for how long, with the call's own controls beside it.
    private var header: some View {
        HStack(spacing: DSSpacing.small) {
            VStack(alignment: .leading, spacing: DSSpacing.xxs) {
                HStack(spacing: DSSpacing.small) {
                    Circle()
                        .fill(DSColors.component.firstHello.stageAccent)
                        .frame(width: DSSize.fixed.pt8, height: DSSize.fixed.pt8)
                    Text(flow.hasJoined ? "You're on the call with \(flow.person.name)" : "On call with \(flow.person.name)")
                        .dsText(role: .rowTitle)
                        .foregroundStyle(DSColors.text.primary)
                }
                Text(verbatim: clock)
                    .dsText(role: .rowDetail)
                    .monospacedDigit()
                    .foregroundStyle(DSColors.text.secondary)
                    .contentTransition(.numericText())
                    .animation(DSMotion.quick, value: flow.seconds)
                    .padding(.leading, DSSpacing.medium)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            Button {
                isSpeakerOff.toggle()
            } label: {
                Image(dsIcon: .mute)
                    .dsText(role: .rowTitle)
                    .foregroundStyle(DSColors.text.primary)
                    .frame(width: DSSize.control.minimumTapTarget, height: DSSize.control.minimumTapTarget)
                    .background(
                        isSpeakerOff ? DSColors.component.firstHello.stageQuiet : DSColors.component.firstHello.stageCard,
                        in: .circle
                    )
                    .overlay {
                        Circle().strokeBorder(DSColors.component.firstHello.stageCardEdge, lineWidth: DSStroke.thin)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Speaker off")
            .accessibilityAddTraits(isSpeakerOff ? .isSelected : [])
            FirstHelloHangUpButton(diameter: DSSize.control.minimumTapTarget) { flow.endCall() }
        }
        .sensoryFeedback(.selection, trigger: isSpeakerOff)
    }

    /// The call itself, shown as call apps show a call: the two who are on the line, side
    /// by side, each in a tile of their own. Whoever has the floor is lit and wears the
    /// speaking ring, and a voice meter under the name moves while words are being said
    /// and rests in the pauses. Nothing runs between the two: it is a call, not a link.
    /// No words are shown while it is on; one line says what is happening.
    private var stage: some View {
        VStack(spacing: DSSpacing.xl) {
            HStack(spacing: DSLayout.cardSpacing) {
                FirstHelloCallTile(
                    side: .equal,
                    name: "Equal",
                    hasFloor: flow.speaker == .equal,
                    isTalking: flow.speaker == .equal && isTalking,
                    light: light
                )
                FirstHelloCallTile(
                    side: .person(flow.person),
                    name: flow.person.name,
                    hasFloor: flow.speaker == .person,
                    isTalking: flow.speaker == .person && isTalking,
                    light: light
                )
            }
            // No bounce: the floor passes from one to the other in one smooth move.
            .animation(DSMotion.ease(DSMotion.duration.slow), value: flow.speaker)
            VStack(spacing: DSLayout.titleGap) {
                Text(verbatim: talking)
                    .dsText(role: .sheetTitle)
                    .foregroundStyle(DSColors.text.primary)
                Text(verbatim: flow.moment)
                    .dsText(role: .description)
                    .foregroundStyle(DSColors.text.secondary)
            }
            .multilineTextAlignment(.center)
            .contentTransition(.opacity)
            .animation(DSMotion.standard, value: flow.moment)
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity)
    }

    /// Words are in the air right now. Between lines, and while Equal waits for a note,
    /// the call is quiet and both meters rest.
    private var isTalking: Bool {
        guard let line = flow.lines.last else { return false }
        return flow.spokenWords < line.words.count
    }

    /// Who has the floor.
    private var talking: String {
        switch flow.speaker {
        case .equal: "Equal is talking to \(flow.person.name)"
        case .person: "\(flow.person.name) is talking"
        case nil: "On the line with \(flow.person.name)"
        }
    }

    /// What the user can do while the call is on: join it, or tap something for Equal to
    /// say. One strip of the app's own action chips, scrolled sideways.
    private var actions: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DSSpacing.small) {
                ActionChipView(
                    label: flow.hasJoined ? "You're on the call" : "Join call",
                    icon: Image(dsIcon: flow.hasJoined ? .checkmark : .call),
                    style: .highlighted
                ) {
                    withAnimation(DSMotion.spring) { flow.joinCall() }
                }
                ForEach(flow.openNotes) { note in
                    ActionChipView(label: note.label) { flow.pass(note) }
                        .disabled(flow.hasQueuedNote)
                        .opacity(flow.hasQueuedNote ? DSOpacity.muted : DSOpacity.full)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, DSLayout.screenMargin)
        }
        .scrollClipDisabled()
        .padding(.horizontal, -DSLayout.screenMargin)
        .animation(DSMotion.spring, value: flow.openNotes)
        .animation(DSMotion.standard, value: flow.hasQueuedNote)
    }

    private var clock: String {
        String(format: "%02d:%02d", flow.seconds / 60, flow.seconds % 60)
    }
}

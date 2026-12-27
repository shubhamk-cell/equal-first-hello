//
//  FirstHelloRehearsalView.swift
//  EqualAI
//
//  LOCAL BUILD: step one on the stage. The greeting as a voice recording: play it,
//  watch the words light up, change the language, or rewrite what Equal says.
//

import DesignSystem
import SwiftUI

struct FirstHelloRehearsalView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL

    let flow: FirstHelloFlow

    @State private var voice = FirstHelloVoice()
    @State private var hasArrived = false
    @State private var couldNotOpen = false

    private var words: [String] {
        flow.greeting.split(separator: " ").map(String.init)
    }

    private var isPlaying: Bool {
        voice.state == .playing
    }

    /// Top to bottom: who is meeting whom, what this step is, the greeting to listen to,
    /// and the two ways to send it, pinned at the bottom.
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: DSLayout.sectionSpacing) {
                    VStack(spacing: DSSpacing.large) {
                        pair
                        VStack(spacing: DSLayout.titleGap) {
                            Text("Introduce Equal to \(flow.person.name)")
                                .dsText(role: .screenTitle)
                                .foregroundStyle(DSColors.text.primary)
                            Text("Listen to how Equal will say hello. Then call, or send it as a message.")
                                .dsText(role: .description)
                                .foregroundStyle(DSColors.text.secondary)
                        }
                        .multilineTextAlignment(.center)
                    }
                    recording
                }
                .padding(.horizontal, DSLayout.screenMargin)
                .padding(.top, DSSpacing.large)
                .padding(.bottom, DSSpacing.medium)
            }
            .scrollBounceBehavior(.basedOnSize)
            .firstHelloSoftTop()
            // Two actions: the main one, and the other way to say hello (D22). Either one
            // carries the flow on: a message is never followed by a request to call too.
            VStack(spacing: DSSpacing.xs) {
                Button {
                    voice.stop()
                    flow.startCall()
                } label: {
                    Label("Call \(flow.person.name)", dsIcon: .call)
                }
                .buttonStyle(.primary)
                FirstHelloTextButton(title: "Send it on WhatsApp instead") {
                    voice.stop()
                    sendOnWhatsApp()
                }
            }
            .padding(.horizontal, DSLayout.screenMargin)
            .padding(.bottom, DSSpacing.small)
        }
        .onAppear {
            voice.load(flow.greeting)
            withAnimation(DSMotion.springBouncy.delay(DSMotion.duration.quick)) { hasArrived = true }
        }
        .onChange(of: flow.greeting) { _, greeting in voice.load(greeting) }
        .onDisappear { voice.stop() }
        .dsToast(isPresented: $couldNotOpen, message: "WhatsApp didn't open. Try again.", icon: "exclamationmark.circle")
    }

    /// Equal and the person, drawn together as the step arrives, and quietly alive after
    /// that: the two rise and fall a little, each on the other's off-beat, like two people
    /// standing together, and a soft light drifts from Equal to the person and back, the
    /// hello on its way. Slow and small: a full move takes seconds. Still under Reduce Motion.
    /// Equal and the person at the top of the page: the page's picture, at 120.
    private static let face = DSSize.fixed.pt120

    private var pair: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            let rise = reduceMotion ? 0 : sin(time * 1.2)
            let drift = reduceMotion ? 0 : sin(time * 0.8)
            HStack(spacing: hasArrived || reduceMotion ? -DSSpacing.compact : DSSpacing.xl) {
                FirstHelloOrb(diameter: Self.face, isSpeaking: isPlaying)
                    .offset(y: -DSSpacing.xxs * 1.5 * rise)
                FirstHelloPortrait(
                    person: flow.person,
                    diameter: Self.face,
                    ring: DSColors.component.firstHello.stageTop
                )
                .offset(y: DSSpacing.xxs * 1.5 * rise)
            }
            .background {
                Circle()
                    .fill(DSColors.component.firstHello.stageGlow)
                    .frame(width: DSSize.fixed.pt160, height: DSSize.fixed.pt160)
                    .blur(radius: DSSpacing.large)
                    // From behind Equal to behind the person, and back.
                    .offset(x: DSSpacing.xl * drift)
                    .opacity(hasArrived ? DSOpacity.full : DSOpacity.hidden)
            }
        }
    }

    /// equal-ds-new: greeting recording. What it is, the player, the words as they are
    /// spoken, and under a divider the one thing that can be changed: the language.
    private var recording: some View {
        // A compact card: its parts 12 apart, and the greeting in the card's paragraph
        // role (callout), a step down from reading text, so the picture above leads.
        VStack(alignment: .leading, spacing: DSSpacing.compact) {
            Text("Equal's hello to \(flow.person.name)")
                .dsText(role: .label)
                .foregroundStyle(DSColors.text.secondary)
            FirstHelloPlayer(voice: voice, text: flow.greeting, language: flow.language)
            FirstHelloSpokenText(
                words: words,
                spoken: voice.state == .idle && voice.spokenWords == 0 ? words.count : voice.spokenWords,
                role: .description
            )
            Rectangle()
                .fill(DSColors.component.firstHello.stageCardEdge)
                .frame(height: DSStroke.hairline)
            HStack(spacing: DSSpacing.small) {
                Text("Language")
                    .dsText(role: .rowTitle)
                    .foregroundStyle(DSColors.text.primary)
                Spacer()
                languagePicker
            }
        }
        .firstHelloStageCard()
    }

    /// The DS selection chip: no fill, an outline, and the action colour when chosen.
    private var languagePicker: some View {
        HStack(spacing: DSSpacing.small) {
            ForEach(FirstHelloLanguage.allCases) { language in
                SelectableChipView(title: language.label, isSelected: flow.language == language) {
                    voice.stop()
                    withAnimation(DSMotion.springSnappy) { flow.language = language }
                }
                .frame(height: DSSize.control.heightMedium)
            }
        }
        .sensoryFeedback(.selection, trigger: flow.language)
    }

    /// Opens WhatsApp with the greeting written out, for the user to pick who gets it and
    /// send it themselves. Nothing is sent from here.
    /// WhatsApp opens with the greeting written out. When it does, the flow moves on to
    /// the message step, so that is what the user comes back to. If it cannot open,
    /// the page stays and says so.
    private func sendOnWhatsApp() {
        guard let link = flow.whatsAppLink else { return }
        openURL(link) { accepted in
            if accepted {
                flow.showMessageSent()
            } else {
                couldNotOpen = true
            }
        }
    }
}

// MARK: - Player

/// A recording, drawn with the app's own summary-card player so it looks and behaves
/// like the voice recording in a call summary within chats.
struct FirstHelloPlayer: View {
    let voice: FirstHelloVoice
    let text: String
    let language: FirstHelloLanguage

    /// The same text always draws the same recording.
    private var samples: [Float] {
        var state = UInt64(text.utf8.reduce(5_381) { ($0 &* 33) &+ Int($1) } & 0x7FFF_FFFF)
        return (0 ..< 64).map { index in
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            let noise = Float(state >> 40) / Float(1 << 24)
            // Speech swells and falls: a slow wave under the noise.
            let swell = 0.55 + 0.45 * sin(Float(index) / 2.6)
            return 0.2 + 0.8 * noise * swell
        }
    }

    var body: some View {
        ChatSummaryAudioView(
            isDownloading: false,
            downloadProgress: 0,
            timeElapsed: voice.duration * voice.progress,
            totalTime: voice.duration,
            isPlaying: voice.state == .playing,
            playbackRate: voice.speed.rawValue,
            waveform: samples,
            onPlayPauseTap: { voice.toggle(text, language: language) },
            onPlaybackRateTap: {
                voice.stop()
                voice.speed = voice.speed.next
            }
        )
        .sensoryFeedback(.selection, trigger: voice.speed)
        .sensoryFeedback(.impact(weight: .light), trigger: voice.state == .playing)
    }
}

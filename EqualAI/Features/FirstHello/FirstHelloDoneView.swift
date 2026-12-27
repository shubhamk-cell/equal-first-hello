//
//  FirstHelloDoneView.swift
//  EqualAI
//
//  LOCAL BUILD: the ending. The instruction is set, so the introduction is complete:
//  the person knows Equal, and Equal knows what to do when they call. This says so,
//  celebrates it, and hands the user back to Home when they choose to go.
//

import DesignSystem
import DSLottie
import SwiftUI

struct FirstHelloDoneView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let flow: FirstHelloFlow
    let onDone: () -> Void

    @State private var hasLanded = false
    @State private var showsWords = false

    /// The picture, the title and the promise sit together a little above the middle;
    /// Done is pinned at the bottom (one main action: D22).
    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            VStack(spacing: DSSpacing.large) {
                FirstHelloSeal(person: flow.person, hasLanded: hasLanded)
                    // Rings go out from the two as they land: the news travelling.
                    .background {
                        if hasLanded, !reduceMotion {
                            FirstHelloRings(diameter: DSSize.fixed.pt160)
                                .transition(.opacity)
                        }
                    }
                VStack(spacing: DSLayout.titleGap) {
                    Text("\(flow.person.name)'s calls are covered")
                        .dsText(role: .screenTitle)
                        .foregroundStyle(DSColors.text.primary)
                    // What was set, as a promise: the one thing to take away.
                    Text(verbatim: flow.promise)
                        .dsText(role: .description)
                        .foregroundStyle(DSColors.text.secondary)
                }
                .multilineTextAlignment(.center)
                .opacity(showsWords ? DSOpacity.full : DSOpacity.hidden)
                .offset(y: showsWords || reduceMotion ? 0 : DSSpacing.medium)
            }
            .padding(.horizontal, DSLayout.screenMargin)
            Spacer(minLength: 0)
            Spacer(minLength: 0)
            Button("Done", action: onDone)
                .buttonStyle(.primary)
                .padding(.horizontal, DSLayout.screenMargin)
                .padding(.bottom, DSSpacing.small)
                .opacity(showsWords ? DSOpacity.full : DSOpacity.hidden)
        }
        .overlay(alignment: .top) { confetti }
        .task { await arrive() }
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
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 100 : 500))
        withAnimation(DSMotion.spring) { showsWords = true }
    }
}

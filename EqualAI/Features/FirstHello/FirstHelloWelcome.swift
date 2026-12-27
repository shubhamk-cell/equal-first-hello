//
//  FirstHelloWelcome.swift
//  EqualAI
//
//  LOCAL BUILD: replays the moment onboarding ends, so Settings can show the whole
//  arrival: the orb's "Welcome to Equal" first, then Home with the cards dealt in.
//  It is the onboarding's own welcome screen, run on a model of its own.
//

import DesignSystem
import SwiftUI

struct FirstHelloWelcome: View {
    let onDone: () -> Void

    @StateObject private var model: AppModel

    init(name: String, onDone: @escaping () -> Void) {
        self.onDone = onDone
        _model = StateObject(wrappedValue: Self.makeModel(name: name))
    }

    var body: some View {
        RootView()
            .environmentObject(model)
            // Home stays out of sight until the welcome has handed over.
            .background(DSColors.background.primary.ignoresSafeArea())
            .onChange(of: model.step) { _, step in
                if step == .home {
                    onDone()
                }
            }
    }

    /// The same set-up `OrbOnboardingHost` does, starting on the last step.
    private static func makeModel(name: String) -> AppModel {
        OrbOnboardingResources.prepare()
        let model = AppModel()
        model.variant = .v9
        model.name = name
        model.step = .welcome
        return model
    }
}

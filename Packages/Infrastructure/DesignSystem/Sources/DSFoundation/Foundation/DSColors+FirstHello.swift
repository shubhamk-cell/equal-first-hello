//
//  DSColors+FirstHello.swift
//  DesignSystem
//
//  LOCAL BUILD (proposed, not in the DS yet): colours for two new elements of the
//  new-user experience shown after onboarding. Neither element exists anywhere else in
//  the app, so these are `proposed.<element>.<role>` values awaiting a DS decision.
//
//  proposed.intro-card.*   the three "who should meet Equal first" cards
//  proposed.call-stage.*   the stage an Equal call plays on, light and dark
//

import SwiftUI

public extension DSColors.Component {
    /// equal-ds-new: intro-card, call-stage
    enum FirstHello {
        /// proposed.intro-card.lilac-top / -bottom
        public static let cardLilacTop = Color.dsPrimitive(light: 0xF4F0FF, dark: 0x2C2644)
        public static let cardLilacBottom = Color.dsPrimitive(light: 0xDDD3FB, dark: 0x1D1930)
        /// proposed.intro-card.lilac-stroke: the gradient edge of the lilac dashboard card, as
        /// green is the edge of Meet Your Assistant's green card.
        public static let cardLilacStroke = Color.dsPrimitive(light: 0x7C5CF0, dark: 0xA996FF)
        /// proposed.intro-card.sky-top / -bottom
        public static let cardSkyTop = Color.dsPrimitive(light: 0xEDF7FF, dark: 0x1D2D3D)
        public static let cardSkyBottom = Color.dsPrimitive(light: 0xCDE6FB, dark: 0x14202C)
        /// proposed.intro-card.blush-top / -bottom
        public static let cardBlushTop = Color.dsPrimitive(light: 0xFFF0F5, dark: 0x3B2331)
        public static let cardBlushBottom = Color.dsPrimitive(light: 0xFAD6E4, dark: 0x2B1924)
        /// proposed.intro-card.lilac-glow / sky-glow / blush-glow: a second colour low on each card.
        public static let cardLilacGlow = Color.dsPrimitive(light: 0xFFC9EA, lightAlpha: 0.85, dark: 0x7A3A8A, darkAlpha: 0.55)
        public static let cardSkyGlow = Color.dsPrimitive(light: 0xBFF4DA, lightAlpha: 0.9, dark: 0x1F6B5A, darkAlpha: 0.55)
        public static let cardBlushGlow = Color.dsPrimitive(light: 0xFFDDB5, lightAlpha: 0.9, dark: 0x8A4B2A, darkAlpha: 0.55)
        /// proposed.intro-card.bloom: the soft light behind the portrait.
        public static let cardBloom = Color.dsPrimitive(light: 0xFFFFFF, lightAlpha: 0.85, dark: 0xFFFFFF, darkAlpha: 0.1)
        /// proposed.intro-card.ripple: the call ripples drawn around the portrait.
        public static let cardRipple = Color.dsPrimitive(light: 0xFFFFFF, lightAlpha: 0.9, dark: 0xFFFFFF, darkAlpha: 0.14)
        /// proposed.intro-card.grain-light / -dark: the paper grain, light and dark specks.
        public static let cardGrainLight = Color.dsPrimitive(light: 0xFFFFFF, lightAlpha: 0.55, dark: 0xFFFFFF, darkAlpha: 0.07)
        public static let cardGrainDark = Color.dsPrimitive(light: 0x2B1F4D, lightAlpha: 0.07, dark: 0x000000, darkAlpha: 0.22)
        /// proposed.intro-card.edge: the hairline that lifts a card off the one beneath it.
        public static let cardEdge = Color.dsPrimitive(light: 0xFFFFFF, lightAlpha: 0.8, dark: 0xFFFFFF, darkAlpha: 0.12)

        /// proposed.intro-overlay.scrim: the dim over Home while the remaining cards are open.
        public static let overlayScrim = Color.dsPrimitive(light: 0x0B1F12, lightAlpha: 0.62, dark: 0x000000, darkAlpha: 0.7)

        /// proposed.call-stage.top / -bottom: a soft mint ground in light, deep green in dark.
        public static let stageTop = Color.dsPrimitive(light: 0xEAF8EE, dark: 0x12512A)
        public static let stageBottom = Color.dsPrimitive(light: 0xFCFEFC, dark: 0x041A0C)
        /// proposed.call-stage.bloom-a / -b / -c: three soft lights that drift over the ground,
        /// so light mode has the same depth as dark. All stay pale enough for body text.
        public static let stageBloomA = Color.dsPrimitive(light: 0xB9EFC8, lightAlpha: 0.95, dark: 0x00B140, darkAlpha: 0.5)
        public static let stageBloomB = Color.dsPrimitive(light: 0xEAF9B6, lightAlpha: 0.9, dark: 0xBAFF29, darkAlpha: 0.12)
        public static let stageBloomC = Color.dsPrimitive(light: 0xCFE9FF, lightAlpha: 0.75, dark: 0x0A6B3B, darkAlpha: 0.55)
        /// proposed.call-stage.player: the recording's own ground, set apart from its card.
        public static let stagePlayer = Color.dsPrimitive(light: 0xE2F4E7, dark: 0xFFFFFF, darkAlpha: 0.1)
        /// proposed.call-stage.glow: the light behind whoever is speaking.
        public static let stageGlow = Color.dsPrimitive(light: 0x00B140, lightAlpha: 0.22, dark: 0x00B140, darkAlpha: 0.55)
        /// proposed.call-stage.accent: what is live on the stage: the played part of a
        /// recording, a ringing ring, a chosen option. Brand green in light, lime in dark.
        public static let stageAccent = Color.dsPrimitive(light: 0x00B140, dark: 0xBAFF29)
        /// proposed.call-stage.card / -card-edge: a panel on the stage, and its edge or chip fill.
        /// In light the card is frosted glass: this tint sits over a blur of the stage.
        public static let stageCard = Color.dsPrimitive(light: 0xFFFFFF, lightAlpha: 0.4, dark: 0xFFFFFF, darkAlpha: 0.1)
        /// proposed.call-stage.glass-edge: the bright rim that makes a panel read as glass.
        public static let stageGlassEdge = Color.dsPrimitive(light: 0xFFFFFF, lightAlpha: 0.85, dark: 0xFFFFFF, darkAlpha: 0.18)
        public static let stageCardEdge = Color.dsPrimitive(light: 0x0F3D22, lightAlpha: 0.1, dark: 0xFFFFFF, darkAlpha: 0.18)
        /// proposed.call-stage.quiet: words and bars on the stage that are not live yet.
        public static let stageQuiet = Color.dsPrimitive(light: 0x0F3D22, lightAlpha: 0.3, dark: 0xFFFFFF, darkAlpha: 0.32)
    }

    static var firstHello: FirstHello.Type {
        FirstHello.self
    }
}

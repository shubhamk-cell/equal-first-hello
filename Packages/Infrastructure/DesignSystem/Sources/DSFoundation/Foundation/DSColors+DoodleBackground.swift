//
//  DSColors+DoodleBackground.swift
//  DesignSystem
//
//  LOCAL BUILD (proposed, not in the DS yet): the ink of the doodle pattern behind chat
//  threads. `proposed.doodle-background.tint`.
//

import SwiftUI

public extension DSColors.Component {
    enum DoodleBackground {
        /// The doodle artwork is only about 6% opaque at its densest, so its tint has to
        /// run near full strength to be seen: black at 80% in light (the value before the
        /// design-system migration), white at 100% in dark, where the pattern now sits on
        /// black and the earlier 60% no longer showed.
        public static let tint = Color.dsPrimitive(light: 0x000000, lightAlpha: 0.8, dark: 0xFFFFFF, darkAlpha: 1)
    }

    static var doodleBackground: DoodleBackground.Type {
        DoodleBackground.self
    }
}

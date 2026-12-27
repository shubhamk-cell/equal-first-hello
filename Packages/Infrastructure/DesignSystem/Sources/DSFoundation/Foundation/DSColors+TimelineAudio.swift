//
//  DSColors+TimelineAudio.swift
//  DesignSystem
//
//  LOCAL BUILD: the Audio player's surface, as the Equal DS defines it
//  (`color.component.timeline.audio-surface`, DS 2.6.0). Kept out of the generated
//  feature colours file so a regeneration does not drop it.
//

import SwiftUI

public extension DSColors.Component {
    enum TimelineAudio {
        /// `color.component.timeline.audio-surface`: #F2F2F2 in light, #3C3C3C in dark.
        public static let surface = Color.dsPrimitive(light: 0xF2F2F2, dark: 0x3C3C3C)
    }

    static var timelineAudio: TimelineAudio.Type {
        TimelineAudio.self
    }
}

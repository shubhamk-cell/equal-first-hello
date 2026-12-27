//
//  FirstHelloComposer.swift
//  EqualAI
//
//  LOCAL BUILD: wherever the first-hello flow takes input it uses the app's own
//  composer, unchanged and voice first: hold to send a voice note, or switch to the
//  keyboard. In this demo the recording is for show; a sent note calls `onVoice`.
//

import DesignSystem
import SwiftUI

struct FirstHelloComposer: View {
    /// The idle voice bar's label and the field's placeholder.
    let voiceLabel: String
    let placeholder: String
    let onText: (String) -> Void
    let onVoice: () -> Void

    @State private var text = ""
    @State private var mode = AssistantComposerMode.voice
    @State private var voiceState = VoiceNoteCaptureState.idle
    @State private var isCancelArmed = false
    @State private var isProcessing = false
    @State private var elapsed: TimeInterval = 0
    @State private var level = 0.0
    @State private var clock: Task<Void, Never>?

    private var copy: AssistantComposerCopy {
        let base = AssistantComposerCopy.default
        return AssistantComposerCopy(
            placeholder: placeholder,
            sendVoiceNote: voiceLabel,
            sending: base.sending,
            releaseToSend: base.releaseToSend,
            releaseToDelete: base.releaseToDelete,
            slideToCancel: base.slideToCancel
        )
    }

    var body: some View {
        AssistantComposer(
            text: $text,
            mode: mode,
            supportsVoice: true,
            copy: copy,
            isProcessing: isProcessing,
            voiceShimmers: true,
            voiceState: voiceState,
            cancelArmed: isCancelArmed,
            elapsed: elapsed,
            level: level,
            onSend: sendText,
            onSwitchMode: { mode = $0 },
            onHoldBegan: beginRecording,
            onArmedChanged: { isCancelArmed = $0 },
            onHoldFinished: { armed in endRecording(sends: !armed) },
            onLockedSend: { endRecording(sends: true) },
            onLockedCancel: { endRecording(sends: false) }
        )
        .onDisappear { clock?.cancel() }
    }

    private func sendText() {
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typed.isEmpty else { return }
        text = ""
        onText(typed)
    }

    private func beginRecording() {
        guard voiceState == .idle, !isProcessing else { return }
        voiceState = .held
        elapsed = 0
        clock?.cancel()
        clock = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                if Task.isCancelled {
                    return
                }
                elapsed += 0.1
                level = Double.random(in: 0.25 ... 1)
            }
        }
    }

    private func endRecording(sends: Bool) {
        clock?.cancel()
        let wasLongEnough = elapsed > 0.4
        voiceState = .idle
        isCancelArmed = false
        level = 0
        guard sends, wasLongEnough else { return }
        isProcessing = true
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            isProcessing = false
            onVoice()
        }
    }
}

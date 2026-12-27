//
//  FirstHelloVoice.swift
//  EqualAI
//
//  LOCAL BUILD: reads the greeting aloud with the phone's own speech voice, so the
//  preview behaves like a voice recording: play, pause where it is, and the words
//  light up as they are spoken. With no voice for the language it keeps time silently.
//

import AVFoundation
import Observation

@MainActor
@Observable
final class FirstHelloVoice: NSObject {
    enum State {
        case idle
        case playing
        case paused
    }

    /// Playback speeds the chip steps through.
    enum Speed: Float, CaseIterable {
        case normal = 1
        case brisk = 1.5
        case fast = 2

        var label: String {
            switch self {
            case .normal: "1x"
            case .brisk: "1.5x"
            case .fast: "2x"
            }
        }

        /// The synthesizer's rate scale is not linear, so each step is set by ear.
        var rate: Float {
            switch self {
            case .normal: AVSpeechUtteranceDefaultSpeechRate
            case .brisk: AVSpeechUtteranceDefaultSpeechRate + 0.06
            case .fast: AVSpeechUtteranceDefaultSpeechRate + 0.12
            }
        }

        var next: Speed {
            let all = Speed.allCases
            return all[((all.firstIndex(of: self) ?? 0) + 1) % all.count]
        }
    }

    /// Roughly how long one word takes at normal speed, for the clock on the player.
    private static let secondsPerWord = 0.36

    private(set) var state = State.idle
    /// Words spoken so far.
    private(set) var spokenWords = 0
    private(set) var wordCount = 0
    var speed = Speed.normal

    private let synthesizer = AVSpeechSynthesizer()
    /// Where each word starts in the text, in UTF-16 units, as the synthesizer reports them.
    private var wordStarts: [Int] = []
    private var silentClock: Task<Void, Never>?

    /// 0 at the start of the recording, 1 at its end.
    var progress: Double {
        wordCount == 0 ? 0 : Double(spokenWords) / Double(wordCount)
    }

    var duration: TimeInterval {
        Double(wordCount) * Self.secondsPerWord / Double(speed.rawValue)
    }

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// Sizes the recording for a text without playing it.
    func load(_ text: String) {
        stop()
        wordCount = text.split(separator: " ").count
    }

    func toggle(_ text: String, language: FirstHelloLanguage) {
        switch state {
        case .idle: play(text, language: language)
        case .playing: pause()
        case .paused: resume()
        }
    }

    func stop() {
        silentClock?.cancel()
        silentClock = nil
        synthesizer.stopSpeaking(at: .immediate)
        state = .idle
        spokenWords = 0
    }

    private func play(_ text: String, language: FirstHelloLanguage) {
        stop()
        mapWords(of: text)
        state = .playing
        guard let voice = AVSpeechSynthesisVoice(language: language == .hindi ? "hi-IN" : "en-IN") else {
            keepTimeSilently()
            return
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = speed.rate
        synthesizer.speak(utterance)
    }

    private func pause() {
        state = .paused
        silentClock?.cancel()
        synthesizer.pauseSpeaking(at: .word)
    }

    private func resume() {
        state = .playing
        if synthesizer.isPaused {
            synthesizer.continueSpeaking()
        } else {
            keepTimeSilently()
        }
    }

    private func mapWords(of text: String) {
        var starts: [Int] = []
        var offset = 0
        for word in text.split(separator: " ", omittingEmptySubsequences: false) {
            if !word.isEmpty {
                starts.append(offset)
            }
            offset += word.utf16.count + 1
        }
        wordStarts = starts
        wordCount = starts.count
    }

    /// No voice installed for this language: the words still light up in time.
    private func keepTimeSilently() {
        silentClock?.cancel()
        silentClock = Task {
            while spokenWords < wordCount {
                try? await Task.sleep(for: .seconds(Self.secondsPerWord / Double(speed.rawValue)))
                if Task.isCancelled {
                    return
                }
                spokenWords += 1
            }
            finish()
        }
    }

    private func reached(_ location: Int) {
        guard state == .playing else { return }
        spokenWords = max(spokenWords, wordStarts.filter { $0 <= location }.count)
    }

    private func finish() {
        guard state != .idle else { return }
        spokenWords = wordCount
        state = .idle
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            if state == .idle {
                spokenWords = 0
            }
        }
    }
}

extension FirstHelloVoice: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(
        _: AVSpeechSynthesizer,
        willSpeakRangeOfSpeechString characterRange: NSRange,
        utterance _: AVSpeechUtterance
    ) {
        let location = characterRange.location
        Task { @MainActor in reached(location) }
    }

    nonisolated func speechSynthesizer(_: AVSpeechSynthesizer, didFinish _: AVSpeechUtterance) {
        Task { @MainActor in finish() }
    }
}

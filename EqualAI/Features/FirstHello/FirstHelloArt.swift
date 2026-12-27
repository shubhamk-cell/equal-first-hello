//
//  FirstHelloArt.swift
//  EqualAI
//
//  LOCAL BUILD: the drawn pieces of the new-user experience: the call stage, Equal's
//  orb, portraits, ringing rings and words that light up as they are spoken.
//

import DesignSystem
import SwiftUI

// MARK: - Stage

/// equal-ds-new: call-stage. The ground a call plays on (mint in light, deep green in
/// dark), with a light that drifts behind whoever is speaking.
struct FirstHelloStage: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Where the light sits, in unit space.
    var focus: UnitPoint = .top

    var body: some View {
        GeometryReader { proxy in
            TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion)) { context in
                let time = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
                let side = max(proxy.size.width, proxy.size.height)
                ZStack {
                    DSGradient.constant([
                        DSColors.component.firstHello.stageTop,
                        DSColors.component.firstHello.stageBottom
                    ])
                    // Three soft lights, each drifting on its own slow loop.
                    bloom(DSColors.component.firstHello.stageBloomA, side * 0.95)
                        .position(spot(focus, in: proxy.size, drift: sin(time * 0.21) * 0.06))
                    bloom(DSColors.component.firstHello.stageBloomB, side * 0.7)
                        .position(x: proxy.size.width * (0.92 + 0.05 * cos(time * 0.17)), y: proxy.size.height * 0.34)
                    bloom(DSColors.component.firstHello.stageBloomC, side * 0.75)
                        .position(x: proxy.size.width * (0.04 + 0.05 * sin(time * 0.13)), y: proxy.size.height * 0.72)
                }
            }
            .overlay { FirstHelloGrain().blendMode(.softLight) }
        }
        .ignoresSafeArea()
        .animation(DSMotion.emphasized, value: focus)
        .accessibilityHidden(true)
    }

    private func bloom(_ color: Color, _ diameter: CGFloat) -> some View {
        Circle()
            .fill(DSGradient.radialGradient(colors: [color, .clear], center: .center, startRadius: 0, endRadius: diameter / 2))
            .frame(width: diameter, height: diameter)
    }

    private func spot(_ point: UnitPoint, in size: CGSize, drift: Double) -> CGPoint {
        CGPoint(x: size.width * (point.x + drift), y: size.height * point.y)
    }
}

/// Fine paper grain, the same on every draw, laid over a ground to give it tooth.
struct FirstHelloGrain: View {
    var body: some View {
        Canvas { context, size in
            var seed: UInt64 = 0x2545_F491
            func next() -> CGFloat {
                seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                return CGFloat(seed >> 33) / CGFloat(UInt32.max >> 1)
            }
            let specks = Int(size.width * size.height / 70)
            for speck in 0 ..< specks {
                let dot = CGRect(x: next() * size.width, y: next() * size.height, width: 1, height: 1)
                let ink = speck.isMultiple(of: 2)
                    ? DSColors.component.firstHello.cardGrainLight
                    : DSColors.component.firstHello.cardGrainDark
                context.fill(Path(dot), with: .color(ink))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// equal-ds-new: call tile. One side of a call, shown the way call apps show the people
/// on a line: a panel with the face, the name and a voice meter. The side that has the
/// floor is lit: its panel takes the accent edge and a low glow, and its face wears the
/// speaking ring. The edge and the glow are one light shared by both tiles, so when the
/// turn passes it slides across to the other side.
struct FirstHelloCallTile: View {
    enum Side: Equatable {
        case equal
        case person(FirstHelloPerson)
    }

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let side: Side
    let name: String
    /// This side has the floor.
    let hasFloor: Bool
    /// Words are being said right now. Between lines the meter rests.
    let isTalking: Bool
    /// The light the two tiles share.
    let light: Namespace.ID

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: DSLayout.tileRadius)
        VStack(spacing: DSSpacing.medium) {
            face
                .background { ring }
            VStack(spacing: DSSpacing.small) {
                Text(verbatim: name)
                    .dsText(role: .rowTitle)
                    .foregroundStyle(DSColors.text.primary)
                    .lineLimit(1)
                // Under Reduce Motion the meter holds still, raised for whoever has the floor.
                FirstHelloVoiceMeter(isTalking: reduceMotion ? hasFloor : isTalking)
            }
        }
        .padding(.horizontal, DSLayout.cardPadding)
        .padding(.vertical, DSSpacing.large)
        .frame(maxWidth: .infinity)
        .background {
            ZStack {
                if colorScheme == .light {
                    shape.fill(.ultraThinMaterial)
                }
                shape.fill(DSColors.component.firstHello.stageCard)
                if hasFloor {
                    shape
                        .fill(DSGradient.radialGradient(
                            colors: [DSColors.component.firstHello.stageGlow, .clear],
                            center: .bottom,
                            startRadius: 0,
                            endRadius: DSSize.fixed.pt160
                        ))
                        .matchedGeometryEffect(id: "glow", in: light)
                }
            }
        }
        .overlay {
            shape.strokeBorder(DSColors.component.firstHello.stageGlassEdge, lineWidth: DSStroke.thin)
            if hasFloor {
                shape
                    .strokeBorder(DSColors.component.firstHello.stageAccent, lineWidth: DSStroke.medium)
                    .matchedGeometryEffect(id: "edge", in: light)
            }
        }
        // The listener sits back a little, so the eye goes to whoever is talking.
        .scaleEffect(hasFloor ? 1 : 0.96)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var face: some View {
        switch side {
        case .equal:
            FirstHelloOrb(diameter: DSSize.fixed.pt96, isSpeaking: hasFloor)
        case let .person(person):
            FirstHelloPortrait(
                person: person,
                diameter: DSSize.fixed.pt96,
                ring: DSColors.component.firstHello.stageTop
            )
            .background {
                // The same glow Equal has when it speaks.
                Circle()
                    .fill(DSColors.component.firstHello.stageAccent)
                    .blur(radius: DSSpacing.large)
                    .opacity(hasFloor ? DSOpacity.muted : DSOpacity.hidden)
            }
        }
    }

    /// The speaking ring: a clear band, then a ring in the accent, as voice calls mark
    /// whoever is talking.
    private var ring: some View {
        Circle()
            .strokeBorder(DSColors.component.firstHello.stageAccent, lineWidth: DSStroke.thick)
            .padding(-(DSSpacing.xs + DSStroke.thick))
            .scaleEffect(hasFloor ? 1 : 0.9)
            .opacity(hasFloor ? DSOpacity.full : DSOpacity.hidden)
    }
}

/// equal-ds-new: voice meter. Five short bars that rise and fall like a voice while
/// someone is talking, and settle into a row of dots when they stop, so a pause in the
/// call looks like a pause. Each bar moves on two slow waves of its own, out of step with
/// its neighbours, so nothing jumps and nothing repeats in a way the eye can catch. Still
/// under Reduce Motion.
struct FirstHelloVoiceMeter: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isTalking: Bool

    /// When talking last started or stopped, so the bars can rise and settle smoothly.
    @State private var changed = Date.distantPast

    private static let bars = 5
    /// Seconds for the bars to come up, or to settle.
    private static let ramp = 0.35

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            Canvas { canvas, size in
                let time = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
                let since = reduceMotion ? Self.ramp : context.date.timeIntervalSince(changed)
                let part = min(max(since / Self.ramp, 0), 1)
                let eased = part * part * (3 - 2 * part)
                let level = isTalking ? eased : 1 - eased
                let thick = size.width / Double(Self.bars * 2 - 1)
                for bar in 0 ..< Self.bars {
                    let place = Double(bar)
                    let wave = (sin(time * 5.3 + place * 1.7) + sin(time * 8.1 + place * 2.9)) / 4 + 0.5
                    // The middle bars reach highest, as they do in a voice.
                    let reach = 1 - 0.3 * abs(place - Double(Self.bars - 1) / 2) / 2
                    let tall = thick + (size.height - thick) * wave * reach * level
                    let frame = CGRect(x: place * thick * 2, y: (size.height - tall) / 2, width: thick, height: tall)
                    let shape = Path(roundedRect: frame, cornerRadius: thick / 2)
                    canvas.fill(shape, with: .color(DSColors.component.firstHello.stageQuiet))
                    var live = canvas
                    live.opacity = level
                    live.fill(shape, with: .color(DSColors.component.firstHello.stageAccent))
                }
            }
        }
        .frame(width: DSSize.fixed.pt36, height: DSSize.icon.medium)
        .onChange(of: isTalking) { changed = .now }
        .accessibilityHidden(true)
    }
}

/// equal-ds-new: hello on its way. Equal on one side, the person on the other, and a
/// small hello in a bubble that leaves Equal, crosses over in a low arc and reaches the
/// person, again and again, unhurried. The person's ring lights as it lands. It is the
/// whole message of the page in one picture. Still under Reduce Motion, with the bubble
/// half way.
struct FirstHelloOnItsWay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let person: FirstHelloPerson
    /// The page is in front of the user.
    let isLive: Bool

    private static let face = DSSize.fixed.pt96
    private static let gap = DSSize.fixed.pt72
    /// Seconds for one hello: the crossing, then a rest before the next.
    private static let cycle = 3.2

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || !isLive)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            let phase = reduceMotion ? 0.35 : (time / Self.cycle).truncatingRemainder(dividingBy: 1)
            // It crosses during the first seven tenths of the cycle, slow at both ends.
            let crossed = Self.ease(min(phase / 0.7, 1))
            let hasLanded = !reduceMotion && phase > 0.66 && phase < 0.95
            let reach = (Self.face + Self.gap) / 2
            // The bubble appears as it leaves Equal and is gone once it has arrived.
            let showing = reduceMotion ? 1 : min(phase / 0.08, 1) * min(max((0.82 - phase) / 0.1, 0), 1)
            HStack(spacing: Self.gap) {
                FirstHelloOrb(diameter: Self.face)
                FirstHelloPortrait(
                    person: person,
                    diameter: Self.face,
                    ring: hasLanded ? DSColors.component.firstHello.stageAccent : DSColors.component.firstHello.stageTop
                )
            }
            .overlay {
                FirstHelloMascotBubble(kind: .hello(waveCount: 0))
                    // From Equal's edge to the person's, rising a little on the way.
                    .offset(
                        x: -reach + reach * 2 * crossed,
                        y: -DSSpacing.large * sin(.pi * crossed) - DSSpacing.small
                    )
                    .opacity(showing)
            }
        }
        .accessibilityHidden(true)
    }

    /// Slow at both ends, so the hello neither jumps off nor stops dead.
    private static func ease(_ value: Double) -> Double {
        let clamped = min(max(value, 0), 1)
        return clamped * clamped * (3 - 2 * clamped)
    }
}

/// A panel on the stage: translucent glass in both themes. In dark a thin veil is
/// enough; in light the stage's colours are blurred through it, so it is never flat white.
/// A card takes the card radius (16); a selectable option is a tile and takes 20. No shadow.
struct FirstHelloStageCard: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    var radius = DSLayout.cardRadius

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        content
            .padding(DSLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    if colorScheme == .light {
                        shape.fill(.ultraThinMaterial)
                    }
                    shape.fill(DSColors.component.firstHello.stageCard)
                }
            }
            .overlay {
                shape.strokeBorder(DSColors.component.firstHello.stageGlassEdge, lineWidth: DSStroke.thin)
            }
    }
}

extension View {
    func firstHelloStageCard(radius: CGFloat = DSLayout.cardRadius) -> some View {
        modifier(FirstHelloStageCard(radius: radius))
    }
}

// MARK: - Orb

/// Equal on the stage: the Equal mark with a halo that swells while Equal speaks.
struct FirstHelloOrb: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var diameter: CGFloat = DSSize.fixed.pt72
    var isSpeaking = false

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || !isSpeaking)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            // A slow breath: a quick flutter reads as a wobble.
            let voice = isSpeaking && !reduceMotion ? (sin(time * 1.9) + sin(time * 3.1 + 2) + 2) / 4 : 0
            ZStack {
                Circle()
                    .fill(DSColors.component.firstHello.stageAccent)
                    .frame(width: diameter, height: diameter)
                    .scaleEffect(1.15 + 0.2 * voice)
                    .blur(radius: DSSpacing.large)
                    .opacity(isSpeaking ? DSOpacity.muted : DSOpacity.disabled)
                // The mark holds still: its spinning dots mean loading, not talking.
                EqualLogoMark(size: diameter)
                    .scaleEffect(1 + 0.03 * voice)
            }
        }
        .animation(DSMotion.standard, value: isSpeaking)
        .accessibilityHidden(true)
    }
}

// MARK: - Seal

/// Equal and the person joined, stamped with a tick: the picture at the top of the page
/// that says the introduction is made, by a call or by a message.
struct FirstHelloSeal: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let person: FirstHelloPerson
    let hasLanded: Bool

    var body: some View {
        HStack(spacing: -DSSpacing.medium) {
            FirstHelloOrb(diameter: DSSize.fixed.pt96)
            FirstHelloPortrait(
                person: person,
                diameter: DSSize.fixed.pt96,
                ring: DSColors.component.firstHello.stageTop
            )
        }
        .overlay(alignment: .bottom) {
            Image(dsIcon: .checkmark)
                .dsText(role: .rowTitle)
                .foregroundStyle(DSColors.text.onAction)
                .frame(width: DSSize.fixed.pt36, height: DSSize.fixed.pt36)
                .background(DSColors.button.primary, in: .circle)
                .overlay { Circle().strokeBorder(DSColors.component.firstHello.stageTop, lineWidth: DSStroke.thick) }
                .offset(y: DSSpacing.compact)
                .scaleEffect(hasLanded ? 1 : 0)
        }
        .scaleEffect(hasLanded || reduceMotion ? 1 : 0.6)
        .opacity(hasLanded ? DSOpacity.full : DSOpacity.hidden)
        .accessibilityHidden(true)
    }
}

// MARK: - Equal's note

/// equal-ds-new: Equal's note. What Equal has to say about a call, written straight on
/// the stage with no panel around it: the words in quotes, set as a title, with the warm
/// part in the action colour, and Equal's mark and name under them as the signature. The
/// words light up one after another when the note arrives, as if Equal were saying them,
/// and the signature follows the last word. All at once under Reduce Motion.
struct FirstHelloEqualNote: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let note: String
    /// The words inside `note` that carry its warmth.
    let warm: String
    /// The note starts once this is true.
    let isShown: Bool

    @State private var spoken = 0

    /// Script pacing, not interface motion: how fast the words are "said".
    private enum Pace {
        static let breath: Duration = .milliseconds(350)
        static let word: Duration = .milliseconds(70)
    }

    var body: some View {
        let words = note.split(separator: " ").map(String.init)
        let warmWords = warm.split(separator: " ").map(String.init)
        let warmStart = words.indices.first { words[$0...].starts(with: warmWords) }
        VStack(spacing: DSSpacing.compact) {
            words.enumerated().reduce(Text(verbatim: "\u{201C}").foregroundStyle(ink(0, isWarm: false))) { partial, item in
                let isWarm = warmStart.map { ($0 ..< $0 + warmWords.count).contains(item.offset) } ?? false
                let isLast = item.offset == words.count - 1
                // The space after a word and the closing mark keep the plain ink, so the
                // colour stops with the warm words themselves.
                let word = Text(verbatim: item.element).foregroundStyle(ink(item.offset, isWarm: isWarm))
                let tail = Text(verbatim: isLast ? "\u{201D}" : " ").foregroundStyle(ink(item.offset, isWarm: false))
                return partial + word + tail
            }
            .dsText(role: .cardTitle)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: DSSpacing.small) {
                EqualLogoMark(size: DSSize.icon.medium)
                    .accessibilityHidden(true)
                Text(verbatim: "Equal")
                    .dsText(role: .label)
                    .foregroundStyle(DSColors.text.secondary)
            }
            .opacity(spoken >= words.count ? DSOpacity.full : DSOpacity.hidden)
        }
        .animation(DSMotion.quick, value: spoken)
        .accessibilityElement(children: .combine)
        .task(id: isShown) { await say(words.count) }
    }

    /// A word that has been said takes its colour; one still to come waits in the quiet ink.
    private func ink(_ index: Int, isWarm: Bool) -> Color {
        guard index < spoken else { return DSColors.component.firstHello.stageQuiet }
        return isWarm ? DSColors.text.action : DSColors.text.primary
    }

    private func say(_ count: Int) async {
        guard isShown else { return }
        guard !reduceMotion else {
            spoken = count
            return
        }
        try? await Task.sleep(for: Pace.breath)
        for word in 1 ... max(count, 1) {
            guard !Task.isCancelled else { return }
            spoken = word
            try? await Task.sleep(for: Pace.word)
        }
    }
}

// MARK: - Portrait

/// One face, or two overlapping, cut into circles with a ring that lifts them off the ground.
struct FirstHelloPortrait: View {
    let person: FirstHelloPerson
    var diameter: CGFloat = DSSize.fixed.pt96
    var ring = DSColors.background.surface

    var body: some View {
        HStack(spacing: -diameter / 4) {
            if person.portraits.isEmpty, let initials = person.initials {
                // The app's own contact avatar, initials and all.
                DSContactAvatarView(content: .initials(initials), size: diameter)
                    .overlay { Circle().strokeBorder(ring, lineWidth: DSStroke.thick) }
            }
            ForEach(Array(person.portraits.enumerated()), id: \.offset) { index, portrait in
                Image(portrait)
                    .resizable()
                    .scaledToFill()
                    .frame(width: diameter, height: diameter)
                    .background(DSColors.fill.subtle)
                    .clipShape(.circle)
                    .overlay { Circle().strokeBorder(ring, lineWidth: DSStroke.thick) }
                    .zIndex(Double(person.portraits.count - index))
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Ringing

/// Rings that travel out from a ringing phone. Still under Reduce Motion.
struct FirstHelloRings: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var diameter: CGFloat = DSSize.fixed.pt120
    private let count = 3

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            ZStack {
                ForEach(0 ..< count, id: \.self) { index in
                    let offset = Double(index) / Double(count)
                    let phase = reduceMotion ? offset : (time / 2.4 + offset).truncatingRemainder(dividingBy: 1)
                    Circle()
                        .strokeBorder(DSColors.component.firstHello.stageAccent, lineWidth: DSStroke.thin)
                        .frame(width: diameter, height: diameter)
                        .scaleEffect(1 + 1.1 * phase)
                        .opacity(1 - phase)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Spoken words

/// A line whose words light up as they are spoken; the rest wait, dimmed, in place.
struct FirstHelloSpokenText: View {
    let words: [String]
    let spoken: Int
    var role: DSTextRole = .screenTitle

    var body: some View {
        words.enumerated().reduce(Text(verbatim: "")) { partial, item in
            let lit = item.offset < spoken
            let word = Text(verbatim: item.element + " ")
                .foregroundStyle(lit ? DSColors.text.primary : DSColors.component.firstHello.stageQuiet)
            return partial + word
        }
        .dsText(role: role)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(DSMotion.quick, value: spoken)
        .accessibilityLabel(Text(verbatim: words.joined(separator: " ")))
    }
}

// MARK: - Buttons

/// The way out of a step: a Text button under the Primary one.
struct FirstHelloTextButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .dsText(role: .button)
                .foregroundStyle(DSColors.text.action)
                .frame(maxWidth: .infinity, minHeight: DSSize.control.minimumTapTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// Close. On a sheet it is the DS Sheet close: a 16 glyph in a 32 circle of bg/raised
/// with its stroke/medium edge, inside a 44 tap area. On the full-screen stage and over
/// the Home overlay, which are not sheets, it is the top bar's plain close icon (24),
/// in the same 44 tap area, so the DS sheet control is not used where it is not specified.
struct FirstHelloCloseButton: View {
    enum Place {
        case sheet
        case bar
    }

    var place = Place.sheet
    var tint = DSColors.text.primary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                switch place {
                case .sheet:
                    // Sheet close: a 16 glyph, sized as the app sizes its icons (by type
                    // size), not stretched to fill a 16 box, which draws it a third larger.
                    Image(dsIcon: .close)
                        .dsIconSize(DSSize.icon.small)
                        .foregroundStyle(DSColors.text.primary)
                        .frame(width: DSSize.fixed.pt32, height: DSSize.fixed.pt32)
                        .background(DSColors.background.raised, in: .circle)
                        .overlay { Circle().strokeBorder(DSColors.stroke.medium, lineWidth: DSStroke.thin) }
                case .bar:
                    // A top bar's close: the 24 icon, sized the same way.
                    Image(dsIcon: .close)
                        .dsIconSize(DSSize.icon.large)
                        .foregroundStyle(tint)
                }
            }
            .frame(width: DSSize.control.minimumTapTarget, height: DSSize.control.minimumTapTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close")
    }
}

/// The DS Radio for a single choice: 20 across, a 2 ring in component/selection/edge when
/// off; when on, the ring and a 10 dot in button/primary (Equal AI's tint for it).
struct FirstHelloRadio: View {
    let isOn: Bool

    var body: some View {
        Circle()
            .strokeBorder(isOn ? DSColors.button.primary : DSColors.component.selection.edge, lineWidth: DSStroke.medium)
            .frame(width: DSSize.icon.medium, height: DSSize.icon.medium)
            .overlay {
                Circle()
                    .fill(DSColors.button.primary)
                    .frame(width: DSSize.icon.medium / 2, height: DSSize.icon.medium / 2)
                    .scaleEffect(isOn ? 1 : 0)
            }
            .animation(DSMotion.springSnappy, value: isOn)
            // The row itself says whether it is chosen.
            .accessibilityHidden(true)
    }
}

// MARK: - Sheets

/// A sheet that opens at the height its content needs, grows with the content and the
/// keyboard, and stops at most of the screen; past that the content scrolls.
struct FirstHelloFittedSheet: ViewModifier {
    /// The content's natural height, measured by the sheet itself.
    let contentHeight: CGFloat

    @State private var keyboardHeight: CGFloat = 0

    private var screenHeight: CGFloat {
        UIScreen.main.bounds.height
    }

    private var height: CGFloat {
        let wanted = max(contentHeight, DSSize.fixed.pt240) + DSSpacing.large + keyboardHeight
        return min(wanted, screenHeight * 0.88)
    }

    func body(content: Content) -> some View {
        content
            .presentationDetents([.height(height)])
            .presentationDragIndicator(.visible)
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
                let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
                keyboardHeight = max(0, screenHeight - (frame?.minY ?? screenHeight))
            }
            .animation(DSMotion.spring, value: height)
    }
}

extension View {
    func firstHelloFittedSheet(contentHeight: CGFloat) -> some View {
        modifier(FirstHelloFittedSheet(contentHeight: contentHeight))
    }

    /// For a page of the flow that scrolls. A scroll view cuts its content off at its
    /// own top edge, which sliced the glow behind a page's picture in a hard line just
    /// under the progress bar. With this the page's top edge is soft: light may reach up
    /// past it, and it, like anything scrolled up there, fades out over the next 64
    /// instead of ending at a line. The bottom and sides still cut, so nothing can run
    /// over the buttons under the page.
    func firstHelloSoftTop() -> some View {
        scrollClipDisabled()
            .mask {
                VStack(spacing: 0) {
                    DSGradient.fadeMask(towards: .top)
                        .frame(height: DSSize.fixed.pt64)
                    Rectangle()
                }
                .padding(.top, -DSSize.fixed.pt64)
            }
    }

    /// Reports this view's height whenever it changes.
    func firstHelloHeight(_ height: Binding<CGFloat>) -> some View {
        onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height.wrappedValue = $0 }
    }
}

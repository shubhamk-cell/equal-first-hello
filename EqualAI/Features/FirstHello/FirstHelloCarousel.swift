//
//  FirstHelloCarousel.swift
//  EqualAI
//
//  LOCAL BUILD: the second layout for the first-hello cards, chosen in Settings: a
//  looping carousel. One card sits in the middle of the screen with an even sliver of
//  its neighbours on both sides; after the last card comes the first, in both
//  directions. It moves on by itself until the user takes over, and an indicator under
//  the cards shows which card is up and how long it has left.
//

import DesignSystem
import SwiftUI

// MARK: - Layout choice

/// The first-hello cards in the layout chosen in Settings: the fanned stack, or the
/// looping carousel. Home and the remaining-cards overlay both show this.
struct FirstHelloCards: View {
    let people: [FirstHelloPerson]
    var heading: Color = DSColors.text.primary
    var gate: FirstHelloGate?
    let onChoose: (FirstHelloPerson) -> Void

    var body: some View {
        switch FirstHelloGate.shared.layout {
        case .stack:
            FirstHelloHomeDeck(people: people, heading: heading, gate: gate, onChoose: onChoose)
        case .carousel:
            FirstHelloCarousel(people: people, heading: heading, gate: gate, onChoose: onChoose)
        }
    }
}

/// equal-ds-new: hello heading. The heading over the cards, in both layouts: one line,
/// "Say a first hello", set large, with the one word that matters in Equal's green and
/// a pen stroke under it that draws itself as the page arrives. Type and one accent,
/// nothing boxed: a heading, never something to tap. Centred, on the cards' own centre
/// line. No second line, nothing to read twice.
struct FirstHelloCardsHeading: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The words' colour: the page's text, or the scrim's when the cards are over one.
    let title: Color

    @State private var isUnderlined = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DSSpacing.small) {
            Text("Say a first")
                .dsText(role: .hero)
                .foregroundStyle(title)
            Text("hello")
                .dsText(role: .hero)
                .foregroundStyle(DSColors.text.action)
                .background(alignment: .bottom) {
                    FirstHelloPenStroke()
                        .trim(from: 0, to: isUnderlined || reduceMotion ? 1 : 0)
                        .stroke(
                            DSColors.text.action,
                            style: StrokeStyle(lineWidth: DSStroke.thick * 2, lineCap: .round, lineJoin: .round)
                        )
                        .frame(height: DSSpacing.compact)
                        // A little wider than the word, and just clear of its letters.
                        .padding(.horizontal, -DSSpacing.xxs)
                        .offset(y: DSSpacing.small)
                }
        }
        // One line at every text size: it shrinks before it would wrap.
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, DSLayout.screenMargin)
        .padding(.top, DSSpacing.xs)
        // Room for the stroke, which hangs under the line.
        .padding(.bottom, DSSpacing.medium)
        // Read as the one sentence it is.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Say a first hello")
        .accessibilityAddTraits(.isHeader)
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation(DSMotion.decelerate(DSMotion.duration.deliberate)) { isUnderlined = true }
        }
    }
}

/// equal-ds-new: pen stroke. An underline as a hand would draw it: across under the
/// word, rising a little, then back on itself with a shorter second pass.
struct FirstHelloPenStroke: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.5))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.25),
            control1: CGPoint(x: rect.minX + rect.width * 0.3, y: rect.minY),
            control2: CGPoint(x: rect.minX + rect.width * 0.7, y: rect.minY + rect.height * 0.08)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + rect.width * 0.3, y: rect.maxY),
            control1: CGPoint(x: rect.minX + rect.width * 0.8, y: rect.minY + rect.height * 0.42),
            control2: CGPoint(x: rect.minX + rect.width * 0.5, y: rect.minY + rect.height * 0.62)
        )
        return path
    }
}

// MARK: - Carousel

struct FirstHelloCarousel: View {
    /// How much of each neighbour shows, the gap between cards, and how much smaller a
    /// neighbour is than the card in the middle.
    private static let sliver = DSSpacing.medium
    private static let gap = DSSpacing.small
    private static let neighbourScale: CGFloat = 0.94
    /// How long a card has the floor before the next one comes by itself.
    private static let dwell: TimeInterval = 5

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @Environment(\.scenePhase) private var scenePhase

    /// The cards to show, in their usual order.
    let people: [FirstHelloPerson]
    /// The heading's colour: the page's text, or the scrim's when the cards are over one.
    private let heading: Color
    private let gate: FirstHelloGate?
    let onChoose: (FirstHelloPerson) -> Void

    /// The card in the middle, counted without end: after the last person comes the
    /// first again, and before the first comes the last. That is what makes it a loop.
    @State private var page = 0
    /// How far the finger has moved the cards sideways.
    @State private var drag: CGFloat = 0
    /// Where the finger was when this drag took hold of the cards; nil while none has.
    @State private var grab: CGFloat?
    /// This drag set off up or down, so it is not for the cards.
    @State private var isOffAxis = false
    /// True for as long as a drag is under way, whether it ends or is cancelled.
    @GestureState private var isPressing = false
    /// True from the moment a finger comes down on the cards.
    @GestureState private var isTouching = false
    /// The user has moved the cards themselves: from then on they stay where they are put.
    @State private var hasTakenOver = false
    /// How far the deal-in has got: 0 nothing, 1 the neighbours, 2 the middle card too.
    @State private var dealt: Int
    @State private var isOnScreen = false
    @State private var turnCount = 0
    /// What a card's button has opened: the call history question, the picker, the share.
    @State private var chooser = FirstHelloChooser()
    /// The room across, so the cards can be given exactly the height they need.
    @State private var width: CGFloat = 0

    /// The cards' own height at this width, so they ask for no more room than they fill
    /// and the heading sits right over them.
    private var stripHeight: CGFloat {
        guard width > 0 else { return FirstHelloCard.fullHeight }
        let side = loops ? Self.sliver + Self.gap : DSLayout.screenMargin
        return min(FirstHelloCard.fullHeight, max(width - side * 2, 0) * FirstHelloCard.tallest)
    }

    /// How far the cards must travel before letting go brings the next one.
    private var throwDistance: CGFloat {
        DSSize.fixed.pt96
    }

    /// One card has nothing to loop to.
    private var loops: Bool {
        people.count > 1
    }

    /// The middle card's place in the usual order.
    private var current: Int {
        wrapped(page, in: people.count)
    }

    /// The cards still take turns by themselves: nobody has taken over, and nothing asks
    /// for stillness.
    private var takesTurns: Bool {
        loops && !hasTakenOver && !reduceMotion && !isVoiceOverOn
    }

    /// The time is running for the card in the middle. It stops for a finger on the
    /// cards, an open sheet, a call on the stage, another tab and the app in the background.
    private var isRunning: Bool {
        let stage = FirstHelloGate.shared
        let isFree = !isTouching && !isPressing && grab == nil && !chooser.isBusy
        let isQuiet = stage.active == nil && !stage.isWelcoming && !stage.isMovingUp
        return takesTurns && isFree && isQuiet && isOnScreen && scenePhase == .active && dealt > 1
    }

    /// `gate` is given on Home, where the cards are dealt in after onboarding.
    init(
        people: [FirstHelloPerson],
        heading: Color = DSColors.text.primary,
        gate: FirstHelloGate? = nil,
        onChoose: @escaping (FirstHelloPerson) -> Void
    ) {
        self.people = people
        self.heading = heading
        self.gate = gate
        self.onChoose = onChoose
        _dealt = State(initialValue: gate?.owesArrival == true ? 0 : 2)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpacing.compact) {
            FirstHelloCardsHeading(title: heading)
                .opacity(dealt > 0 ? DSOpacity.full : DSOpacity.hidden)
            cards
            if loops {
                FirstHelloCarouselProgress(
                    count: people.count,
                    current: current,
                    isRunning: isRunning,
                    showsTime: takesTurns,
                    dwell: Self.dwell
                ) {
                    turn(by: 1, isUsers: false)
                }
                .opacity(dealt > 1 ? DSOpacity.full : DSOpacity.hidden)
                // With the page's own bottom margin, this keeps it clear of the tab bar.
                .padding(.bottom, DSSpacing.small)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .sensoryFeedback(.selection, trigger: turnCount)
        .sensoryFeedback(.impact(weight: .medium), trigger: dealt)
        .onAppear { isOnScreen = true }
        .onDisappear { isOnScreen = false }
        .onChange(of: people) { old, new in
            stay(from: old, in: new)
        }
        // The finger is up, however the drag ended: nothing stays where it was dropped.
        .onChange(of: isPressing) { _, isPressing in
            if !isPressing {
                letGo()
            }
        }
        .firstHelloChoiceSheets(chooser, onChoose: onChoose)
        .task(id: gate?.arrivalCount) {
            await dealIn()
        }
    }

    /// The cards run the full width of the screen, so the neighbours' slivers reach its
    /// edges. They take the height they are offered, up to the card's full size.
    private var cards: some View {
        GeometryReader { proxy in
            strip(in: proxy.size)
                // Reduce Motion: the next card fades in over the last, and nothing travels.
                .id(reduceMotion ? "\(page)" : "")
                .transition(.opacity)
        }
        .frame(maxHeight: stripHeight)
        .contentShape(.rect)
        .gesture(dragGesture)
        // A finger resting on the cards holds them, before it has moved at all.
        .simultaneousGesture(
            DragGesture(minimumDistance: 0).updating($isTouching) { _, isTouching, _ in isTouching = true }
        )
        .accessibilityAction(named: "Next card") { turn(by: 1, isUsers: true) }
        .accessibilityAction(named: "Previous card") { turn(by: -1, isUsers: true) }
    }

    /// The cards follow the finger sideways and snap one at a time.
    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: DSSpacing.compact)
            .updating($isPressing) { _, isPressing, _ in isPressing = true }
            .onChanged { value in
                guard loops, !isOffAxis else { return }
                guard let grab else {
                    // The first move the cards can take. Up-and-down drags are left alone.
                    if abs(value.translation.height) > abs(value.translation.width) {
                        isOffAxis = true
                    } else {
                        grab = value.translation.width
                    }
                    return
                }
                drag = value.translation.width - grab
            }
            .onEnded { value in
                guard let grab else { return }
                let moved = value.translation.width - grab
                let thrown = value.predictedEndTranslation.width - grab
                self.grab = nil
                guard abs(moved) > throwDistance || abs(thrown) > throwDistance * 3 else {
                    turn(by: 0, isUsers: false)
                    return
                }
                // Towards the leading side brings the next card, the other way the last one.
                turn(by: (abs(thrown) > abs(moved) ? thrown : moved) < 0 ? 1 : -1, isUsers: true)
            }
    }

    /// The card in the middle and two on each side of it: enough for the slivers, and for
    /// the card that comes into view as the others move over. Which person each one shows
    /// wraps around, so the same card can be both the one before and the one after.
    private func strip(in size: CGSize) -> some View {
        let scale = reduceMotion ? 1 : Self.neighbourScale
        let side = loops ? Self.sliver + Self.gap : DSLayout.screenMargin
        let cardWidth = max(size.width - side * 2, 0)
        // Never so tall for its width that it looks thin.
        let cardHeight = min(size.height, FirstHelloCard.fullHeight, cardWidth * FirstHelloCard.tallest)
        // From one card's middle to the next one's. With this the gap between two cards
        // stays the same while one grows and the other shrinks.
        let step = cardWidth * (1 + scale) / 2 + Self.gap
        let shown = loops ? Array(page - 2 ... page + 2) : [page]
        return ZStack {
            ForEach(shown, id: \.self) { index in
                let person = people[wrapped(index, in: people.count)]
                // 0 in the middle, 1 for the card after it, -1 for the one before.
                let away = CGFloat(index - page) + drag / step
                let near = min(abs(away), 1)
                FirstHelloCard(
                    person: person,
                    depth: near,
                    height: cardHeight,
                    drag: index == page ? drag : 0,
                    position: index == page ? position : nil
                ) {
                    chooser.choose(person, onChoose: onChoose)
                }
                .frame(width: cardWidth)
                // It grows to full size as it reaches the middle.
                .scaleEffect(1 - (1 - scale) * near)
                .offset(x: place(away, step: step, neighbour: cardWidth * scale + Self.gap))
                // Not dealt yet: waiting off the trailing edge, leaning into its way in. The
                // cards arrive from the side they are swiped along. Reduce Motion keeps a
                // card in place and lets it fade in.
                .offset(x: isDealt(index) || reduceMotion ? 0 : size.width)
                .rotationEffect(.degrees(isDealt(index) || reduceMotion ? 0 : 8))
                .opacity(reduceMotion && !isDealt(index) ? DSOpacity.hidden : DSOpacity.full)
                .zIndex(index == page ? 1 : 0)
                .allowsHitTesting(index == page)
                // Only the middle card is read: its copies at the sides are not read again.
                .accessibilityHidden(index != page)
            }
        }
        .frame(width: size.width, height: size.height)
    }

    /// How far from the middle of the screen a card sits.
    private func place(_ away: CGFloat, step: CGFloat, neighbour: CGFloat) -> CGFloat {
        let far = abs(away)
        guard far > 1 else { return away * step }
        return (away < 0 ? -1 : 1) * (step + (far - 1) * neighbour)
    }

    /// Where the middle card comes in the usual order, for VoiceOver: "Card 1 of 3".
    private var position: String? {
        loops ? "Card \(current + 1) of \(people.count)" : nil
    }

    private func wrapped(_ index: Int, in count: Int) -> Int {
        count > 0 ? ((index % count) + count) % count : 0
    }

    /// Moves on by `steps` cards, or settles back when it is 0. A move the user made
    /// ends the cards' taking turns by themselves.
    private func turn(by steps: Int, isUsers: Bool) {
        if isUsers {
            hasTakenOver = true
            turnCount += 1
        }
        withAnimation(reduceMotion ? DSMotion.quick : DSMotion.spring) {
            if loops {
                page += steps
            }
            drag = 0
        }
    }

    /// The finger is up. A drag that ended the usual way has been dealt with already;
    /// one that was cancelled leaves the cards where they were dropped, so they settle.
    private func letGo() {
        isOffAxis = false
        guard grab != nil else { return }
        grab = nil
        turn(by: 0, isUsers: false)
    }

    /// A person has left the cards, after their call. The card in the middle stays if its
    /// person is still here; otherwise the one who came next takes the middle.
    private func stay(from old: [FirstHelloPerson], in new: [FirstHelloPerson]) {
        drag = 0
        guard !old.isEmpty, !new.isEmpty else {
            page = 0
            return
        }
        let was = wrapped(page, in: old.count)
        let next = (0 ..< old.count).lazy
            .map { old[(was + $0) % old.count] }
            .compactMap { person in new.firstIndex { $0.id == person.id } }
            .first
        page = next ?? 0
    }

    /// The neighbours land first, the middle card last.
    private func isDealt(_ index: Int) -> Bool {
        index == page ? dealt > 1 : dealt > 0
    }

    /// After onboarding the cards are dealt onto Home. Played once per arrival.
    private func dealIn() async {
        guard let gate, gate.owesArrival else { return }
        if !reduceMotion {
            dealt = 0
        }
        // The welcome plays first; the cards wait their turn behind it.
        while gate.isWelcoming {
            try? await Task.sleep(for: .milliseconds(120))
            if Task.isCancelled {
                return
            }
        }
        gate.playedArrivalCount = gate.arrivalCount
        guard !reduceMotion else {
            withAnimation(DSMotion.standard) { dealt = 2 }
            return
        }
        for count in 1 ... 2 {
            try? await Task.sleep(for: .milliseconds(200))
            withAnimation(DSMotion.springBouncy) { dealt = count }
        }
    }
}

// MARK: - Progress

/// equal-ds-new: carousel-progress. One dot per card, in the DS Pager dots' colours and
/// gaps. The dot of the card in the middle is a short pill that fills while that card has
/// the floor; when it is full, the next card comes. Once the cards no longer take turns by
/// themselves the pill is simply full.
struct FirstHelloCarouselProgress: View {
    /// What the clock restarts for: another card in the middle, or the time starting or stopping.
    private struct Run: Equatable {
        let current: Int
        let isRunning: Bool
    }

    private static let frame: Duration = .milliseconds(33)

    let count: Int
    let current: Int
    /// The time is running: the pill is filling.
    let isRunning: Bool
    /// False once the cards no longer take turns by themselves.
    let showsTime: Bool
    let dwell: TimeInterval
    let onFull: () -> Void

    /// How much of the middle card's time has gone, 0 to 1.
    @State private var filled: CGFloat = 0

    var body: some View {
        let dot = DSSpacing.xs + DSSpacing.xxs
        HStack(spacing: dot) {
            ForEach(0 ..< count, id: \.self) { index in
                let isCurrent = index == current
                let width = isCurrent ? DSSpacing.large : dot
                Capsule()
                    .fill(DSColors.fill.strong)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(DSColors.button.primary)
                            .frame(width: isCurrent ? width * (showsTime ? filled : 1) : 0)
                    }
                    .clipShape(.capsule)
                    .frame(width: width, height: isCurrent ? DSSize.fixed.pt8 : dot)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: DSSize.fixed.pt8)
        .animation(DSMotion.quick, value: current)
        .animation(DSMotion.quick, value: showsTime)
        .onChange(of: current) { filled = 0 }
        .task(id: Run(current: current, isRunning: isRunning)) {
            await run()
        }
        // The card in the middle says where it is; this would only say it again.
        .accessibilityHidden(true)
    }

    /// Fills the pill while the time runs. Stopping keeps what has filled, so the time
    /// carries on from there.
    private func run() async {
        guard isRunning, dwell > 0 else { return }
        let clock = ContinuousClock()
        var last = clock.now
        while !Task.isCancelled {
            try? await Task.sleep(for: Self.frame)
            if Task.isCancelled {
                return
            }
            let now = clock.now
            let passed = now - last
            last = now
            let seconds = Double(passed.components.seconds) + Double(passed.components.attoseconds) / 1e18
            filled = min(filled + seconds / dwell, 1)
            if filled >= 1 {
                filled = 0
                onFull()
            }
        }
    }
}

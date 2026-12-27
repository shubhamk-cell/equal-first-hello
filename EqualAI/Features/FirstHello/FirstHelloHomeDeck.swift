//
//  FirstHelloHomeDeck.swift
//  EqualAI
//
//  LOCAL BUILD: the first-hello cards on a new user's Home, under the dashboard
//  carousel. A slightly fanned stack, like a hand of cards: the front card sits straight
//  in the middle, with one card leaning out on each side of it, so the heading, the
//  front card and the fan share one centre line. A swipe sends the front card to the
//  back in plain sight: it is drawn out to the side, drops behind the others and slides
//  back in underneath, while the rest each move up one place.
//

import DesignSystem
import SwiftUI

struct FirstHelloHomeDeck: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The cards to show, in their usual order.
    let people: [FirstHelloPerson]
    /// The heading's colour: the page's text, or the scrim's when the deck is over one.
    private let heading: Color
    private let gate: FirstHelloGate?
    let onChoose: (FirstHelloPerson) -> Void

    /// The deck, front card first.
    @State private var order: [FirstHelloPerson]
    /// Cards dealt in so far, from the back of the deck.
    @State private var dealt: Int
    /// How far the finger has moved the front card sideways.
    @State private var drag: CGFloat = 0
    /// Where the finger was when this drag took hold of the front card; nil while none has.
    @State private var grab: CGFloat?
    /// This drag set off up or down, so it is not for the deck.
    @State private var isOffAxis = false
    /// True for as long as a finger is down on the deck, whether its drag ends or is cancelled.
    @GestureState private var isPressing = false
    /// The card sliding out to the side on its way to the back. The deck waits for it to get there.
    @State private var leavingID: String?
    /// Cards out at the side, by the side they went to: -1 leading, 1 trailing.
    @State private var aside: [String: CGFloat] = [:]
    /// Cards sliding back in at the back of the fan. They hold the last place until they are in it.
    @State private var tucking: Set<String> = []
    @State private var restackCount = 0
    /// The hint: the front card slides aside a little by itself until the user has swiped once.
    @State private var lean: CGFloat = 0
    @State private var hasSwiped = false
    /// What a card's button has opened: the call history question, the picker, the share.
    @State private var chooser = FirstHelloChooser()
    /// The room across, so the fan can be given exactly the height it needs.
    @State private var width: CGFloat = 0

    /// The fan's own height at this width: the front card at its tallest for its width,
    /// and the little its leaning corners take. With this the fan asks for no more room
    /// than it fills, so the heading sits right over the cards and whatever is spare
    /// goes above and below the two of them together.
    private var fanHeight: CGFloat {
        guard width > 0 else { return FirstHelloCard.fullHeight + DSSpacing.xl }
        let area = max(width - DSLayout.screenMargin * 2, 0)
        let reach = order.count > 1 ? FirstHelloCard.peek : 0
        let cardWidth = max(area - max(reach - (DSLayout.screenMargin - DSSpacing.small), 0) * 2, 0)
        return min(FirstHelloCard.fullHeight, cardWidth * FirstHelloCard.tallest) + DSSpacing.small
    }

    /// How far a card must travel before letting go sends it to the back.
    private var throwDistance: CGFloat {
        DSSize.fixed.pt96
    }

    /// 0 while the front card rests, 1 once it has gone far enough to leave, or is leaving.
    /// The cards behind turn towards straight by this much, so the fan moves with the finger.
    private var progress: CGFloat {
        leavingID == nil ? min(abs(drag + lean) / throwDistance, 1) : 1
    }

    /// `gate` is given on Home, where the deck deals in after onboarding.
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
        _order = State(initialValue: people)
        _dealt = State(initialValue: gate?.owesArrival == true ? 0 : people.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpacing.compact) {
            FirstHelloCardsHeading(title: heading)
                .opacity(dealt > 0 ? DSOpacity.full : DSOpacity.hidden)
            cards
                // Nothing sits under the fan. This gap, with the page's own bottom margin,
                // keeps the cards clear of the tab bar.
                .padding(.bottom, DSSpacing.small)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .sensoryFeedback(.impact(weight: .light), trigger: restackCount)
        .sensoryFeedback(.impact(weight: .medium), trigger: dealt)
        .onChange(of: people) { _, people in
            withAnimation(DSMotion.spring) {
                order = order.filter(people.contains) + people.filter { !order.contains($0) }
                // A card caught mid-move takes its place in the fan like the rest.
                leavingID = nil
                aside = [:]
                tucking = []
                drag = 0
            }
            dealt = max(dealt, order.count)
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
            await hintAtSwiping()
        }
    }

    /// The fan takes the height it is offered, up to the card's full size and the drop
    /// of the last card's corner below it.
    private var cards: some View {
        GeometryReader { proxy in
            fan(in: proxy.size)
                // Reduce Motion: a new order fades in over the old one, and nothing travels.
                .id(reduceMotion ? order.map(\.id).joined(separator: " ") : "")
                .transition(.opacity)
        }
        .frame(maxHeight: fanHeight)
        .padding(.horizontal, DSLayout.screenMargin)
        // The cards behind take a drag too, not only the front one.
        .contentShape(.rect)
        .gesture(dragGesture)
        .accessibilityAction(named: "Next card") { sendToBack(towards: -1) }
    }

    /// The front card follows the finger sideways only: square, level and fully there.
    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: DSSpacing.compact)
            .updating($isPressing) { _, isPressing, _ in isPressing = true }
            .onChanged { value in
                // One card has nowhere to go, and a card on its way out is not interrupted.
                guard order.count > 1, leavingID == nil, !isOffAxis else { return }
                guard let grab else {
                    // The first move the deck can take. Up-and-down drags are left alone.
                    if abs(value.translation.height) > abs(value.translation.width) {
                        isOffAxis = true
                    } else {
                        // From here, not from where the finger first came down, so a
                        // swipe begun while the last card was leaving picks up smoothly.
                        grab = value.translation.width
                        lean = 0
                    }
                    return
                }
                drag = value.translation.width - grab
            }
            .onEnded { value in
                guard let grab, leavingID == nil else { return }
                let moved = value.translation.width - grab
                let thrown = value.predictedEndTranslation.width - grab
                self.grab = nil
                if abs(moved) > throwDistance || abs(thrown) > throwDistance * 3 {
                    sendToBack(towards: (abs(thrown) > abs(moved) ? thrown : moved) < 0 ? -1 : 1)
                } else {
                    settle()
                }
            }
    }

    /// Everything here shares one centre line: the heading, the front card and the fan.
    /// Every card is the same size. The front one is straight; the next leans out to the
    /// leading side and the one after to the trailing side, so an edge shows on each side
    /// of the front card, wider at the top. They turn about a point well below the
    /// cards, like a hand of cards held low, so the corners hardly rise or drop. Any
    /// further cards lie straight underneath, out of sight.
    private func fan(in size: CGSize) -> some View {
        let count = order.count
        // How far a leaning card reaches out at its top corner.
        let reach = count > 1 ? FirstHelloCard.peek : 0
        // The fan may reach into the page margin, up to a small gap from the screen edge.
        let spill = DSLayout.screenMargin - DSSpacing.small
        // What the fan needs beyond the margin is left free on both sides of the front card.
        let cardWidth = max(size.width - max(reach - spill, 0) * 2, 0)
        // As tall as the room allows, less a little for the leaning corners, and never
        // so tall for its width that it looks thin.
        let cardHeight = min(max(size.height - DSSpacing.small, 0), FirstHelloCard.fullHeight, cardWidth * FirstHelloCard.tallest)
        // The lean that shows that much at the top corner, in radians. The corner is two
        // card heights from the point the cards turn about.
        let slant = Double(asin(min(FirstHelloCard.peek / max(cardHeight * FirstHelloCard.hinge.y, 1), 1)))
        return ZStack {
            // Poster cards: a soft pool of the front card's colour under the stack, so it
            // sits in a light of its own instead of on a flat page.
            if FirstHelloGate.shared.cardStyle == .poster, let front = order.first(where: { aside[$0.id] == nil }) {
                Ellipse()
                    .fill(FirstHelloCard.glow(of: front.tint))
                    .frame(width: cardWidth * 0.8, height: DSSize.fixed.pt96)
                    .blur(radius: DSSpacing.xxl)
                    .offset(y: cardHeight / 2 - DSSpacing.large)
                    .opacity(dealt >= count ? DSOpacity.full : DSOpacity.hidden)
                    .animation(DSMotion.emphasized, value: front.id)
                    .accessibilityHidden(true)
            }
            ForEach(Array(order.enumerated()), id: \.element.id) { index, person in
                let isHeld = index == 0 && aside[person.id] == nil && !tucking.contains(person.id)
                FirstHelloCard(
                    person: person,
                    depth: min(place(of: person, at: index), covered(at: index)),
                    height: cardHeight,
                    drag: isHeld ? drag + lean : 0,
                    position: position(of: person)
                ) {
                    chooser.choose(person, onChoose: onChoose)
                }
                .frame(width: cardWidth)
                .rotationEffect(.radians(slant * turn(of: person, at: index)), anchor: FirstHelloCard.hinge)
                .offset(x: shift(of: person, isHeld: isHeld, cardWidth: cardWidth))
                // Not dealt yet: waiting off the trailing edge, leaning into its way in. The
                // cards arrive from the side they are swiped along, so the first thing the
                // page shows is which way they move. Reduce Motion keeps a card in place
                // and lets it fade in.
                .offset(x: isDealt(index) || reduceMotion ? 0 : size.width + DSLayout.screenMargin * 2)
                .rotationEffect(.degrees(isDealt(index) || reduceMotion ? 0 : 8))
                .opacity(reduceMotion && !isDealt(index) ? DSOpacity.hidden : DSOpacity.full)
                .zIndex(Double(count - index))
                .allowsHitTesting(index == 0 && leavingID == nil)
                .accessibilityHidden(index != 0)
            }
        }
        // The stack sits in the middle of the room it has.
        .frame(width: size.width, height: size.height)
    }

    /// Where a card comes in the usual order, for VoiceOver: "Card 1 of 3". The dots used
    /// to say this. With one card there is nothing to say.
    private func position(of person: FirstHelloPerson) -> String? {
        guard people.count > 1, let index = people.firstIndex(where: { $0.id == person.id }) else { return nil }
        return "Card \(index + 1) of \(people.count)"
    }

    /// A card's place in the stack: 0 in front, 1 behind it, and so on; in between while
    /// the stack moves up.
    private func place(of person: FirstHelloPerson, at index: Int) -> CGFloat {
        // Out at the side it is still the card it was: the one on top.
        if aside[person.id] != nil {
            return 0
        }
        if tucking.contains(person.id) {
            return CGFloat(order.count - 1)
        }
        return index == 0 ? 0 : CGFloat(index) - progress
    }

    /// How many cards lie on a card so far. While the stack is being dealt that is fewer
    /// than its place: a card lands with its content showing, and loses it as the next
    /// one lands on top.
    private func covered(at index: Int) -> CGFloat {
        CGFloat(max(index - (order.count - dealt), 0))
    }

    /// Which way a card leans, and how much: -1 out to the leading side, 1 out to the
    /// trailing side, 0 straight. The card behind the front one leans to the leading
    /// side, the next to the trailing side, and any further ones lie straight. In between
    /// while the stack moves up. A card drawn out to one side leans that way as it goes,
    /// so its edge runs along the leaning card it passes and it comes clear of the stack.
    private func turn(of person: FirstHelloPerson, at index: Int) -> Double {
        if let side = aside[person.id] {
            return side < 0 ? -1 : 1
        }
        let place = Double(place(of: person, at: index))
        switch place {
        case ..<1: return -place
        case ..<2: return place * 2 - 3
        case ..<3: return 3 - place
        default: return 0
        }
    }

    /// How far a card is from its place, sideways. Out at the side it is one card's width
    /// away and a little more: just clear of the stack, so it can drop behind without
    /// cutting through the card now in front.
    private func shift(of person: FirstHelloPerson, isHeld: Bool, cardWidth: CGFloat) -> CGFloat {
        if let side = aside[person.id] {
            return side * (cardWidth + DSSpacing.xs)
        }
        return isHeld ? drag + lean : 0
    }

    /// The finger is up. A drag that ended the usual way has been dealt with already;
    /// one that was cancelled leaves the front card where it was dropped, so it goes home.
    private func letGo() {
        isOffAxis = false
        guard grab != nil else { return }
        grab = nil
        settle()
    }

    private func settle() {
        withAnimation(reduceMotion ? DSMotion.quick : DSMotion.springBouncy) {
            drag = 0
            tucking = []
        }
    }

    /// One move, in plain sight: the front card is drawn out to the side it was sent to
    /// while every card behind turns a step towards straight; clear of the stack it drops
    /// behind; then it slides back in under the others and settles as the last card of
    /// the fan, with a small bounce so the eye lands on where it went.
    private func sendToBack(towards side: CGFloat) {
        guard leavingID == nil, order.count > 1, let front = order.first else { return }
        hasSwiped = true
        guard !reduceMotion else {
            withAnimation(DSMotion.quick) {
                order.append(order.removeFirst())
                drag = 0
                lean = 0
            }
            restackCount += 1
            return
        }
        // It carries on from the finger and slows to a stop at the side, where it turns back.
        withAnimation(DSMotion.decelerate(DSMotion.duration.slow)) {
            leavingID = front.id
            aside[front.id] = side
            lean = 0
            // A card still sliding in goes back to following the stack.
            tucking = []
        } completion: {
            turn(front.id)
        }
    }

    /// The furthest point. The card is clear of the stack, so what is in front of what can
    /// change here without it cutting through anything; no card moves. From here the next
    /// swipe is taken, while this card makes its way back in.
    private func turn(_ id: String) {
        guard leavingID == id, order.first?.id == id else { return }
        order.append(order.removeFirst())
        drag = 0
        leavingID = nil
        restackCount += 1
        withAnimation(DSMotion.springBouncy) {
            aside[id] = nil
            tucking.insert(id)
        } completion: {
            land(id)
        }
    }

    /// In its place. It follows the stack again, unless a finger is moving the stack just
    /// now: then it joins when the finger lets go.
    private func land(_ id: String) {
        guard grab == nil else { return }
        tucking.remove(id)
    }

    /// The back card lands first, the front one last.
    private func isDealt(_ index: Int) -> Bool {
        order.count - index <= dealt
    }

    /// After onboarding the deck is dealt onto Home card by card. Played once per arrival.
    private func dealIn() async {
        guard let gate, gate.owesArrival else { return }
        if !reduceMotion {
            dealt = 0
        }
        // The welcome plays first; the deck waits its turn behind it.
        while gate.isWelcoming {
            try? await Task.sleep(for: .milliseconds(120))
            if Task.isCancelled {
                return
            }
        }
        gate.playedArrivalCount = gate.arrivalCount
        guard !reduceMotion else {
            withAnimation(DSMotion.standard) { dealt = order.count }
            return
        }
        for count in 1 ... max(order.count, 1) {
            try? await Task.sleep(for: .milliseconds(170))
            withAnimation(DSMotion.springBouncy) { dealt = count }
        }
    }

    /// A few small slides of the front card towards the fan and back, a beat apart, then
    /// it stops asking. The same move a swipe starts with; the card stays straight.
    private func hintAtSwiping() async {
        guard !reduceMotion, order.count > 1 else { return }
        for _ in 0 ..< 3 {
            try? await Task.sleep(for: .milliseconds(1_600))
            if Task.isCancelled || hasSwiped {
                return
            }
            guard drag == 0, grab == nil, leavingID == nil, order.count > 1 else { continue }
            withAnimation(DSMotion.standard) { lean = -DSSpacing.xl }
            try? await Task.sleep(for: .milliseconds(420))
            withAnimation(DSMotion.springBouncy) { lean = 0 }
            try? await Task.sleep(for: .milliseconds(3_600))
        }
    }
}

// MARK: - Card

/// equal-ds-new: intro-card. One thing a new user can do. It is drawn one of two ways,
/// chosen in Settings: the classic card, a round photo with the words and the button
/// centred under it; or a poster, a picture across the top that melts into the card's
/// ground, with the words on the leading edge.
struct FirstHelloCard: View {
    /// How far a leaning card shows past the front one at its top corner, and the point
    /// the cards turn about: under the middle of the card, one card height below it.
    static let peek = DSSpacing.medium
    static let hinge = UnitPoint(x: 0.5, y: 2)
    /// How fast the content comes in as a card is uncovered: all there a third of the way.
    private static let reveal: CGFloat = 3
    /// The tallest a card gets, and the tallest it gets for its width: past that it
    /// starts to look thin.
    static let fullHeight = DSSize.fixed.pt400 + DSSize.fixed.pt200
    static let tallest: CGFloat = 1.45

    let person: FirstHelloPerson
    /// 0 for the front card, 1 for the one behind it, and so on; in between while it moves up.
    let depth: CGFloat
    /// One height for every card in the fan.
    var height = FirstHelloCard.fullHeight
    /// How far the card is being dragged: the picture lags a little behind.
    var drag: CGFloat = 0
    /// Where the card comes in the usual order ("Card 1 of 3"), for VoiceOver.
    var position: String?
    let onChoose: () -> Void

    private static let space = "first-hello-card"

    /// The favourites card: whose photo is up.
    @State private var face = 0
    /// Classic: where the middle of the picture is, for the ripples behind it.
    @State private var focusY: CGFloat?
    /// Classic: the card's own width, so the greeting bubble can stay inside it.
    @State private var width: CGFloat = 0

    /// Classic: a photo grows with the card, between its smallest and largest sizes.
    private var portrait: CGFloat {
        min(max(height * 0.3, DSSize.fixed.pt80), DSSize.fixed.pt160)
    }

    /// Classic: an illustration has no frame of its own, so it is given a little more room.
    private var artHeight: CGFloat {
        min(max(height * 0.38, DSSize.fixed.pt96), DSSize.fixed.pt200 + DSSpacing.large)
    }

    /// On a short screen the card's margins tighten rather than squeezing its words.
    private var inset: CGFloat {
        height < DSSize.fixed.pt320 + DSSpacing.small ? DSSpacing.medium : DSSpacing.large
    }

    private var isTop: Bool {
        depth < 0.5
    }

    /// How much of the content shows: all of it in front, none one place back. It comes
    /// in early as the card in front moves off, so the part being uncovered is never blank.
    private var showing: CGFloat {
        min(max((1 - depth) * Self.reveal, 0), 1)
    }

    /// The little greeting over the picture: the favourite whose photo is up, or the card's own.
    private var hello: String {
        person.kind == .favourites && !person.faces.isEmpty ? person.faces[face % person.faces.count].hello : person.hello
    }

    var body: some View {
        let isPoster = FirstHelloGate.shared.cardStyle == .poster
        Group {
            if isPoster {
                poster
            } else {
                classic
            }
        }
        // A card shows its picture, words and button only while nothing covers it. Behind
        // another card it is just its coloured surface and edge, so no part of a button
        // shows past the card in front.
        .opacity(showing)
        .allowsHitTesting(showing > 0)
        .accessibilityHidden(showing == 0)
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background {
            // Classic: call ripples start at the middle of the round photo.
            FirstHelloCardSurface(
                tint: Self.ground(of: person.tint),
                glow: Self.glow(of: person.tint),
                focusY: isPoster ? height / 2 : focusY ?? inset + portrait / 2,
                hasRipples: !isPoster
            )
        }
        .coordinateSpace(.named(Self.space))
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .clipShape(.rect(cornerRadius: DSRadius.xl))
        .overlay {
            RoundedRectangle(cornerRadius: DSRadius.xl)
                .strokeBorder(DSColors.component.firstHello.cardEdge, lineWidth: DSStroke.thin)
        }
        .dsShadow(isTop ? DSElevation.level2 : DSElevation.level1)
    }

    private var button: some View {
        Button(action: onChoose) {
            Label(person.cta, dsIcon: person.kind == .invite ? .share : .call)
        }
        .buttonStyle(.primary)
    }

    // MARK: Classic

    /// The picture and the words sit together in the middle of the room above the button.
    private var classic: some View {
        VStack(spacing: DSSpacing.medium) {
            Spacer(minLength: 0)
            classicPicture
                .offset(x: -drag / 14)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.frame(in: .named(Self.space)).midY
                } action: { middle in
                    focusY = middle
                }
            VStack(spacing: DSLayout.titleGap) {
                Text(verbatim: person.cardTitle)
                    .dsText(role: .sheetTitle)
                    .foregroundStyle(DSColors.text.primary)
                Text(verbatim: person.cardDetail)
                    .dsText(role: .description)
                    .foregroundStyle(DSColors.text.secondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            // One element: the card's words, then where it comes in the order.
            .accessibilityElement(children: .combine)
            .accessibilityValue(position ?? "")
            Spacer(minLength: 0)
            button
        }
        .padding(inset)
    }

    /// A round photo for someone known, changing faces for the favourites still to be
    /// picked, and an illustration for the two cards that are not about a person.
    @ViewBuilder
    private var classicPicture: some View {
        if person.kind == .favourites, !person.faces.isEmpty {
            FirstHelloFavouriteFaces(faces: person.faces, diameter: portrait, isTurning: isTop, front: $face)
                .overlay(alignment: .topTrailing) {
                    greeting(hello)
                }
        } else if person.kind == .invite, let art = person.art {
            FirstHelloInviteArt(art: art, height: artHeight, isLive: isTop, glow: Self.glow(of: person.tint))
        } else if person.kind == .assistant, let art = person.art {
            FirstHelloAssistantArt(art: art, height: artHeight, isLive: isTop, glow: Self.glow(of: person.tint))
        } else if let art = person.art {
            Image(art)
                .resizable()
                .scaledToFit()
                .frame(height: artHeight)
                .accessibilityHidden(true)
        } else {
            FirstHelloPortrait(person: person, diameter: portrait)
                .overlay(alignment: .topTrailing) {
                    greeting(hello)
                }
        }
    }

    /// The bubble hangs off the photo's top corner, reaching out to the side. It reaches
    /// no further than the card's padding, so the card's edge never cuts it; a long
    /// greeting grows back over the photo instead.
    private func greeting(_ text: String) -> some View {
        let room = max((width - inset * 2 - portrait) / 2, 0)
        return FirstHelloHelloBubble(text: text, isShown: isTop)
            .offset(x: min(portrait * 0.62, room), y: -DSSpacing.compact)
    }

    // MARK: Poster

    /// Top to bottom: the picture, in all the room the rest leaves; the words; the button.
    private var poster: some View {
        VStack(alignment: .leading, spacing: 0) {
            picture
            VStack(alignment: .leading, spacing: DSSpacing.medium) {
                words
                button
            }
            .padding(.horizontal, inset)
            .padding(.top, DSSpacing.compact)
            .padding(.bottom, inset)
        }
    }

    /// A photo runs edge to edge and melts into the card below it. The favourites card
    /// moves through its photos. An illustration, or the initials of someone picked from
    /// contacts, sits in the middle of the same room.
    private var picture: some View {
        ZStack {
            if person.kind == .favourites, !person.faces.isEmpty {
                FirstHelloFavouritePhotos(faces: person.faces, isTurning: isTop, front: $face)
                    .mask { melt }
            } else if let art = person.art {
                Image(art)
                    .resizable()
                    .scaledToFit()
                    .padding(inset)
                    .offset(x: -drag / 14)
            } else if let photo = person.portraits.first {
                Color.clear
                    .overlay {
                        Image(photo)
                            .resizable()
                            .scaledToFill()
                            // A little larger than its window, so it can lag behind the drag.
                            .scaleEffect(1.08)
                            .offset(x: -drag / 14)
                    }
                    .clipped()
                    .mask { melt }
            } else if let initials = person.initials {
                DSContactAvatarView(content: .initials(initials), size: DSSize.fixed.pt120)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topTrailing) {
            if !hello.isEmpty {
                FirstHelloHelloBubble(text: hello, isShown: isTop)
                    .padding(DSSpacing.medium)
            }
        }
        .accessibilityHidden(true)
    }

    /// Solid over the top, fading out over the bottom third: a photo melts into the card.
    private var melt: some View {
        let solid = DSColors.background.primary
        return DSGradient.linearGradient(
            colors: [solid, solid, solid, solid.opacity(DSOpacity.hidden)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// What kind of card it is, what it does, and one line more. One element for
    /// VoiceOver: the words, then where the card comes in the order.
    private var words: some View {
        VStack(alignment: .leading, spacing: DSLayout.titleGap) {
            if !person.eyebrow.isEmpty {
                Text(verbatim: person.eyebrow)
                    .dsText(role: .label)
                    .foregroundStyle(DSColors.text.secondary)
            }
            Text(verbatim: person.cardTitle)
                .dsText(role: .sheetTitle)
                .foregroundStyle(DSColors.text.primary)
            Text(verbatim: person.cardDetail)
                .dsText(role: .description)
                .foregroundStyle(DSColors.text.secondary)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityValue(position ?? "")
    }

    /// A card's ground colours, top to bottom.
    static func ground(of tint: FirstHelloPerson.Tint) -> [Color] {
        let palette = DSColors.component.firstHello
        return switch tint {
        case .lilac: [palette.cardLilacTop, palette.cardLilacBottom]
        case .sky: [palette.cardSkyTop, palette.cardSkyBottom]
        case .blush: [palette.cardBlushTop, palette.cardBlushBottom]
        // The dashboard's Meet Your Assistant card, in the stack.
        case .mint: [DSColors.component.dashboardCard.assistantTop, DSColors.component.dashboardCard.assistantBottom]
        }
    }

    /// The second colour that pools low on a card, and under the stack when it is in front.
    static func glow(of tint: FirstHelloPerson.Tint) -> Color {
        let palette = DSColors.component.firstHello
        return switch tint {
        case .lilac: palette.cardLilacGlow
        case .sky: palette.cardSkyGlow
        case .blush: palette.cardBlushGlow
        case .mint: DSColors.component.dashboardCard.assistantAccent
        }
    }
}

/// The greeting Equal will open with, floating by the portrait. It pops in when its
/// card comes to the top and bobs gently after that.
private struct FirstHelloHelloBubble: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let text: String
    let isShown: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || !isShown)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            Text(verbatim: text)
                .dsText(role: .label)
                .foregroundStyle(DSColors.text.primary)
                .fixedSize()
                .contentTransition(.opacity)
                .padding(.horizontal, DSSpacing.compact)
                .padding(.vertical, DSSpacing.small)
                .background(
                    DSColors.background.surface,
                    in: .rect(
                        topLeadingRadius: DSRadius.m,
                        bottomLeadingRadius: DSRadius.xs,
                        bottomTrailingRadius: DSRadius.m,
                        topTrailingRadius: DSRadius.m
                    )
                )
                .dsShadow(DSElevation.level1)
                .offset(y: reduceMotion ? 0 : sin(time * 1.6) * DSSpacing.xs)
                .rotationEffect(.degrees(reduceMotion ? 0 : sin(time * 1.1) * 2))
        }
        .scaleEffect(isShown ? 1 : 0.4, anchor: .bottomLeading)
        .opacity(isShown ? DSOpacity.full : DSOpacity.hidden)
        .animation(DSMotion.springBouncy, value: isShown)
        .animation(DSMotion.quick, value: text)
        .accessibilityHidden(true)
    }
}

// MARK: - Surface

/// The card's ground: its tint, a soft light and call ripples behind the portrait, and a
/// fine paper grain over everything.
struct FirstHelloCardSurface: View {
    let tint: [Color]
    /// A second colour that pools low on the card, so the surface is not one flat hue.
    var glow: Color = .clear
    let focusY: CGFloat
    /// Call ripples around a round portrait. A poster card has none.
    var hasRipples = true

    private let ripples = 4

    var body: some View {
        ZStack {
            // Some tints are see-through. The page colour under them keeps the card solid.
            DSColors.background.primary
            DSGradient.constant(tint)
            Canvas { context, size in
                let focus = CGPoint(x: size.width / 2, y: focusY)
                let pool = CGPoint(x: size.width * 0.86, y: size.height * 0.9)
                let reach = size.width * 0.75
                context.fill(
                    Path(ellipseIn: CGRect(x: pool.x - reach, y: pool.y - reach, width: reach * 2, height: reach * 2)),
                    with: .radialGradient(Gradient(colors: [glow, .clear]), center: pool, startRadius: 0, endRadius: reach)
                )
                drawBloom(in: &context, at: focus, width: size.width)
                if hasRipples {
                    drawRipples(in: &context, at: focus, width: size.width)
                }
                drawGrain(in: &context, size: size)
            }
        }
        .accessibilityHidden(true)
    }

    private func drawBloom(in context: inout GraphicsContext, at focus: CGPoint, width: CGFloat) {
        let reach = width * 0.6
        let light = Gradient(colors: [DSColors.component.firstHello.cardBloom, .clear])
        context.fill(
            Path(ellipseIn: CGRect(x: focus.x - reach, y: focus.y - reach, width: reach * 2, height: reach * 2)),
            with: .radialGradient(light, center: focus, startRadius: 0, endRadius: reach)
        )
    }

    /// Rings that widen and thin out from the portrait, as on the ringing screen.
    private func drawRipples(in context: inout GraphicsContext, at focus: CGPoint, width: CGFloat) {
        for ring in 1 ... ripples {
            let reach = width * (0.16 + 0.11 * CGFloat(ring))
            var layer = context
            layer.opacity = 1 - Double(ring) / Double(ripples + 1)
            layer.stroke(
                Path(ellipseIn: CGRect(x: focus.x - reach, y: focus.y - reach, width: reach * 2, height: reach * 2)),
                with: .color(DSColors.component.firstHello.cardRipple),
                lineWidth: DSStroke.thin
            )
        }
    }

    /// Light and dark specks from a fixed sequence, so the grain never shimmers.
    private func drawGrain(in context: inout GraphicsContext, size: CGSize) {
        var seed: UInt64 = 0x9E37_79B9
        func next() -> CGFloat {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return CGFloat(seed >> 33) / CGFloat(UInt32.max >> 1)
        }
        let specks = Int(size.width * size.height / 60)
        for speck in 0 ..< specks {
            let dot = CGRect(x: next() * size.width, y: next() * size.height, width: 1, height: 1)
            let ink = speck.isMultiple(of: 2)
                ? DSColors.component.firstHello.cardGrainLight
                : DSColors.component.firstHello.cardGrainDark
            context.fill(Path(dot), with: .color(ink))
        }
    }
}

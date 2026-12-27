//
//  FirstHelloCarouselCard.swift
//  EqualAI
//
//  LOCAL BUILD: once calls start arriving, the first-hello deck becomes one card in
//  Home's dashboard carousel, and that card opens the cards still to do over Home.
//

import DesignSystem
import SwiftUI

// MARK: - Carousel card

/// One card for everyone Equal has not met yet. Sized and laid out like its neighbours
/// in the dashboard carousel: words and a pill on the left, art on the right.
struct FirstHelloCarouselCard: View {
    let gate: FirstHelloGate

    /// The art box of the dashboard cards: 100.
    private static let artSize = DSSize.fixed.pt96 + DSSpacing.xs

    @State private var hasLanded = true

    private var people: [FirstHelloPerson] {
        gate.remaining
    }

    private var detail: String {
        let names = people.map(\.name)
        switch names.count {
        case 0: return ""
        case 1: return "\(names[0]) hasn't met Equal yet."
        case 2: return "\(names[0]) and \(names[1]) haven't met Equal yet."
        default: return "\(names.dropLast().joined(separator: ", ")) and \(names.last ?? "") haven't met Equal yet."
        }
    }

    var body: some View {
        Button {
            gate.openOverlay()
        } label: {
            // Spacing, type and sizes are the neighbouring dashboard cards', one for one:
            // the same gaps between the words and the art, and the same 100 art box.
            FirstHelloWordsThenArt(gap: DSSpacing.large, artSize: Self.artSize) {
                words
                art
            }
            .padding(DSSpacing.comfortable)
            .frame(maxWidth: .infinity, minHeight: DSSize.fixed.pt160, maxHeight: .infinity, alignment: .leading)
            .background { ground }
            // The gradient edge of its neighbour, Meet Your Assistant, drawn the same way:
            // the card's own colour, through a highlight, and back. Lilac here, where that
            // card's is green.
            .overlay {
                let edge = DSColors.component.firstHello.cardLilacStroke
                let shine = DSColors.brand.white
                RoundedRectangle(cornerRadius: DSLayout.tileRadius)
                    .stroke(
                        DSGradient.linearGradient(
                            colors: [edge, shine.opacity(DSOpacity.pressed), edge.opacity(DSOpacity.pressed)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: DSStroke.thick
                    )
            }
            .clipShape(.rect(cornerRadius: DSLayout.tileRadius))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // Very large text would not fit a card this size without cutting words short, so
        // it stops growing one step into the accessibility sizes.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        // The deck has just flown up from Home: the card takes the hit and settles.
        .scaleEffect(hasLanded ? 1 : 0.9)
        .onChange(of: gate.landingCount) {
            hasLanded = false
            withAnimation(DSMotion.springBouncy) { hasLanded = true }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: gate.landingCount)
        .accessibilityHint("Opens the people Equal can call")
    }

    /// The title and the pill are never cut short or squeezed: each keeps its one line at
    /// its natural width, and the art gives way to them if it has to.
    private var words: some View {
        VStack(alignment: .leading, spacing: DSSpacing.xs) {
            // The promo card title of DashboardCardView: 17pt bold, not a text role.
            Text("Say a first hello")
                .dsText(.body, emphasized: true) // swiftlint:disable:this ds_text_role
                .fontWeight(.bold)
                .foregroundStyle(DSColors.text.primary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.top, DSSpacing.compact)
            Text(verbatim: detail)
                .dsText(role: .rowDetail)
                .foregroundStyle(DSColors.text.secondary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                // It fills the column and wraps; it never sets the column's width.
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            Spacer()
            HStack(spacing: DSSpacing.small) {
                Image(dsIcon: .call)
                Text("Introduce Equal")
                    .lineLimit(1)
            }
            .dsText(role: .label)
            .foregroundStyle(DSColors.text.onAction)
            .padding(.horizontal, DSSpacing.medium)
            .padding(.vertical, DSSpacing.small)
            .background(DSColors.button.primary, in: .capsule)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.top, DSSpacing.xs)
            .padding(.bottom, DSSpacing.compact)
        }
    }

    /// The app's mascot in a pose of its own, nodding hello, with a speech bubble by its
    /// head, as its neighbour Meet Your Assistant has one for its call. The pose was made
    /// with Figma AI from a close description of the app's mascot and checked against it
    /// side by side: the same floating green cube head, antenna, ears and face. It leans
    /// in as the card lands, and the hand waves.
    private var art: some View {
        Color.clear
            .overlay(alignment: .bottomLeading) {
                Image(.firstHelloMascotHello)
                    .resizable()
                    .scaledToFit()
                    // Its neighbour's mascot leaves room in the box for a phone and a
                    // bubble; this one keeps the same size, with room for its bubble.
                    .padding(.top, DSSpacing.large)
                    .padding(.trailing, DSSpacing.medium)
            }
            .overlay(alignment: .topTrailing) {
                FirstHelloMascotBubble(kind: .hello(waveCount: gate.landingCount))
            }
            .scaleEffect(hasLanded ? 1 : 0.8, anchor: .bottom)
            .rotationEffect(.degrees(hasLanded ? 0 : -8), anchor: .bottom)
            .accessibilityHidden(true)
    }

    /// The same recipe as the cards beside it: a soft gradient and one accent circle.
    private var ground: some View {
        DSGradient.linearGradient(
            colors: [DSColors.component.firstHello.cardLilacTop, DSColors.component.firstHello.cardLilacBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(DSColors.component.firstHello.cardLilacBottom)
                .frame(width: DSSize.fixed.pt160, height: DSSize.fixed.pt160)
                .offset(x: DSSpacing.xl, y: -DSSpacing.xxl)
        }
    }
}

/// The card's row: words on the leading side, art on the trailing side, centred top to
/// bottom. The art has its full box unless the words need the room: then the art gives
/// way, and under half its size it steps aside altogether. The words are never squeezed.
private struct FirstHelloWordsThenArt: Layout {
    let gap: CGFloat
    let artSize: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let needed = neededWidth(of: subviews[0])
        let width = finite(proposal.width) ?? needed + gap + artSize
        let art = artWidth(in: width, needed: needed)
        let wordsWidth = width - (art > 0 ? art + gap : 0)
        let wordsHeight = subviews[0].sizeThatFits(ProposedViewSize(width: wordsWidth, height: nil)).height
        // It fills the height it is given, so the pill sits at the bottom of the card.
        return CGSize(width: width, height: max(finite(proposal.height) ?? 0, wordsHeight, art))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let art = artWidth(in: bounds.width, needed: neededWidth(of: subviews[0]))
        let wordsWidth = bounds.width - (art > 0 ? art + gap : 0)
        subviews[0].place(
            at: bounds.origin,
            anchor: .topLeading,
            proposal: ProposedViewSize(width: wordsWidth, height: bounds.height)
        )
        subviews[1].place(
            at: CGPoint(x: bounds.maxX, y: bounds.midY),
            anchor: .trailing,
            proposal: ProposedViewSize(width: art, height: art)
        )
    }

    /// The narrowest the words can go: the title and the pill, each on its one line.
    private func neededWidth(of words: LayoutSubview) -> CGFloat {
        words.sizeThatFits(ProposedViewSize(width: 0, height: nil)).width
    }

    private func artWidth(in width: CGFloat, needed: CGFloat) -> CGFloat {
        let room = min(artSize, width - gap - needed)
        return room < artSize / 2 ? 0 : room
    }

    private func finite(_ length: CGFloat?) -> CGFloat? {
        length.flatMap { $0.isFinite ? $0 : nil }
    }
}

/// The faces of several people, overlapping like the cards they stand for.
struct FirstHelloFaces: View {
    let people: [FirstHelloPerson]
    var diameter: CGFloat = DSSize.fixed.pt64

    var body: some View {
        HStack(spacing: -diameter / 3) {
            ForEach(Array(people.enumerated()), id: \.element.id) { index, person in
                if let face = person.portraits.first {
                    Image(face)
                        .resizable()
                        .scaledToFill()
                        .frame(width: diameter, height: diameter)
                        .clipShape(.circle)
                        .overlay { Circle().strokeBorder(DSColors.background.surface, lineWidth: DSStroke.thick) }
                        .zIndex(Double(people.count - index))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Overlay

/// The cards still to do, opened from the carousel card over a dimmed Home.
struct FirstHelloOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let gate: FirstHelloGate

    var body: some View {
        ZStack {
            // Home softens a little and dims, so the cards are the only thing in focus.
            // A light blur: the system materials blur it past recognising.
            ZStack {
                FirstHelloSoftBlur()
                DSColors.component.firstHello.overlayScrim
            }
            .ignoresSafeArea()
            .contentShape(.rect)
            .onTapGesture { gate.closeOverlay() }
            .accessibilityHidden(true)
            VStack(spacing: DSSpacing.medium) {
                HStack {
                    Spacer()
                    FirstHelloCloseButton(place: .bar, tint: DSColors.text.onOverlay) { gate.closeOverlay() }
                }
                .padding(.horizontal, DSLayout.screenMargin)
                Spacer(minLength: 0)
                FirstHelloCards(people: gate.remaining, heading: DSColors.text.onOverlay) { gate.start($0) }
                    // The deck is sized first; the spacers share what is left.
                    .layoutPriority(1)
                Spacer(minLength: 0)
                Spacer(minLength: 0)
            }
            .padding(.top, DSSpacing.small)
            // The cards open out of the carousel card at the top of Home.
            .transition(reduceMotion ? .opacity : .scale(scale: 0.6, anchor: .top).combined(with: .opacity))
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { gate.closeOverlay() }
    }
}

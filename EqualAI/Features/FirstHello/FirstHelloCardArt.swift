//
//  FirstHelloCardArt.swift
//  EqualAI
//
//  LOCAL BUILD: the favourites card's picture. The user has not picked anyone yet, so
//  the card shows the people they call most, one after another.
//

import DesignSystem
import SwiftUI

/// equal-ds-new: favourite photos. Each photo fills the picture, fades into the next
/// after a couple of seconds, and drifts a little closer while it is up. The photos are
/// stand-ins until they come from the phone's contacts. Still under Reduce Motion.
struct FirstHelloFavouritePhotos: View {
    /// How long a photo stays up.
    private static let stay: Duration = .milliseconds(2_400)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let faces: [FirstHelloFace]
    /// Only the card in front keeps its photos changing.
    let isTurning: Bool
    /// Whose photo is up, so the card can show that person's greeting.
    @Binding var front: Int

    var body: some View {
        ZStack {
            ForEach(Array(faces.enumerated()), id: \.element.id) { index, face in
                let isUp = index == front
                Color.clear
                    .overlay {
                        Image(face.photo)
                            .resizable()
                            .scaledToFill()
                    }
                    .clipped()
                    // It drifts closer for as long as it is up, slowly and evenly.
                    .scaleEffect(isUp && !reduceMotion ? 1.08 : 1)
                    .animation(DSMotion.constant(DSMotion.duration.loopSlow), value: front)
                    // One photo fades into the next.
                    .opacity(isUp ? DSOpacity.full : DSOpacity.hidden)
                    .animation(DSMotion.emphasized, value: front)
            }
        }
        .clipped()
        .accessibilityHidden(true)
        .task(id: isTurning && !reduceMotion) {
            await turn()
        }
    }

    /// The next photo comes up, for as long as the card is in front.
    private func turn() async {
        guard isTurning, !reduceMotion, faces.count > 1 else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: Self.stay)
            if Task.isCancelled {
                return
            }
            front = (front + 1) % faces.count
        }
    }
}

/// equal-ds-new: favourite faces. The classic card's favourites picture: a small
/// merry-go-round of round faces, one in front, one waiting on each side, and the rest
/// out of sight behind. Every couple of seconds they all move round one seat, so a new
/// face comes to the front. Still under Reduce Motion.
struct FirstHelloFavouriteFaces: View {
    /// Where a face sits: how far to the side (in face widths), how big, how solid, and
    /// what it is in front of.
    private struct Seat {
        let side: CGFloat
        let scale: CGFloat
        let opacity: Double
        let level: Double
    }

    /// How long a face stays in front.
    private static let stay: Duration = .milliseconds(2_200)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let faces: [FirstHelloFace]
    let diameter: CGFloat
    /// Only the card in front keeps its faces moving.
    let isTurning: Bool
    /// The face at the front, so the card can show that person's greeting.
    @Binding var front: Int

    var body: some View {
        ZStack {
            ForEach(Array(faces.enumerated()), id: \.element.id) { index, face in
                let seat = seat(of: index)
                Image(face.photo)
                    .resizable()
                    .scaledToFill()
                    .frame(width: diameter, height: diameter)
                    .background(DSColors.fill.subtle)
                    .clipShape(.circle)
                    .overlay { Circle().strokeBorder(DSColors.background.surface, lineWidth: DSStroke.thick) }
                    .scaleEffect(seat.scale)
                    .offset(x: seat.side * diameter)
                    .opacity(seat.opacity)
                    .zIndex(seat.level)
            }
        }
        // The front face sets the size; the ones at the sides reach past it.
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
        .task(id: isTurning && !reduceMotion) {
            await turn()
        }
    }

    /// The front seat, the two at the sides, and out of sight behind for everyone else.
    private func seat(of index: Int) -> Seat {
        let count = faces.count
        let turn = count > 0 ? ((index - front) % count + count) % count : 0
        if turn == 0 {
            return Seat(side: 0, scale: 1, opacity: DSOpacity.full, level: 3)
        }
        if turn == 1, count > 1 {
            return Seat(side: 0.55, scale: 0.55, opacity: DSOpacity.full, level: 2)
        }
        if turn == count - 1, count > 2 {
            return Seat(side: -0.55, scale: 0.55, opacity: DSOpacity.full, level: 2)
        }
        return Seat(side: 0, scale: 0.4, opacity: DSOpacity.hidden, level: 0)
    }

    /// Everyone moves round one seat, with a little bounce, for as long as the card is in front.
    private func turn() async {
        guard isTurning, !reduceMotion, faces.count > 1 else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: Self.stay)
            if Task.isCancelled {
                return
            }
            withAnimation(DSMotion.springBouncy) {
                front = (front + 1) % faces.count
            }
        }
    }
}

// MARK: - Invite

/// equal-ds-new: invite art. Invite a friend's picture: the app's mascot with a gift,
/// floating over a pool of light, with the friends to invite around it, each marked to
/// be added. The pose is new; the mascot's look is the app's own (see the card's art).
/// Everything moves slowly and a little, each on its own time, so the picture breathes
/// without wobbling; the friends arrive one after another when the card comes to the top.
/// The shadow under the mascot tightens as it rises. Still under Reduce Motion.
struct FirstHelloInviteArt: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let art: ImageResource
    let height: CGFloat
    /// The card is on top, so its picture is alive.
    let isLive: Bool
    /// The card's second colour, for the light behind the picture.
    let glow: Color

    /// How many friends have arrived.
    @State private var arrived = 0

    /// A friend's photo: its size and where its middle sits, in parts of the picture's
    /// height, and where it is in its own slow drift.
    private struct Friend {
        let photo: ImageResource
        let size: CGFloat
        let across: CGFloat
        let down: CGFloat
        let phase: Double
    }

    private static let friends = [
        Friend(photo: .coverFriend, size: 0.29, across: -0.62, down: -0.3, phase: 0),
        Friend(photo: .coverYou, size: 0.24, across: 0.63, down: -0.4, phase: 2.1),
        Friend(photo: .coverTeacher, size: 0.2, across: 0.66, down: 0.24, phase: 4.2)
    ]

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || !isLive)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            // -1 at the bottom of the float, 1 at the top: a full rise and fall takes seconds.
            let lift = reduceMotion || !isLive ? 0 : sin(time * 1.4)
            ZStack {
                Circle()
                    .fill(glow)
                    .frame(width: height * 1.2, height: height * 1.2)
                    .blur(radius: DSSpacing.xl)
                // The ground under it: smaller and fainter as Equal rises.
                Ellipse()
                    .fill(DSColors.component.firstHello.overlayScrim)
                    .frame(width: height * (0.46 - 0.04 * lift), height: DSSpacing.compact)
                    .blur(radius: DSSpacing.small)
                    .opacity(DSOpacity.disabled)
                    .offset(y: height / 2 + DSSpacing.xs)
                Image(art)
                    .resizable()
                    .scaledToFit()
                    .frame(height: height)
                    .offset(y: -DSSpacing.xs * lift)
                ForEach(Array(Self.friends.enumerated()), id: \.offset) { index, friend in
                    let drift = reduceMotion || !isLive ? 0 : sin(time * 1.1 + friend.phase)
                    let hasArrived = index < arrived || reduceMotion
                    Image(friend.photo)
                        .resizable()
                        .scaledToFill()
                        .frame(width: height * friend.size, height: height * friend.size)
                        .clipShape(.circle)
                        .overlay { Circle().strokeBorder(DSColors.background.surface, lineWidth: DSStroke.thick) }
                        .dsShadow(DSElevation.level1)
                        .overlay(alignment: .bottomTrailing) { plus(for: height * friend.size) }
                        .scaleEffect(hasArrived ? 1 : 0.5)
                        .opacity(hasArrived ? DSOpacity.full : DSOpacity.hidden)
                        .offset(x: height * friend.across, y: height * friend.down + DSSpacing.xxs * 1.5 * drift)
                }
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
        .task(id: isLive) {
            guard isLive else {
                arrived = 0
                return
            }
            for index in Self.friends.indices {
                try? await Task.sleep(for: .milliseconds(index == 0 ? 250 : 140))
                withAnimation(DSMotion.spring) { arrived = index + 1 }
            }
        }
    }

    /// "Add this friend": a small plus on the corner of a photo, in the action colour.
    private func plus(for photo: CGFloat) -> some View {
        let side = max(photo * 0.36, DSSize.icon.small)
        return Image(dsIcon: .add)
            .resizable()
            .scaledToFit()
            .frame(width: side / 2, height: side / 2)
            .foregroundStyle(DSColors.text.onAction)
            .frame(width: side, height: side)
            .background(DSColors.button.primary, in: .circle)
            .overlay { Circle().strokeBorder(DSColors.background.surface, lineWidth: DSStroke.medium) }
            .offset(x: side / 6, y: side / 6)
    }
}

// MARK: - Assistant

/// equal-ds-new: assistant art. Meet Your Assistant's picture: the app's own calling
/// mascot, as large as the pictures on the other cards, floating over a pool of light.
/// Its speech bubble is drawn here, where the picture has it, so the voice inside can
/// move: a wave that rises and falls while the card is on top. The mascot nods a little
/// as it talks. Still under Reduce Motion.
struct FirstHelloAssistantArt: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let art: ImageResource
    let height: CGFloat
    /// The card is on top, so its picture is alive.
    let isLive: Bool
    /// The card's second colour, for the light behind the picture.
    let glow: Color

    /// The speech bubble, measured from the app's picture, in parts of the mascot's
    /// height: how big it is, and where its middle sits from the mascot's top leading corner.
    private enum Bubble {
        static let spanAcross: CGFloat = 0.334
        static let spanDown: CGFloat = 0.247
        static let middleAcross: CGFloat = 1.107
        static let middleDown: CGFloat = 0.222
    }

    /// The mascot's head comes out the size of the invite card's, and near the photo on
    /// a person's card: the picture is cropped close, so it needs less of the room.
    private var mascot: CGFloat {
        height * 0.78
    }

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || !isLive)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            let isMoving = isLive && !reduceMotion
            // -1 at the bottom of the float, 1 at the top: a full rise and fall takes seconds.
            let lift = isMoving ? sin(time * 1.4) : 0
            ZStack {
                Circle()
                    .fill(glow)
                    .frame(width: mascot * 1.5, height: mascot * 1.5)
                    .blur(radius: DSSpacing.xl)
                    .opacity(DSOpacity.muted)
                // The ground under it, right below the mascot: smaller as it rises.
                Ellipse()
                    .fill(DSColors.component.firstHello.overlayScrim)
                    .frame(width: mascot * (0.56 - 0.05 * lift), height: DSSpacing.compact)
                    .blur(radius: DSSpacing.small)
                    .opacity(DSOpacity.disabled)
                    .offset(y: mascot / 2 + DSSpacing.small)
                Image(art)
                    .resizable()
                    .scaledToFit()
                    .frame(height: mascot)
                    .overlay(alignment: .topLeading) {
                        FirstHelloMascotBubble(kind: .voice(time: isMoving ? time : nil), isShown: isLive)
                            .frame(width: mascot * Bubble.spanAcross, height: mascot * Bubble.spanDown)
                            .offset(
                                x: mascot * (Bubble.middleAcross - Bubble.spanAcross / 2),
                                y: mascot * (Bubble.middleDown - Bubble.spanDown / 2)
                            )
                    }
                    // A small nod, as it talks.
                    .rotationEffect(.degrees(isMoving ? sin(time * 1.1) * 1.5 : 0), anchor: .bottom)
                    // The mascot sits on the card's centre line, like the photo on a person's
                    // card; the bubble hangs off its side, as the greeting bubbles do.
                    .offset(y: -DSSpacing.xs * lift)
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

// MARK: - Mascot bubble

/// equal-ds-new: mascot bubble. What the mascot is saying, as a small bubble by its head:
/// the shape of the cards' greeting bubbles, in a pale green like the bubble in the
/// app's own mascot pictures. It holds a waving hand, which waves each time its count
/// changes, or a voice: a row of bars that rise and fall like speech. It pops in when it
/// is shown. Still under Reduce Motion.
struct FirstHelloMascotBubble: View {
    enum Kind {
        /// A waving hand; bump the count to wave.
        case hello(waveCount: Int)
        /// A voice wave at this moment; nil holds it still.
        case voice(time: Double?)
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let kind: Kind
    var isShown = true

    private static let bars = 7

    var body: some View {
        Group {
            switch kind {
            case let .hello(waveCount):
                Text(verbatim: "👋")
                    .dsText(role: .rowTitle)
                    .phaseAnimator([0.0, 16, -10, 14, -6, 0], trigger: waveCount) { hand, angle in
                        hand.rotationEffect(.degrees(reduceMotion ? 0 : angle), anchor: .bottomTrailing)
                    } animation: { _ in
                        DSMotion.quick
                    }
                    .padding(.horizontal, DSSpacing.small)
                    .padding(.vertical, DSSpacing.xs)
            case let .voice(time):
                voice(at: time)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background {
            let shape = UnevenRoundedRectangle(
                topLeadingRadius: DSRadius.m,
                bottomLeadingRadius: DSRadius.xs,
                bottomTrailingRadius: DSRadius.m,
                topTrailingRadius: DSRadius.m
            )
            // Pale green on a solid base, so the card's own colour does not tint it.
            shape.fill(DSColors.background.surface)
            shape.fill(DSColors.fill.brandSubtle)
            shape.strokeBorder(DSColors.stroke.subtle, lineWidth: DSStroke.thin)
        }
        .scaleEffect(isShown || reduceMotion ? 1 : 0.4, anchor: .bottomLeading)
        .opacity(isShown ? DSOpacity.full : DSOpacity.hidden)
        .animation(DSMotion.spring, value: isShown)
        .accessibilityHidden(true)
    }

    /// Bars of a voice: each rises and falls on its own time, taller in the middle.
    private func voice(at time: Double?) -> some View {
        GeometryReader { proxy in
            let tall = proxy.size.height * 0.56
            HStack(spacing: proxy.size.width * 0.045) {
                ForEach(0 ..< Self.bars, id: \.self) { bar in
                    let place = Double(bar) / Double(Self.bars - 1)
                    // Fullest in the middle of the row, as a voice's wave is.
                    let shape = 0.45 + 0.55 * sin(.pi * place)
                    let beat = time.map { 0.5 + 0.5 * sin($0 * 3.2 + Double(bar) * 1.3) } ?? 0.6
                    Capsule()
                        .fill(DSColors.text.action)
                        .frame(width: proxy.size.width * 0.05, height: max(tall * shape * (0.3 + 0.7 * beat), proxy.size.width * 0.05))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

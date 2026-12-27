//
//  FirstHelloSoftBlur.swift
//  EqualAI
//
//  LOCAL BUILD: a lighter blur of whatever is behind than the system materials give.
//  The thinnest material still blurs Home past recognising; behind the remaining-cards
//  overlay Home should only soften.
//

import DesignSystem
import SwiftUI
import UIKit

/// The system blur, held part of the way in. Touches pass through to what is around it.
struct FirstHelloSoftBlur: UIViewRepresentable {
    func makeUIView(context: Context) -> FirstHelloSoftBlurView {
        FirstHelloSoftBlurView()
    }

    func updateUIView(_ view: FirstHelloSoftBlurView, context: Context) {}

    static func dismantleUIView(_ view: FirstHelloSoftBlurView, coordinator: ()) {
        view.letGo()
    }
}

final class FirstHelloSoftBlurView: UIVisualEffectView {
    /// How far in the blur is held: about a third of the thinnest system material.
    private static let strength: CGFloat = 0.3

    private var animator: UIViewPropertyAnimator?

    init() {
        super.init(effect: nil)
        isUserInteractionEnabled = false
        // Coming back from the background can finish a held animation; hold it again.
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(hold),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            letGo()
        } else {
            hold()
        }
    }

    /// The blur is an animation from none to the full material, stopped part-way and
    /// never finished.
    @objc
    private func hold() {
        letGo()
        guard window != nil else { return }
        let animator = UIViewPropertyAnimator(duration: DSMotion.duration.standard, curve: .linear) { [weak self] in
            self?.effect = UIBlurEffect(style: .systemUltraThinMaterial)
        }
        animator.pausesOnCompletion = true
        animator.fractionComplete = Self.strength
        self.animator = animator
    }

    /// A held animation has to be stopped before it is let go of.
    func letGo() {
        animator?.stopAnimation(true)
        animator = nil
        effect = nil
    }
}

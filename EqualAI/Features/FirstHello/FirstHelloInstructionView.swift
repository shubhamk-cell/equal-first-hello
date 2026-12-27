//
//  FirstHelloInstructionView.swift
//  EqualAI
//
//  LOCAL BUILD: step six. One instruction for the person Equal just met, then Home.
//

import DesignSystem
import SwiftUI

struct FirstHelloInstructionView: View {
    let flow: FirstHelloFlow
    let onDone: () -> Void

    private var options: [FirstHelloInstruction] {
        flow.instructions
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: DSSpacing.large) {
                    VStack(alignment: .leading, spacing: DSLayout.titleGap) {
                        Text("When you miss \(flow.person.name)'s call")
                            .dsText(role: .screenTitle)
                            .foregroundStyle(DSColors.text.primary)
                        Text("Pick what Equal does. You can change it in Instructions any time.")
                            .dsText(role: .description)
                            .foregroundStyle(DSColors.text.secondary)
                    }
                    VStack(spacing: DSLayout.cardSpacing) {
                        ForEach(options) { option in
                            row(option)
                        }
                    }
                    .animation(DSMotion.spring, value: options)
                    if !flow.isInstructionSet {
                        ownWords
                    }
                }
                .padding(.horizontal, DSLayout.screenMargin)
                .padding(.top, DSSpacing.xl)
            }
            .scrollBounceBehavior(.basedOnSize)
            .firstHelloSoftTop()
            actions
        }
        // Set: the button says so for a beat, then the flow goes on to its ending. It no
        // longer closes by itself here, which ended the whole thing without a word.
        .task(id: flow.isInstructionSet) {
            guard flow.isInstructionSet else { return }
            try? await Task.sleep(for: .milliseconds(700))
            if !Task.isCancelled {
                flow.showDone()
            }
        }
    }

    /// An instruction in the user's own words is given where instructions are given in
    /// the app: in the person's chat, on the app's own instruction sheet. So this leaves
    /// the flow: the chat opens with the call in it, and the sheet opens over it.
    private var ownWords: some View {
        VStack(alignment: .leading, spacing: DSSpacing.compact) {
            Button {
                FirstHelloGate.shared.openChat(for: flow.call)
            } label: {
                HStack(spacing: DSLayout.rowGap) {
                    Image(dsIcon: .add)
                        .dsText(role: .rowTitle)
                        .foregroundStyle(DSColors.text.action)
                        .frame(width: DSSize.icon.large, height: DSSize.icon.large)
                    VStack(alignment: .leading, spacing: DSLayout.rowTextGap) {
                        Text("Add your own instruction")
                            .dsText(role: .rowTitle)
                            .foregroundStyle(DSColors.text.primary)
                        Text("Tell Equal in your own words, in \(flow.person.name)'s chat.")
                            .dsText(role: .rowDetail)
                            .foregroundStyle(DSColors.text.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                    Image(dsIcon: .chevronRight)
                        .dsText(role: .rowDetail)
                        .foregroundStyle(DSColors.text.secondary)
                }
                .firstHelloStageCard()
            }
            .buttonStyle(.plain)
            Label("You can add more instructions later, in your profile.", dsIcon: .info)
                .dsText(role: .helper)
                .foregroundStyle(DSColors.text.secondary)
        }
    }

    private var actions: some View {
        VStack(spacing: DSSpacing.xs) {
            Button {
                withAnimation(DSMotion.spring) { flow.setInstruction() }
            } label: {
                if flow.isInstructionSet {
                    Label("Instruction set", dsIcon: .checkmark)
                } else {
                    Text("Set this instruction")
                }
            }
            .buttonStyle(.primary)
            FirstHelloTextButton(title: "Skip for now", action: onDone)
                .opacity(flow.isInstructionSet ? DSOpacity.hidden : DSOpacity.full)
                .disabled(flow.isInstructionSet)
        }
        .padding(.horizontal, DSLayout.screenMargin)
        .padding(.bottom, DSSpacing.small)
    }

    private func row(_ option: FirstHelloInstruction) -> some View {
        let isOn = flow.instructionID == option.id
        return Button {
            withAnimation(DSMotion.springSnappy) { flow.pick(option) }
        } label: {
            HStack(alignment: .top, spacing: DSLayout.rowGap) {
                VStack(alignment: .leading, spacing: DSLayout.rowTextGap) {
                    Text(verbatim: option.title)
                        .dsText(role: .rowTitle)
                        .foregroundStyle(DSColors.text.primary)
                    Text(verbatim: option.detail)
                        .dsText(role: .rowDetail)
                        .foregroundStyle(DSColors.text.secondary)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                FirstHelloRadio(isOn: isOn)
            }
            // The same glass panel as every other one in the flow (radius 16), so options
            // and cards match; the selected outline follows that radius. The DS gives a
            // selectable tile 20, set aside here at the owner's request for consistency.
            .firstHelloStageCard()
            .overlay {
                RoundedRectangle(cornerRadius: DSLayout.cardRadius)
                    .strokeBorder(isOn ? DSColors.component.firstHello.stageAccent : .clear, lineWidth: DSStroke.medium)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

# First hello

The new-user experience after onboarding in the Equal AI iOS app. A new user introduces Equal to someone they
know, by a call or a WhatsApp message, then sets one instruction for that person.

This repo holds only this feature: its code, its pictures and the edits it needs in the app. It is a snapshot
taken on 27 December 2026 and doesn't build on its own.

## The flow

1. **Cards on Home.** "Say a first hello", then a stack of cards: Maa, a favourite contact, Meet Your Assistant and
   Invite a friend. Once calls start to arrive, the stack goes up into the dashboard carousel as one card.
2. **Introduce Equal.** The greeting Equal will say, with a way to listen to it. Call, or send it on WhatsApp instead.
3. **The call.** Equal and the person as two call tiles, with the speaker lit. The user can join, tap a suggestion or
   leave a note for Equal to pass on.
4. **After the call.** Equal's note, the recording and "How did that feel?".
5. **One instruction.** What Equal does when this person calls and the user can't pick up.
6. **The ending.** A short page that says what Equal will do from now on.

On the WhatsApp path, "Your hello is on its way" takes the place of steps 3 and 4, so the progress bar shows three
steps instead of four.

## What is real and what is a stand-in

- The call is a scripted demo. Nothing is dialled, and the "recording" is the phone reading the script aloud.
- The contacts and their phone numbers are samples. The people in the photos are sample pictures.
- The call history permission is a mock. iOS has no such permission.
- The app can't tell whether the WhatsApp message was sent, so the page assumes it was and offers "Send it again".
- The chat opened by "Add your own instruction" uses the app's real chat screen with scripted replies.

## What is in here

| Path | What it is |
|---|---|
| `EqualAI/Features/FirstHello/` | The feature |
| `EqualAI/Features/OrbOnboarding/Prototype/OrbOnboarding.xcassets/` | The pictures it uses |
| `Packages/Infrastructure/DesignSystem/.../DSColors+*.swift` | Colours that are new, all named `proposed.*`, plus two fixes to existing ones |
| `patches/app-changes.patch` | Edits to 10 existing app files, each marked `LOCAL BUILD` where it is only for this feature |
| `design/mascot-sources/` | Full-size mascot pictures |
| `design/drawings/` | Drawings made to choose a style. They are not screenshots of the app |

Good places to start reading: `FirstHelloFlow.swift` (the steps and the script), `FirstHelloGate.swift` (when it shows),
`FirstHelloExperience.swift` (which page shows when).

## Putting it in the app

1. Check out the app at commit `03a3164a` (branch `design-system/ca127-adoption`).
2. Copy the `EqualAI` and `Packages` folders over it. New files need no project edit.
3. Run `git apply patches/app-changes.patch`.

It also needs the orb onboarding code (`EqualAI/Features/OrbOnboarding`), which is not in this repo or in that commit.
`FirstHelloWelcome.swift` uses it to replay the welcome, and the end of onboarding turns the cards on by calling
`FirstHelloGate.shared.onboardingFinished()`.

## Trying it

In a staging build, open Settings, find Developer and turn on "New-user Home". The rows under it replay each state.
In the Simulator, `-firstHelloOn YES` turns it on, and `-firstHelloStep <step>` opens Maa's call at one step:
`rehearsal`, `ringing`, `live`, `celebration`, `message`, `instruction` or `done`.

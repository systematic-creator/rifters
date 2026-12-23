# __GAME_NAME__: design doc

- **Game id:** `__GAME_ID__`
- **Author / branch owner:** __AUTHOR__
- **Created:** __DATE__
- **Status:** draft (draft -> agreed -> building -> ready -> live)
- **Dev place variable:** `RBX___VAR_ID___DEV_PLACE_ID`

> Living document. Keep it current while the game is in development. Reviewing agents
> append suggestions in section 13 only; the builder answers them under "Builder's verdicts".
> Plan first: get this agreed before writing code.

## 1. Concept

One paragraph pitch. Who plays it, why it is fun, what one session looks like.

## 2. Audience and platforms

Target age range, devices (phone first? PC, console), input (touch, keyboard, gamepad).
Roblox content maturity questionnaire expectations.

## 3. Core loop and rules

The 30-second loop, win/lose conditions, progression. Keep rules in plain modules so they
can be tested headless.

## 4. Controls and UI

Per-device controls. Screen layout for a phone in portrait and landscape; safe-area insets;
touch target sizes.

## 5. World and content

Map or levels (built from parts in `src/`, or `.rbxm` files committed in the repo), props,
characters. Anything that must be made in Studio is listed here with a plan.

## 6. Systems and data

Server/client split, RemoteEvents (name, arguments, server-side validation), DataStore keys
and schema versioning, anything persisted. Remember Open Cloud and the Place Publishing API
do not create DataStore data for you.

## 7. Art direction and audio

Style, palette, audio sources. Every third-party asset: source and license.

## 8. Monetization (owner approval needed)

None, or: Game Passes / Developer Products, price points, what they give. Nothing pay-to-win
for minors without the owner's sign-off. Roblox policies apply.

## 9. Safety and content

Chat/UGC exposure, reporting, anything touching children's safety policies.

## 10. Tests

What is unit-tested (pure modules), what runs as a smoke test, what is checked by hand.

## 11. Device checks still needed

What must be played in the Roblox app on a phone after a Dev publish.

## 12. Milestones

- [ ] M1 playable skeleton published to Dev
- [ ] M2 core loop complete
- [ ] M3 polish, balance, tests
- [ ] M4 ready for review

## 13. Decisions and open questions

### Decided

### Still open

## 14. Refinement suggestions (reviewing agents add here)

Format: `R<n> (<agent>, <date>): suggestion`. Do not edit other sections.

### Builder's verdicts

`R<n>: accepted / declined / deferred, with a reason`.

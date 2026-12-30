# Controls: the one controller, keyboard and touch map

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D222 Phone layout.** The phone raid layout has **eight action buttons**, with **Character and View at the top right**.
> - **D223 Controller utility layer.** Extra controller actions go on **hold RB**; the camera toggle **stays on the D-pad** (D-pad Down). This is an exception to Bible 9's rule against world actions on the D-pad. Skills stay on hold LB (D45).
> - **D243 Vanish slot.** Vanish becomes a **replaceable skill** that takes a skill slot, instead of a separate control.
> - **D260 PC controls.** On PC, **left click hits**, **right-drag turns the camera** and **E is Use**. Replaces E as Hit and the earlier rule that mouse buttons stay free. The owner's first idea of right click to hit (t417u) is superseded by this answer.
> - **D261 Y in the hub.** In the hub, **Y opens the Character menu**.

> **Status:** the raid and hub map is **built** (`shared/src/shared/Controls.luau`, rev 13, OT-151); the **hold-LB skill menu is design only** (owner answer Q3, Dec 16, D45). **Tests:** `tests/specs/ot-151-drop-settings-off-dpad.spec.luau`, `53-ot-138-contract-board`, `63-ot-205-drop-select`. **Checked against:** Bible rev 15, main e21d7b7.
> If this page and `Controls.luau` disagree, the code wins; report the page. Bible section 9 carries the same table.
> **Dec 16, 2026 (D62):** the owner approved the skill slot unlocks, the keyboard keys and the phone touch layout (sections 2.3 to 2.5).

## 1. Controller map today (built)

| Button | Raid | Hub | Inside a panel |
|---|---|---|---|
| **A** | jump (Roblox) | jump; tutorial Next (passes through, so A still jumps) | select |
| **B** | nothing in the world (left to Roblox) | leave the squad; skip the tutorial after a confirm | back / close the top panel |
| **X** | Use: every `ProximityPrompt` (`GamepadKeyCode = ButtonX`) | Use | - |
| **Y** | Bag (its header has the Settings gear) | open the hub menu | contract board: jump to the tab row |
| **LB** | planned (D58): **hold for the skill menu** (section 2); today still the flashlight in code. Pages the quest tracker back while D-pad Left is held | - | previous tab; Drop Select: previous region |
| **RB** | pages the quest tracker forward while D-pad Left is held | - | next tab; Drop Select: next region |
| **RT** | Hit | - | - |
| **LT (hold)** | Run | Run | - |
| **L3 (left stick press)** | planned (D58): **flashlight** (today still a Run alternative in code) | - | - |
| **RS click** | **Drop** (hint "RS Drop" / "R3 Drop") | - | - |
| **D-pad Left (hold)** | expand the quest tracker (HUD only) | - | moves the selection |
| other D-pad | no world action | no world action | moves the selection |
| Start, Select (View) | never bound | never bound | never bound |

Keyboard: E hit and use, Left Shift run, F light, G drop, B bag; skills Q, R, Z, X (planned, D62, section 2.4). Touch: on-screen buttons placed by `InputMode.layout`; skills on one Skills button (planned, D62, section 2.5).

Fixes in this pass (S8, S9): Drop is **RS click**, not D-pad Down; Settings has **no pad bind** (it opens from the Y menu and the bag's gear), not D-pad Right; the light was **LB**, not D-pad Up (planned move to **L3**, D58); the quest tracker expands with **D-pad Left held**, not View. The header comments in `RaidHud.luau` ("F / D-pad Up / Light") and `SettingsPanel.luau` ("controller (D-pad Right)") are stale code comments for the next code task.

## 2. Active skills: the hold-LB menu (D45, design only)

Owner answer Q3: a Warframe-style menu. **While LB is held in a raid, A, X, B and Y become active skill slots 1 to 4, and they go back to normal when LB is released.** This raises active slots from 2 to 4 (passives stay 4). **Drop stays on RS click; no skill is on R3.** The old plan (skills on RB and R3) is withdrawn.

| Held LB + | Skill slot | Normal meaning it replaces while held |
|---|---|---|
| A | 1 | jump |
| X | 2 | Use (prompts) |
| B | 3 | nothing in the world |
| Y | 4 | Bag |

Keyboard keys for skills: **Q, R, Z, X** (owner approved, D62, section 2.4). Touch layout for skills: **one Skills button** (owner approved, D62, section 2.5).

### 2.1 Conflicts found and how to handle them

1. **LB and the flashlight (resolved, owner Dec 16, D58):** the flashlight **moves from LB to L3 (left stick press)**. **LT alone stays Run**; **L3 is no longer a Run alternative**. LB is then free in raids, so **hold-LB is purely the skill menu**, with no tap-versus-hold timing. **Follow-up code work (not in this PR):** `Controls.luau` run pad binding (`{ "ButtonL3", "ButtonL2" }` becomes `{ "ButtonL2" }`), the flashlight binding (`light` from `ButtonL1` to `ButtonL3`), the `TutorialHints` tokens (`run`, `light`), the `RaidHud.luau` flashlight comment, and spec `12-gamepad-and-console` (expects run = `ButtonL3`, light = `ButtonL1`, hint "LS/LT Run", and checks that raids use LB for the light). L3 is left stick **press**: pressing it to toggle the light must not interfere with moving; **Xbox test needed**.
2. **A is jump.** Roblox's default control script binds jump on A. While LB is held the skill action must be bound at a higher `ContextActionPriority` and return Sink, so A casts slot 1 and does not jump. **Xbox test needed.**
3. **X is every ProximityPrompt.** Prompts read `ButtonX` through `ProximityPromptService`, which may not respect a sunk ContextActionService bind. While LB is held the client may need to hide prompts (for example clear `GamepadKeyCode` or disable prompt input locally). **Xbox test needed**, including holding X on a long prompt and then pressing LB.
4. **Y is the bag.** The bag bind must pass while LB is held, or sink below the skill bind.
5. **B** has no raid world action, but `Nav` binds B at High + 100 to close panels. Skills only work with no panel open (the existing rule that freezes the character in menus), so B stays back inside panels.
6. **LB already pages the quest tracker** while D-pad Left is held (`QuestTracker.luau`, priority High + 1). Rule: while D-pad Left is held, LB pages and no skill menu opens.
7. **In menus and Drop Select** LB and RB switch tabs and regions. Skills are raid-only and never open while a panel has the selection.
8. **In the hub** LB has no world action, so the skill menu stays off in the hub.
9. **Moving and swinging while LB is held:** the left stick, right stick (camera), RT (hit) and LT (run) keep working. L3 (light) also stays available, but pressing it while holding LB needs the Xbox test.
10. **Test change needed:** spec 79 asserts that no raid action uses A or B ("A and B are left to Roblox"). The skill bindings are a modal layer, not new entries in `Controls.RaidActions`, or the test must be amended in the code task. This docs pass changes no test.

### 2.2 Hints

While LB is held, the hint column swaps to the four skills with their glyphs and cooldowns (for example "A Lantern Ward"). On release it goes back to the raid hints. All active slots are open from level 1 (D175). Releasing LB without a face button casts nothing.

### 2.3 When active slots unlock (D175, replacing D62)

| Active slot | Opens at level | Holds |
|---|---|---|
| 1 to 3 | 1 | the class's signature skills |
| 4 | 1 | Movement, on the Dodge input; Dodge by default |

Passive slots open at levels 5, 15, 25 and 35. The first raid shows a short hint for the current input ("Hold LB for skills", "Hold Skills for more"). D62's earlier unlock levels 1, 5, 15 and 25 no longer apply.

### 2.4 Keyboard (D62, owner approved Dec 16)

| Slot | Key |
|---|---|
| 1 | **Q** |
| 2 | **R** |
| 3 | **Z** |
| 4 | **X** |

None of these clashes with the existing keyboard binds (E hit and use, Left Shift run, F light, G drop, B bag). Number keys 1 to 4 stay free (earlier draft, rejected). Mouse buttons stay free for the camera. *(Superseded 2026-12-29, D260: left click hits.)*

### 2.5 Touch: one Skills button (D62, owner approved Dec 16)

- **One Skills button** joins the raid touch cluster as a 7th `InputMode.layout` name, so it follows the tested staircase around Roblox's jump button and the left-handed left-edge grid. It is a custom button in the HUD, not a ContextActionService button, so it can draw the fan, cooldowns and opacity. It shows only on touch (`Device`, from `UserInputService.PreferredInput`).
- **Tap = slot 1.**
- **Hold about 0.25 s = fan.** Slots 2, 3 and 4 fan out up and left of the Skills button. Slide to a slot (it highlights) and lift to cast. Lifting on the Skills button itself, or sliding away, cancels.
- **Cooldowns:** each fan slot shows a dark sweep and the seconds left. The Skills button shows slot 1's cooldown plus a thin ring with one tick per ready slot among 2 to 4.
- **Contextual Use:** the touch **Use** button shows only while a proximity prompt is near (prompts can be tapped directly on touch).
- **Button count in a raid:** 7 normally (jump, Hit, Run, Light, Drop, Bag, Skills), 8 while a prompt is near, and up to 3 more only while the fan is held open. **Hub:** unchanged, no Skills button (skills are raid-only).
- **Settings:** keep button size and left-handed. New **button opacity** slider, **40 to 100 %**, default 70 %, saved in the profile like `buttonScale`. No free drag-to-move layout for now.
- The earlier drafted touch skill layout was rejected by the owner.

### 2.6 Code follow-ups (design only; no code changes in this PR)

From D58 and D45: the flashlight to L3 and run on LT alone (`Controls.luau`, `TutorialHints`, `RaidHud` comment, spec 12); the hold-LB layer with the A / X / Y handling in 2.1; spec 79.

From D62:
1. **Skills button and fan** on touch (section 2.5), placed by `InputMode.layout`, multi-touch safe (track the fan by its own finger).
2. **Contextual Use** button on touch (`ProximityPromptService.PromptShown` / `PromptHidden`; toggle `Visible` only, so other buttons do not move).
3. **Button opacity** setting (40 to 100 %) in `Settings.luau` sanitize limits, the settings panel and the touch buttons.
4. **Q / R / Z / X** binds for slots 1 to 4 on keyboard.
5. All four active slots are available from level 1, with slot 4 as Movement on the Dodge input (D175 replaced the unlock levels 1, 5, 15, 25).
6. One `UseSkill` remote with the slot number; the server checks the slot is unlocked, equipped and off cooldown (`progression.md` section 6).

## 3. Class pick panel

Built like Drop Select: focus trap, LB and RB switch genre, A confirms (two taps), B backs out, tap on touch ([`hub.md`](hub.md) section 6).

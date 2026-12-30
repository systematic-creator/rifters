# Sundered Realm: high-fantasy roster

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D185 New places approved.** New Roblox places are approved for **Sundered Realm** and the **Rift Crossroads** tutorial, keeping D79 and D83. The owner creates them in Roblox; APIs cannot create places. No other new place is approved.

> **Revised (owner, Dec 16, D82):** the Runebound Sorcerer's bolt now deals damage and marks the player for other bosses.

> **Boss tiers (D67, D68):** the Hollow Knight is the **region boss** of Ashgrove Keep and the first fantasy **quest boss** variant; the Runebound Sorcerer is a **boss**; the Wyvern is the **region boss** of a later fantasy region. Fantasy stays epic high fantasy; deaths stay mythic, with no gore (D76). Design: [`../bosses.md`](../bosses.md).

OT-154 · Model and behavior brief for [Sundered Realm](../maps_genres.md#11-genre-notes).
Ashgrove Keep is a fallen high citadel, Whisperwood is ancient ward-wood, and
Emberfall is a walled town. The mood is mythic and serious: grand heraldry,
weathered stone, and old wards. The four phase-one IDs below and one
later-only name are **reserved in this document only**. Every entry uses the
`fantasy` genre tag. No model, spell, registry row, placement or tuning value
is shipped here.

## Silhouettes and encounter homes

| Planned entry | First silhouette read | Height band | Starting territory or group |
| --- | --- | --- | --- |
| Hollow Knight (`hollow_knight`) | Grand fallen paladin: asymmetric high pauldrons, open empty helm, full-length greatsword | 7.4–8.2 studs | Solo, radius 85–100 studs and leash multiplier 1.4–1.5. Broad citadel court or upper battlement apron. |
| Runebound Sorcerer (`runebound_sorcerer`) | Upright split mantle and tall forked focus, with a ward sigil appearing in front | 6.1–6.7 studs | Solo, radius 65–80 studs and leash multiplier 1.3–1.4. Wide ward court or chapel-side colonnade, not the chapel entrance. |
| Spectral Sentinel (`spectral_sentinel`) | Thin vertical tabard and half-crown, framed by two narrow sloping shoulders | 4.1–4.9 studs | Solitary, home leash 24–34 studs. Side alcoves off broad halls and wall walks. |
| Animated Guardian (`animated_guardian`) | Squat statue, broad slab shield and stepped stone feet | 3.8–4.6 studs | Solitary, post leash 20–28 studs. Open armoury court or gatehouse side bay. |

Keep both killer routes away from raid spawns, extracts, crypt stairs and
required searches. Do not make troops stand in the only route through a
gatehouse or on the lip of a wall walk. Keep a clear bypass and readable
sidestep space at each proposed encounter. These are placement directions,
not map markers or new region work.

## Killers

Suggested stage-zero bands, with first-test picks in parentheses. Speed is
studs/s and time is in seconds. Standard sight, collision, player health,
knockout and survivability rules remain unchanged. These are base archetype
values, not new region level bands. Any future EnemyLevel wiring follows
[the existing design](../enemy_levels.md): no speed or tell scaling and no
level bonus can turn the Sorcerer's bolt into more than the 60-per-hit cap (D82).

| Killer | Base health | Walk / run | Readable move | Windup / recovery / cooldown |
| --- | --- | --- | --- | --- |
| Hollow Knight | 980–1080 (1030) | 5–7 / 12–14 (6 / 13) | Stock `lunge` as a deliberate greatsword step; 32–40 damage (36); trigger 7–8 studs (8); hit range 4–5 studs (4.5) | 1.0–1.25 / 1.7–2.2 / 3.8–4.6 (1.15 / 2.0 / 4.2) |
| Runebound Sorcerer | 900–960 (930) | 6–8 / 12–14 (7 / 13) | One visible ward bolt; **deals damage and marks the player for other bosses** (D82; 24 damage, D99; at most 60); suggested cast window 7–18 studs and bolt travel limit 18–22 studs | 0.75–1.0 / 0.9–1.2 / 6–8 (0.85 / 1.0 / 7) |

### Hollow Knight

- **Rig:** layered iron and pale pewter plates, a high crowned helm with a
  dark opening, and deep-indigo heraldic panels edged in dull gilt. Put one
  crest above the shoulder line and keep both heavy legs distinct. The empty
  armour is a silhouette, not a joke or a corpse. The ceremonial blade has
  a broad outline, clearly separated from the torso; no mesh is needed.
- **Tell:** the raised greatsword is the stock `Weapon` windup surface. Slow the
  approach during windup (0–2), then commit to a short stock lunge (20–23 speed,
  0.25–0.30 s). Keep the glow and blade angle readable from the front and sides.
  For the deliberate turn, the existing chase `burst` may use 16–18 speed,
  50–65 degrees/s, 0.9–1.2 s, and an 8-second cooldown, from about 11–24 studs.
  The turn limit applies to that chase burst, not normal movement. Players
  see the rise, step aside and pass during recovery. No ranged slash or
  arena-wide shockwave.

### Runebound Sorcerer

- **Rig:** tall stone-blue and ivory panels beneath a split mantle, a narrow
  helm or high collar, one vertical rune stripe and a forked bronze focus.
  No cottage motif, veil, jokey props or borrowed horror effects. Align the
  staff and anterior ward silhouette so both read against moonlit stone.
- **Tell and effect:** a planar ward sigil assembles in front of the focus
  for the whole windup, then releases one bright-tipped visible bolt. The
  sigil is an announcement, not a second attack, barrier or trap. Use a
  future regular [killer ability hook](../killers.md#3-ability-api), with
  a non-colliding primitive effect and the existing slow context. Propose
  16–19 studs/s, at most 1.4 s and at most one bolt live. Fixed aim, no homing,
  no collision through walls and no queued cast after knockout or removal.
  Contact briefly slows movement to 0.65–0.75 of normal for 0.8–1.2 s, without
  stacking. Moving behind solid cover or sidestepping the visible path beats it.
- **Damaging bolt and mark (owner, Dec 16, D82; replaces the earlier nonlethal requirement):** the bolt **deals damage and marks the player for other bosses**, so the Sorcerer is a bigger threat. The existing damage caps stay (at most 60 per hit), and the 13+ rules apply (no gore; a visible rune mark, not a wound). The earlier slow on contact may stay as part of the bolt. **Numbers (D99):** the bolt deals **24 damage**; a hit **marks the player for 8 s**. The mark **reveals the player** to the Sorcerer and its group, and the **next bolt deals +15 %** (about 28), still under the 60-per-hit cap. Tunable round-1 details: a 0.8 s glowing windup and a 6 s cooldown; breaking line of sight for 3 s, or a Runecaller ward, clears the mark. The schema expects a positive-damage stock attack or an ability through the existing hook; the lead confirms the setup before registration.

## Mobs

Stock director, per-target attacker cap and 15-health player floor apply.
No loot, movement locks, additional status systems or encounter scaling are
specified.

| Mob | Health | Walk / chase / flee | Readable move | Windup / recovery / cooldown |
| --- | --- | --- | --- | --- |
| Spectral Sentinel | 30–42 (36) | 5–7 / 10–13 / 12–15 (6 / 12 / 14) | Stock `slam` as one short spectral arm sweep; 4–6 damage (5); 2.5–3.0 stud range (2.75) | 0.65–0.85 / 0.6–0.9 / 2.7–3.5 (0.75 / 0.75 / 3.1) |
| Animated Guardian | 62–78 (70) | 4–5 / 6–8 / 7–9 (4 / 7 / 8) | Stock `slam` as a short shield bump; 6–8 damage (7); 3–3.5 stud range (3.25) | 0.85–1.1 / 0.8–1.2 / 3.1–4.0 (0.95 / 1.0 / 3.5) |

### Spectral Sentinel

- **Rig:** unbodied, narrow banner-shaped lower half, carved half-crown,
  two pointed shoulder plates and a matte pale-violet outline across
  slate trim. No exposed anatomy, simple floating lantern shape, or
  volumetric glow. Keep a readable outline even in its faded pose.
- **Tell:** the stock `ambusher` waits off the route, makes one quick sweep
  and retreats. Start at 7–8 studs notice, 10–13 studs retreat, and a
  6–8 s rearm. The fade is presentation, not a teleport or invulnerability.
  Reappear openly at the start of the windup and stay visible through
  impact and recovery. The usual eye cue and broad arm motion back it up.
  No contact hit from an invisible or newly spawned mob.

### Animated Guardian

- **Rig:** squat carved stone breastplate and a tablet shield with an
  inset bronze seam, heavy splayed blocks for feet, horizontal shoulders
  and a recessed head. It reads as a statue sentinel, not the tall
  Knight; no blade, long heraldic panels or high helm.
- **Tell:** existing `guard` and a deliberately slow single shield bump.
  The shield tilts toward the chest while the stock eye cue shows its
  short reach; side step or walk around the post. The shield implies
  durability, not an extra meter, projectile reflection, guaranteed
  knockback or resistance mechanic.

## Launch elite: Oathbound Guardian (`oathbound_guardian`, D92)

- **Role:** a launch **elite** for Sundered Realm, an **advanced Animated Guardian** in the Ashgrove Keep armoury court. It fights **solo**.
- **Look:** a taller carved stone sentinel built from the Guardian's squat breastplate and tablet shield, with a faded oath banner on its back and a dim rune seam. Serious and mythic, not a corpse; no blade.
- **Play:** a slow, deliberate shield slam with a readable windup, heavier than the Guardian's bump. No projectiles or arena effects.
- **Tunable draft numbers:** 950 health, run speed 10, 32 damage. It falls on its **2nd knockdown** (D91: 800 base health or more). Stock killer states and the 60-per-hit cap apply.
- **Death:** fades or collapses, no gore (D76).

## Later only: Wyvern (`wyvern`)

A monumental angular profile, folded wedge wings and a lookout silhouette
above a parapet. Place it grounded or perched in a **later** region encounter,
never a free-flying boss. Keep it compatible with stock killer states and
turn-rate rules. No stats, rig, attacks, placement, registry or phase-one work
reserved beyond this concept.

## Model and playtest handoff

- Primitives only, with the [killer](../killers.md) and [mob](../mobs.md) rig
  contracts (28/18 parts, root-only collision, no dynamic lights, meshes, unions
  or decals). Avoid blood, remains, drink props and sounds. Use empty heraldic
  stone reliefs in the crypt. Emberfall's wayfarers' rest is for beds, meals
  and a hearth, not drinks. The [audio direction](../audio-genres.md) already
  calls for horns, arcane hums and a choir-free orchestral feel; no lute or
  tavern music. No audio change is made here.
- Future Android/Xbox check: read both armoured silhouettes in a greybox
  before color; see the Knight's raised blade from side and front; confirm
  the ward/bolt stands against dark stone and bright mist. A bolt deals its damage (D82) within the 60-per-hit cap and marks the
  player, and a wall blocks it. Confirm the Sentinel finishes
  reappearing before it hits and players can move around a Guardian.

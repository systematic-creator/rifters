# Rust Lands: planned post-apocalyptic roster

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D245 First enemies.** Build the **Warden and the Rust Junction mobs** first.

> **Boss tiers (D67, D68):** the Warden is the **region boss** of the Rust Lands region 1 (formerly Rust Junction);
>
> **Rust Lands merge (D120):** this roster now belongs to the merged Rust Lands world (western and post-apoc). Each region keeps its own region boss: the Warden here and the Trapper in Dust Creek (D130). The faction is the Ashfall Union (final name, D136); the Hound Handler is a **boss**. Design: [`../bosses.md`](../bosses.md).

OT-152 · Design handoff for [Rust Lands](../maps_genres.md#11-genre-notes)
and its later OT-144 map. These five IDs are **reserved in this document only**.
All five use the `postapoc` genre tag. No live registrations, rigs, placements,
sound entries or values are introduced here.

## Silhouette and placement

| Name | Shape to read first | Height band | Initial territory or group |
| --- | --- | --- | --- |
| Warden (`warden`) | Broad, upright highway-sign shoulders with one stepped edge and an offset square visor | 7.0–7.8 studs | Solo, 80–95 stud radius and 1.4–1.5 leash multiplier, open interchange apron |
| Hound Handler (`hound_handler`) | Tall, narrow tarp coat, one raised loop of rope and a low slanted cap | 6.2–6.8 studs | Solo killer, 100–115 stud radius and 1.4–1.5 leash multiplier, outer scrapyard and stalled convoy |
| Scrapper (`scrapper`) | Short bent back under a single yellow salvage tray; narrow silhouette underneath | 2.4–3.0 studs | Solo, 24–32 stud home leash, side lane between stacked scrap |
| Rustback (`rustback`) | Low, wide shell of overlapping curved fender plates, with the front turned sideways | 3.1–3.7 studs | Solo, 22–30 stud post leash, side apron outside the bunker approach |
| Scrap Hound (`scrap_hound`) | Dog-like quadruped silhouette made from a boxy torso, squared muzzle and bent rod tail | 1.7–2.2 studs | Loose pairs, 18–22 stud pack tether and 36–48 stud home leash, side yards near the Handler's route |

Use the stalled convoy and interchange as separate main encounter areas;
do not place a spawn, place a pack marker, or aim a normal approach across the
only doorway, a raid arrival, an extract, or a required search spot. Each
major encounter needs visible lateral escape space under the existing
map marker and clipping rules. Specific anchors and paths belong to the
map task rather than this brief.

## Killers

Stage-0 proposals. Speeds are studs/s; heights and ranges are studs; timings
are seconds. Parentheses are first-test picks. Both keep normal server
line-of-sight hit checks and knockout behavior, and existing
survivor-speed and weapon-balance rules.

| Killer | Base HP | Walk / run | One attack treatment | Windup / recovery / cooldown |
| --- | --- | --- | --- | --- |
| Warden | 980–1080 (1020) | 5–7 / 12–14 (6 / 13) | `swipe` as a slow plate shove: 34–42 hit (38); trigger 7–8 (7.5), hit range 4–5 (4.5) | 0.95–1.2 / 1.8–2.3 / 3.8–4.6 (1.1 / 2.0 / 4.1) |
| Hound Handler | 900–960 (930) | 6–8 / 14–16 (7 / 15) | `lunge` as one short forward shoulder feint: 23–29 hit (26); trigger 7–8 (7.5), hit range 3–4 (3.5) | 0.7–0.9 / 1.3–1.8 / 3.2–4.0 (0.8 / 1.5 / 3.6) |

### Warden

- **Build:** use one diamond-like road plate high on one shoulder and a
  clipped rectangular shoulder on the other, with stepped steel-gray
  plates and a narrow visor. Painted, desaturated ochre and oxidized
  gray should do the work; no type, real traffic logo, mask teeth or
  persistent glow. Keep legs bulky but separated, not a single wall.
- **Read and evade:** the front corner of the reinforced forearm plate
  uses the stock `Weapon` windup glow, visible from the front and side.
  Slow down in windup (0–2), lean the plate back, then use the ordinary
  close `swipe`. The player steps sideways when the plate lights and
  passes while it settles. No projectile, area hit, unstoppable push,
  armor-break phase or secondary lunge. This is body armor, not a tool or
  realistic weapon; retain the stock collision root only.

### Hound Handler

- **Build:** a thin box-frame silhouette under faded slate canvas,
  with a folded tarp collar, offset canvas flap and a rounded rope loop
  on the back. Use fabric-like primitive panels, scuffed wooden gear and
  dusty oxidized trim. No whip, firearm, spikes or visible dog leashes.
- **Read and evade:** one shoulder turns in, with a shoulder buckle as
  the existing `Weapon` tell. Use the normal `lunge` after the visual
  windup; start at 20–23 surge speed and 0.25–0.30 s duration. Give a
  visible side exit; no ranged strike, tripwire, remote pack damage,
  second lunge, or scent reveal. The hounds are nearby mob groups
  from ordinary `EX_MobSpawn` markers, not on-demand summons or a
  prerequisite for the Handler to enter a chase. Clearing or avoiding a
  pair does not respawn it through any killer move.

## Mobs

Use the normal 15-health player floor, per-target attacker limit and
map-wide director caps. No drops, items, sound entries or cap changes in
this spec. Resource and spawn decisions remain with the map implementation.

| Mob | Health | Walk / chase / flee | One attack treatment | Windup / recovery / cooldown |
| --- | --- | --- | --- | --- |
| Scrapper | 21–29 (25) | 7–9 / 13–16 / 14–17 (8 / 15 / 16) | `slam` as a small tray bump: 2–4 hit (3), 2.5–3 range (2.75) | 0.5–0.7 / 0.6–0.8 / 2.3–3.0 (0.6 / 0.7 / 2.6) |
| Rustback | 60–76 (68) | 4–5 / 6–8 / 7–9 (4 / 7 / 8) | `slam` as a single shield shove: 6–8 hit (7), 3–4 range (3.5) | 0.8–1.05 / 0.8–1.2 / 3.0–4.0 (0.95 / 1.0 / 3.5) |
| Scrap Hound | 24–34 (28) | 7–9 / 12–15 / 13–16 (8 / 14 / 15) | `bite` as a short snout bump: 3–5 hit (4), 2.5–3 range (2.75) | 0.5–0.7 / 0.6–0.9 / 2.4–3.2 (0.6 / 0.7 / 2.8) |

### Scrapper

- **Build:** a little biped with a dented tray bent over one shoulder,
  dull ochre against charcoal cloth; a small square head stays visible
  under the tray lip. Layer the tray using blocks, not a large solid wall.
- **Readable move:** the existing `ambusher` behavior produces one quick
  dart and retreat, not theft or invisible stalking. Start at a 7-stud
  notice trigger, 10-stud retreat, and 6-second rearm. The tray lifts as
  the usual eye cue appears; walk past when it backs away. No snag, stun,
  scrap rain or random pursuit outside its leash.

### Rustback

- **Build:** a wide, low body under curved fender-like rows made of stepped
  blocks and wedges, one lighter side stripe, and short thick feet.
  Leave the head and eyes visible over the front edge. It reads as a
  slow shell, not a shrunken Warden.
- **Readable move:** ordinary `guard` with that post leash. The shield edge
  tilts aside before its close, slow `slam` and stock eye cue.
  The shell means high health for a mob, not a shield meter, damage
  immunity, armor penetration rule, or mobile barricade. No forced
  knockback or movement lock. Keep the route open around the guard.

### Scrap Hound

- **Build:** a dog-shaped **sound-alike** scavenger assemblage, not a
  real or injured animal. Squared muzzle, bent rod tail, four blunt
  legs, a narrow seam down the back and one muted blue plate against
  a charcoal frame. No teeth, exposed anatomy or skin. Reserve the
  idea of a hollow dog-like cue for later audio work; the silhouette
  and normal eye tell must read without it.
- **Readable move:** current `circler` in a pair (start at 13-stud
  circle radius and 10-second give-up). One short, clearly wound-up
  snout bump uses the existing `bite` kind; regular pack AI and
  attacker caps stand. No unique pursuit or pack command system.
  Side yards should have enough clear floor for circles without
  spilling into the only road crossing.

## Model and device handoff

- Primitives only, first readable in graybox and then with restrained
  color. Keep the [killer](../killers.md) and [mob](../mobs.md) contracts:
  28/18 part caps with only the root colliding; no dynamic lights,
  meshes, unions or decals. Stock windup cues must stand without a
  pose animation, new VFX, or audio.
- On the future Android/Xbox playable pass, read the broad Warden,
  narrow Handler and low Rustback at distance. Look at side approaches
  in shadow, verify the Warden and Rustback tell with sound off, and
  see that the hound pair can be bypassed without fighting the Handler.
- Use weathered roadside materials, not sci-fi plasma, beeps or weapon
  props. No blood, corpses, body parts, animal suffering or alcohol.
  Camp barrels are fuel storage, not drink props. No third killer
  is specified here.

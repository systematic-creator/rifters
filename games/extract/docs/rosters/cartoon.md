# Wacky World: planned cartoon roster

> **Boss tiers (D67, D68):** the Wind-Up Mayor is a **boss**; Jack-in-the-Box is an **elite**. Cartoon boss deaths break apart in slapstick (D76). Design: [`../bosses.md`](../bosses.md).

OT-153 · Design brief for [Wacky World](../maps_genres.md#11-genre-notes)
and its later OT-145 map. These four IDs are **reserved in this document only**.
No registry entries, rigs, placements, stats, sounds, or behavior are added to
the game. All four use the `cartoon` genre tag. Names and numbers below are
the handoff for the first model and tuning passes, not live values.

## Read the cast at a glance

| Name | First read at game distance | Proposed height | First placement direction |
| --- | --- | --- | --- |
| Wind-Up Mayor (`windup_mayor`) | Upright mint spool, stepped square hat, brass key ears beyond both shoulders | 6.5–7.0 studs | Wide square and parade loop; solo territory, 80–95 studs, leash multiplier 1.4–1.5 |
| Jack-in-the-Box (`jack_in_the_box`) | Low lavender pop-up crate with one crooked cream lid and a short tangerine bellows | 4.2–4.8 studs, lid to crown | Big-top prop lane and toy stands; solo territory, 45–60 studs, leash multiplier 1.3–1.4 |
| Jelly Heckler (`jelly_heckler`) | Lime gumdrop, cream belly and two wide flat feet that wobble outward | 1.7–2.2 studs | One at a time, off the main path near sweets stands; 20–26 stud post leash |
| Clockwork Chick (`clockwork_chick`) | Lemon egg on pin legs, blue flank plate, one blunt orange beak | 1.4–1.8 studs | Loose pair at the toy route edges; 16–20 stud pack tether, 28–36 stud home leash |

These are area suggestions, not coordinates. Do not put a home, spawn, or
usual attack lane on a mandatory doorway, raid spawn, extract, or narrow
loot approach. Keep the two killer territories' main activity areas separate,
and leave an open side route around the Mayor and away from Jack's lane.

## Killers

Suggested stage-0 bands; movement is in studs/s, ranges in studs, timing in
seconds. Values in parentheses are first-playtest picks within each band.
Use ordinary server hit checks, line of sight, health, and knockout behavior.
No new attack kinds, state modes, or ability scripts are needed for these concepts.

| Killer | Base HP | Walk / run | One attack treatment | Windup / recovery / cooldown |
| --- | --- | --- | --- | --- |
| Mayor | 900–950 (925) | 6–7 / 14–16 (6 / 15) | Short toy lunge: 24–29 hit (26); trigger 7–8 (8), hit range 3–4 (4) | 0.95–1.15 / 1.6–2.0 / 3.4–4.2 (1.05 / 1.8 / 3.8) |
| Jack | 900–930 (910) | 5–6 / 13–15 (5 / 14) | Short pop-out swipe: 19–24 hit (22); trigger 5–6 (5), hit range 3–4 (3.5) | 0.70–0.90 / 1.3–1.7 / 2.9–3.6 (0.8 / 1.5 / 3.2) |

### Wind-Up Mayor

- **Shape and finish:** stack a broad painted wooden cylinder for the jacket
  over short rectangular shoes; build the hat from two squared disks and a
  step, not a pointed cone. Use cream lapels, mint-painted wood and muted brass.
  A flat face with tiny simple eyes works better than makeup, teeth or a mask.
  Keep both loops of the oversized key visible past the shoulders from a
  head-on raid camera, and the shaft clear against the jacket in profile.
- **Tell and payoff:** the **back key is the windup tell**. It is the rig's
  existing `Weapon` telegraph surface, despite being a toy mechanism rather
  than a held weapon. The stock windup makes it glow. A small key turn may
  reinforce the tell in a future rig, but clarity cannot depend on a new
  animation or sound. The stock `lunge` reads as a straight, short wind-up
  wobble: start at 21–23 speed for 0.25–0.30 s (about 5–7 studs before contact
  range). Use low windup movement (0–2). Step sideways while the key lights
  and pass during recovery. No outer splash, ranged hit, reveal laugh or dash
  chain. It should never look like Slasher Town's clown with a mallet.

### Jack-in-the-Box

- **Shape and finish:** a low rounded box made from chamfer-like block layers,
  with a cream lid propped off-center; two stacked bellows rings rise from it
  to a little cap and face. Lavender painted wood, matte cream and orange do
  the work. No ruff, strings, scissors, crawling limbs or porcelain skin.
  Keep the tilted lid and uneven vertical stack readable even when still.
- **Tell and payoff:** use the existing walk/stalk-to-`swipe` flow. Jack is
  visibly tucked near a display, not disguised as searchable loot; configure
  stalk to observe briefly before approach. On windup, the lid lip (the
  rig's `Weapon` telegraph surface) brightens and the pose can compress like
  a toy spring. The attack is only one close pop-and-bump with stock
  line-of-sight checks, not teleporting, a jump from a hidden spawn, or an
  attack through a prop. Back off as the lid lights and walk past once it
  settles. No freeze-when-watched or music-box cue from the Killer Doll.

## Mobs

These are light nuisances with the existing 15-health floor, normal attack
and pack caps, and no added movement lock. Their appearance distinguishes
them before a cue plays. Do not grant them items, effects, or economy changes
in this listing.

| Mob | Health | Walk / chase / flee | One attack treatment | Windup / recovery / cooldown |
| --- | --- | --- | --- | --- |
| Jelly Heckler | 18–25 (22) | 4–5 / 6–8 / 7–9 (4 / 7 / 8) | `slam` as a soft body bounce: 2–4 hit (3), 2.5–3 range (2.8) | 0.65–0.85 / 0.7–0.9 / 2.5–3.2 (0.75 / 0.8 / 2.8) |
| Clockwork Chick | 22–32 (26) | 6–8 / 11–14 / 12–15 (7 / 13 / 14) | `bite` as one blunt toy peck: 3–5 hit (4), 2–2.5 range (2.25) | 0.50–0.65 / 0.55–0.8 / 2.6–3.3 (0.6 / 0.7 / 3.0) |

### Jelly Heckler

- **Shape and finish:** one opaque rounded lime gumdrop on little broad
  feet, a small cream belly panel and high button eyes. Use solid plastic or
  matte surfaces, not a translucent slime puddle or glowing orb. Keep it
  squat and visibly attached to the ground; it cannot be confused with a
  Glimmer or a small crawling doll.
- **Tell and payoff:** use `guard` with the short post leash. A slow stretch
  upward plus the existing eye cue precedes its little in-place
  `slam`. Step outside the short hit range. No stun, knockback, theft,
  lingering puddle or split on defeat. The optional squash pose is cosmetic:
  never resize the collision root during the attack.

### Clockwork Chick

- **Shape and finish:** a low lemon egg body, two wirelike but thick legs,
  a stub tail, blue wind-up side plate and one orange wedge beak. Matte tin
  and plastic, no sharp point and no wings that imply flight. A little body
  dip and the normal eye tell should be visible even against pastel paths.
- **Tell and payoff:** use `ambusher` from the existing mob behavior kit,
  not a new flock controller. Set a short notice trigger (6–8 studs), then
  one clear peck and retreat 8–12 studs on contact with a 5–7 second rearm
  (start at 7/10/6). Pairs use the ordinary pack and per-target limits;
  there is no special synchronized strike. A step out of range
  beats it. No lift, projectile, or chase beyond the existing leash.

## Model and device handoff

- Shape must read in a greybox before color is added. Use only primitive
  parts and the established [killer](../killers.md) and [mob](../mobs.md)
  contracts: 28/18 part caps including the one colliding root; no dynamic
  lights, meshes, unions or decals. The brief requests no art, animation or
  audio assets. Cosmetic pose movement is optional for a later model pass;
  existing tells remain the fallback.
- On the first Android/Xbox build, check the Mayor's key from the front and
  both sides, and Jack's box outline against candy stands. Read all four
  shapes at 20–30 studs before the attack range, then confirm the tell,
  dodge space and recovery are legible without sound.
- Tone: clean slapstick toy impacts only. No blood, injuries, remains,
  realistic weapons, or alcohol props or audio. Defeat may be a clean toy
  slump; nothing separates into body parts. No red idle trim that competes
  with the game's danger cues.

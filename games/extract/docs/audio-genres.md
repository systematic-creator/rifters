# Rifters: genre ambience sets

> **Rev 51 addendum (2026-12-29):** these owner decisions win over older text on this page, which is kept as history. Full text in [DECISIONS.md](../../../games/extract/docs/DECISIONS.md); open conflicts in [research 24](../../../docs/research/24-owner-decisions-consistency-check.md). Building waits for signed-off specs.
>
> - **D277 Audio sources.** Allowed audio is **Pro Sound Effects plus original sounds**, widening D13.
> - **D281 Music later.** Music comes **after warning, chase and ambient sounds**.

OT-155 · Source brief for future audio production and wiring. This spec does not
add playback or assets. See the [Game Bible, §§4 and 8](../../../docs/GAME_BIBLE.md),
[genre notes](maps_genres.md#11-genre-notes), and the
[current sound catalog](../shared/src/shared/Sounds.luau).

## How to read the sets

- A **loop** is a seamless background layer. A **one-shot** is a sparse
  environmental accent in the bed, never an attack, alert, interaction, or
  extraction cue. Keep overlaps rare: favor the background loop and let the
  quieter accents breathe. Music-like fragments end in silence.
- **Non-positional** layers give the region its base texture. **Positional**
  layers come from a plausible world source, including off-map sources where
  noted, not from the player's character. Suggested volume bands are linear
  `Sound.Volume` starting points, not loudness targets; audition against
  footsteps, killer tells, and chase audio rather than turning the whole mix up.
- **Unset** means no asset ID is specified or requested for this handoff.
  `town_ambience` and `wind` are existing entries; keep their bindings and
  current tuning. New keys stay silent until the lead verifies and wires a
  licensed or original sound. No remaps, IDs, scripts, uploads, or asset files
  are part of this spec.

## Horror: Slasher Town and the forest region

**Mood:** an emptied town still has a few things running. The forest should
sound more open, with fewer man-made accents. Leave room for the player to hear
what is actually following them.

| Key | Use | Category | Playback | Volume | Placement | Genre tag | Source brief / mood | Spec asset ID |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `town_ambience` (existing) | Main bed in Slasher Town's streets | ambience | Loop | 0.30–0.35 | Non-positional | `horror` | Keep the existing low night texture. It should feel still, not like a chase cue. | Unset |
| `wind` (existing) | Air layer in open streets and the forest edge | ambience | Loop | 0.20–0.25 | Non-positional | `horror` | Keep the existing soft, low movement. No voice-like swells. | Unset |
| `horror_distant_bell` | Rare note from an off-map tower | ambience | One-shot | 0.06–0.11 | Positional | `horror` | One soft strike, distant and damped, with a tail that dies into the wind. No alarm cadence. | Unset |
| `horror_wood_creak` | Open porch beams or a weathered cabin eave settling | foley | One-shot | 0.06–0.12 | Positional | `horror` | Dry fiber bending, then quiet. No latch click or footstep rhythm that suggests a door or a person. | Unset |
| `horror_radio_hum` | A low bed right around an abandoned radio | ambience | Loop | 0.04–0.09 | Positional | `horror` | Warm analog hum with slight drift. No voices, words, static blasts, or beeps. | Unset |

## Western: Dust Creek and the rail country

**Mood:** a wide, dry landscape with wooden storefronts and old rail hardware.
The harmonica is heard across the street, not presented like a score.

| Key | Use | Category | Playback | Volume | Placement | Genre tag | Source brief / mood | Spec asset ID |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `western_wind` | Base bed for dry streets and open trail | ambience | Loop | 0.16–0.25 | Non-positional | `western` | Broad, dusty gusts with a little grit. Keep it airy rather than hollow or metallic. | Unset |
| `western_sign_creak` | Occasional movement of a storefront sign in the wind | foley | One-shot | 0.07–0.13 | Positional | `western` | A dry pivot creak and a short wood rattle. No bottle, glass, or drink-associated sound. | Unset |
| `western_rail_clatter` | Sparse texture at the track or yard edge | foley | One-shot | 0.08–0.15 | Positional | `western` | Two or three loosely spaced iron knocks, softened by distance. No approaching-train signal or repeating march. | Unset |
| `western_harmonica` | Faint accent from a distant porch or camp | ambience | One-shot | 0.04–0.09 | Positional | `western` | A short, breathy fragment with room around it; no full melody or stinger-like ending. | Unset |

## Post-apocalyptic: Rust Lands

**Mood:** wind moving through an empty interchange. Its weight comes from
sheet steel and cooling machinery, not from sci-fi electronics.

| Key | Use | Category | Playback | Volume | Placement | Genre tag | Source brief / mood | Spec asset ID |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `postapoc_metal_wind` | Base bed under the interchange and scrapyard | ambience | Loop | 0.14–0.23 | Non-positional | `postapoc` | Low air through broken steel with a diffuse, uneven ring. No siren pitch or electronic buzz. | Unset |
| `postapoc_gantry_creak` | Rare strain from an overhead girder or gantry | foley | One-shot | 0.07–0.14 | Positional | `postapoc` | Slow metal flex, no crash at the end. Weighty but not a cue to dodge. | Unset |
| `postapoc_engine_tick` | Local texture at a stalled convoy vehicle | foley | One-shot | 0.04–0.10 | Positional | `postapoc` | A short cluster of irregular cooling-metal pings with widening gaps. No start-up, UI clicks, or sci-fi beeps. | Unset |
| `postapoc_distant_horn` | Soft accent from beyond the highway perimeter | ambience | One-shot | 0.05–0.11 | Positional | `postapoc` | A traffic horn made dull by distance, with no double blast or danger cadence. Different from the fantasy horn's natural breath. | Unset |

## Cartoon: Wacky World

**Mood:** a pastel toy town after its parade. Go for soft mallets and rubbery
motion without implying that an enemy has wound up or a player has scored.

| Key | Use | Category | Playback | Volume | Placement | Genre tag | Source brief / mood | Spec asset ID |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `cartoon_xylophone_bed` | Gentle base texture under the square and toy route | ambience | Loop | 0.06–0.12 | Non-positional | `cartoon` | Widely spaced soft-mallet notes over quiet air, no repeating hook or punchline. Hide the loop seam in the space between notes. | Unset |
| `cartoon_rubber_squeak` | Tiny accent from a flexing parade prop | foley | One-shot | 0.05–0.11 | Positional | `cartoon` | Short, rounded rubber flex; no footsteps, cries, or sharp squeal. | Unset |
| `cartoon_slide_whistle` | Occasional accent near the big top or toy display | ambience | One-shot | 0.04–0.09 | Positional | `cartoon` | A short, soft downward glide that dissolves before it lands; never a success/failure jingle. | Unset |
| `cartoon_music_box_fragment` | A few notes near a stationary toy display | ambience | One-shot | 0.05–0.10 | Positional | `cartoon` | Two or three delicate notes and a decay. No resetting crank, spring pop, or looped stinger. | Unset |

## Fantasy: Sundered Realm

**Mood:** a fallen high citadel, ancient ward-woods, and a walled town under banners.
Choir-free orchestral feel, horns and arcane hums; serious and mythic, not cozy or slapstick.
No choir voices, no lute, no tavern sounds.

| Key | Use | Category | Playback | Volume | Placement | Genre tag | Source brief / mood | Spec asset ID |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `fantasy_tree_wind` | Base bed around the citadel battlements and the ward-woods | ambience | Loop | 0.14–0.23 | Non-positional | `fantasy` | Wind over high stone and old canopy, with a soft choir-free orchestral undertone if needed. No human breath, chant, choir, or voice. | Unset |
| `fantasy_arcane_hum` | Near a glowing rune, ward stone or chapel keystone | ambience | Loop | 0.04–0.09 | Positional | `fantasy` | A low, steady magical drone with a slow pulse. No melody, no reward chime, no voice. Replaces the earlier `fantasy_chimes` key, which was never wired. | Unset |
| `fantasy_horn_call` | A closer hall or battlement horn, heard from the citadel or walled town | ambience | One-shot | 0.05–0.10 | Positional | `fantasy` | One rounded horn phrase with an even, noble fade. No lute, no charge signal, no repeated warning pattern, no drink or tavern colour. Replaces the earlier `fantasy_lute_pluck` key, which was never wired. | Unset |
| `fantasy_distant_horn` | Off-map accent beyond the citadel | ambience | One-shot | 0.05–0.10 | Positional | `fantasy` | One deeper, breath-shaped horn heard from far off, with an uneven fade. Distinct from `fantasy_horn_call` by distance and weight. No charge signal or repeated warning pattern. | Unset |
| `fantasy_bell` | Sparse temple or ward bell near the wayfarers' rest | ambience | One-shot | 0.06–0.11 | Positional | `fantasy` | A deep, open strike and short tail, unlike the damped horror bell. Sparse and never a quest notification. | Unset |

## Neon Spire: high-tech Realm (to be specified)

Neon Spire (D163, D165) is the fifth Realm and has no ambience set yet. A full set in the
format above is due before that post-launch Realm releases. Direction only: steady
ventilation and sparse synthesized pulses, with no beeps that resemble extraction ticks.
No keys or asset IDs are assigned here.

## Handoff check

At low volume, the five should still read differently: an empty town with a
radio, a dry street with a dusty rail yard, a steel interchange, a toy square,
and a fallen citadel with horns and an arcane hum. In a future device pass, mute each accent if it sounds like
a threat tell, player action, or UI message, or masks one. No gore effects,
screams of pain, or alcohol references in any source. This spec makes no claim
about how the as-yet-unwired sounds play on phone or Xbox.

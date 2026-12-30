> Part of the [Game Bible](../GAME_BIBLE.md) (revision on the index page). Edit the chunk, then bump the revision and add a decision-log line as section 0 says.

## 7. Art direction

Full detail: `studio/docs/visual-direction.md` (read it for any visual task). The owner's bar (t54u): a large visual overhaul at least on par with *UNTITLED RPG GAME* and *Dungeon Quest*, judged on an **Android phone**.

- **Mood per place:** hub vibrant, magical, safe; Slasher Town moody, dangerous, readable; Forest Cabin isolated, eerie; Dust Creek hot, dusty, uneasy. Presets: `night_fog`, `dusk`, `hub_void`, `overcast`, `daylight` (in both `LightingPresets` and `VisualPresets`; a new preset needs both).
- **Palette rules:** cool colours for moonlight and fog (the one exception is the warm orange haze of the `dusk` preset on Dust Creek and the Rust Lands); **one warm light colour per map** for practical lights (lanterns, porches); **red is reserved for danger** (boss tells, damage); **rarity colours only on loot and loot UI**; hub accents are faction colours. World colours are listed in `visual-direction.md` section 3. UI tokens are in `UiTheme.luau` (never hard-code colours).
- **Materials:** no new SmoothPlastic surface larger than 4x4 studs. Use textured stock materials (WoodPlanks, Brick, Concrete, Rock, Sand, CorrodedMetal, Fabric) in 2 to 4 slightly different tints. No `MaterialVariant`, `SurfaceAppearance` or uploaded textures without owner approval.
- **No Neon overuse:** Neon only where something emits light (lamps, windows, runes, loot glow). Hard caps: **29 Neon per raid map, 40 in the hub** *(amended 2026-12-29, D252: per group)*; bosses and mobs use Neon only for eyes. Glass only where you can see through it.
- **Budgets (hard limits, never raised by a visual PR):** raid map under 5,000 parts, *(amended 2026-12-29, D251: per-region limits after phone tests)* 21 lights, 132 transparent, 29 Neon (`tools/map_budget.luau`); hub 3,200 parts, 150 transparent, a 19-light core reserve (`tools/hub_budget.luau`); boss rig at most 28 parts; mob rig at most 18; loot model at most 6 (plus the root and a ring); container at most 7. Lights are `Shadows = false` (only the flashlight casts shadows), range at most 16 for props.
- **Decorative props:** `Anchored`, `CanTouch = false`, `CanQuery = false`, `CastShadow = false` for anything smaller than a player. No per-frame loops for decoration. Particles: rate at most 15, lifetime at most 4 s, at most 4 ambient emitters per map, always gated by graphics level (`VisualQuality`).
- **Readable silhouettes at night:** a player can read path, doors and loot at 20 to 30 studs without the flashlight; each boss and mob has a distinct silhouette and landmark part (mask, mallet, ears and sack, lantern). Eyes that glow are a **choice per character** (the Clown wants to be seen; the Slasher does not).
- **Boss and mob models:** primitives and welded parts, built through the `KillerRigs` (`shared/src/shared/KillerRigs/init.luau`) and `MobRigs` hooks described in [section 5](05-roster.md#5-the-boss-and-mob-roster). Never replace a model with a mesh or an uploaded asset without owner approval. Models must remain animation-compatible (Humanoid, named parts). The owner wants them **much more detailed**; the budget is how you get detail without cost: shape, layering and landmarks, not part count.
- **Feedback VFX** (hit sparks, loot glow, boss presence, ambient particles) follow `visual-direction.md` section 6 and scale down by tier. Measure on Android and Xbox before changing defaults; loot models stay readable with effects off.
- **Hub:** the approved salvage-camp concept in [section 6](06-hub.md#6-the-hub). Look at the concept images before touching hub art. Rev 12: the hub's light comes from its celestial bodies (key gold from the Crown, rim teal from the Shattered Moon, violet fill from the Candy Aurora); district ground and seams follow `hub_redesign.md` section 11.
- **Horror day and night (OT-222, G10):** horror maps get a short day and a much longer night; `shared/DayCycle.luau` drives that cycle, and the OT-213 time-of-day pick sets its start point.
- **Evidence:** visual PRs attach spawn and stage screenshots (`studio/docs/testing.md`, OT-089 tools) or say why not.

**Owner decisions, rev 51 (2026-12-29).** These win over older text above. Full text: `games/extract/docs/DECISIONS.md`; open conflicts: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D251 Per-region part limits.** Map part limits become **per region, set after phone tests**. Current whole-map limits hold until then.
- **D252 Hub Neon per group.** The hub's **40-Neon limit applies per group**, as `hub_budget` counts it, replacing the whole-hub reading. *Design note:* watch phone performance. *(2026-12-29: see D295.)*
- **D253 Interior part limit.** The Personal Realm interior part limit is **set after phone tests**.
- **D254 Phone graphics default.** Phones default to **Medium** graphics, lowered if tests fail.
- **D278 Shared motif.** **Stepped rift shards** are the visual motif shared by all Realms.

**Conflict resolutions, rev 52 (2026-12-29).** These settle the conflicts left open in rev 51 and win over older text above. Full text: `games/extract/docs/DECISIONS.md`; log: [research 24](../research/24-owner-decisions-consistency-check.md).

- **D295 Neon fallback.** *Lead interpretation, pending owner change:* the per-group Neon limit (D252) is **verified in phone tests**. If it is over budget, the hub **falls back to the whole-hub limit**.

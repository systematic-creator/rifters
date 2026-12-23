# Open Cloud publishing

Sources: [Place publishing guide](https://create.roblox.com/docs/cloud/guides/usage-place-publishing),
[Manage API keys](https://create.roblox.com/docs/cloud/auth/api-keys),
[Roblox/place-ci-cd-demo](https://github.com/Roblox/place-ci-cd-demo).

CI uploads the built `.rbxl` to an **existing** place with the Assets API
(`PATCH https://apis.roblox.com/assets/v1/assets/{placeId}`, `published: true`), then polls the
returned operation until `done`. The script is `studio/tools/publish.sh`.

## Places: separate Dev and Prod experiences

Extract uses the same set of places in each experience:

| Place | Role | Repo project | Variables (Dev / Prod) |
|---|---|---|---|
| Hub | **start place** (players join here) | `games/extract/places/hub/` | `RBX_EXTRACT_HUB_DEV_PLACE_ID` / `..._PROD_PLACE_ID` |
| Each map | raid place, reached by teleport | `games/extract/places/maps/<map_id>/` | `RBX_EXTRACT_MAP_<MAP_ID>_DEV_PLACE_ID` / `..._PROD_PLACE_ID` |

`<MAP_ID>` is the map id upper-cased (`forest_cabin` -> `FOREST_CABIN`). Run
`python3 studio/tools/changed_games.py --all` to print every place with its variable prefix.

Teleports stay inside the current experience; DataStores are shared among places in that
experience, not between Dev and Prod. Progress and stashes do not carry over between
the two. `games/extract/shared/src/shared/PlaceIds.luau` picks the destination table by
`game.GameId`. An unknown experience, including an unassociated Studio place, gets
zero destinations rather than falling back to Dev.

**Extract (Dev)** is private: universe `10781154263` (`RBX_EXTRACT_UNIVERSE_ID_DEV`),
with the hub, Slasher Town, Forest Cabin and Dust Creek IDs already in `PlaceIds.luau`.
It receives automatic publishes for changed places on `main`.

**Extract (Prod)** is not configured yet. Its universe and place IDs are zero in
`PlaceIds.luau`, so the build cannot route players to them. Only approved `v*` release
tags or an explicitly approved manual run targeting the `prod` environment publish
there; a normal `main` push does not publish to Prod. See the
[release checklist](../../games/extract/docs/release.md).

## Prod setup (lead and owner)

The [Universes API](https://create.roblox.com/docs/cloud/reference/features/universes)
documents updating an existing universe, and the place publishing API updates
existing places. The current API key cannot create an experience or a place. Use
Creator Dashboard and Roblox Studio for setup, not cookie-authenticated endpoints.

1. Create a separate experience named **Extract** in Creator Dashboard. Use its start
   place as the Prod hub and create the three raid places in Studio. Keep it private
   through the first smoke test.
2. Set the GitHub `prod` environment variables: `RBX_EXTRACT_UNIVERSE_ID_PROD`,
   `RBX_EXTRACT_HUB_PROD_PLACE_ID`, `RBX_EXTRACT_MAP_SLASHER_TOWN_PROD_PLACE_ID`,
   `RBX_EXTRACT_MAP_FOREST_CABIN_PROD_PLACE_ID`, and
   `RBX_EXTRACT_MAP_DUST_CREEK_PROD_PLACE_ID`. Confirm all four places belong to
   the new Prod experience, then enter the same IDs in `PlaceIds.luau`.
3. Grant the existing publishing key `universe:publish` for the new Prod experience.
   Keep the `prod` environment behind owner approval.
4. Follow the release checklist for the first Prod publish and verify hub → raid → hub
   and the stash round trip in Prod. Confirm the age rating and any visibility
   prerequisites before the owner and lead make the experience public.

## Dev setup reference (owner)

Open Cloud cannot create experiences or places, so these steps are manual:

1. **Experience:** at [create.roblox.com](https://create.roblox.com) create one experience for
   **Dev** (keep it private). Its start place becomes the **hub**.
2. **Extra places (one per map):** a new blank place inside an experience is made in Roblox
   Studio (Asset Manager -> Places -> Add New Place, or File -> Publish to Roblox As -> the
   experience -> add as a new place). As of late 2026, Creator Hub's "Add a Place" button
   only offers to download Studio for a *new* place, and its list only re-adds places you
   already own; it is not a reliable way to make a blank place from a phone (unverified on
   Android). **Plan:** one short Windows/Mac session that adds several spare places at once
   (e.g. 6, named `map_slot_1`...), so later maps just take a free slot and can be renamed in
   Creator Hub (place -> Basic Settings) from a phone.
3. **Place IDs:** Creator Dashboard -> experience -> Places -> the place. The URL is
   `.../experiences/<universeId>/places/<placeId>/configure`. The start place ID is also under
   the experience's ... menu -> Copy Start Place ID.
4. **API key** at [create.roblox.com/dashboard/credentials](https://create.roblox.com/dashboard/credentials):
   - Owned by the **user**, not a group (group keys cannot get `universe:publish`).
   - Access Permissions: API system `universe`, restrict to your experience(s), operation
     `universe:publish`. Also add `universe-places:write` if you want save-without-publish.
   - IP restriction: leave off, or `0.0.0.0/0` (GitHub runners have no fixed IP).
   - Set an expiry and rotate it. Treat it like a password.
5. **Repo -> Settings -> Secrets and variables -> Actions:**
   - **Secret** `ROBLOX_API_KEY`
   - **Variables** per place as in the table above, e.g.
     `RBX_EXTRACT_HUB_DEV_PLACE_ID`, `RBX_EXTRACT_MAP_FOREST_CABIN_DEV_PLACE_ID`,
     plus `RBX_EXTRACT_UNIVERSE_ID_DEV` (needed by `studio/tools/publish_dev.sh`).
     The Extract (Dev) variables are already set.
6. **Teleports and DataStores** need no extra setting between places of one universe.
   Turning on "Enable Studio Access to API Services" (experience -> Settings -> Security) is only
   needed to use real DataStores in Studio; the game falls back to an in-memory stash in Studio.
7. Optional: Settings -> Environments -> `prod` -> add the owner as a required reviewer, so a prod
   publish waits for approval.

## What CI does

| Trigger | Result |
|---|---|
| Pull request | stylua --check, selene, typecheck, Lune tests, rojo build of each changed place. Nothing is published. |
| Push to `main` | Same checks, then publish each changed place to its Dev place. |
| Tag `v*` | Build every place, publish each to its Prod place (environment `prod`). |
| Manual run | Choose a game (all its places), one place key (e.g. `extract__map__forest_cabin`) or `all`, and `dev` or `prod`. |

Missing secret or variable: the publish step prints a notice and exits 0 (no failure), so a map
can merge before its place exists. Change selection: a file under `places/hub/` or
`places/maps/<id>/` selects only that place; `shared/`, `tests/` or other game files select every
place of the game; `packages/`, `rokit.toml`, lint config, `studio/tools/`, `studio/ci/` or the
workflow select everything. Markdown-only changes select nothing.

## Limits

- The API does not update `EditableImage`, `EditableMesh`, `PartOperation` (unions), `SurfaceAppearance`
  or `BaseWrap` instances. A game using them needs a Studio publish.
- Publishing replaces the whole place. Rebuild + republish any earlier commit to roll back.
- Roblox may rate-limit uploads; publishing is serialized per place by a concurrency group.
- New experiences are private. Set access in Creator Hub before inviting anyone to a Dev place.

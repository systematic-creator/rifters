# Gotchas (read once)

## Phone-only limits (the owner has only an Android phone)

- **Roblox Studio is Windows/Mac only.** No Studio on Android. That means no live Rojo sync, no
  Studio Assistant, no Studio MCP server, no in-Studio playtest or screenshot tools. Agents and CI
  work from files; the phone plays the published result in the Roblox app.
- **Creating experiences/places is a Creator Hub/Studio step.** Open Cloud cannot create a universe
  or place. Rifters needs one place per map plus the hub, all in one universe. As of late
  2026 a new blank place is added in Studio (Asset Manager -> Places -> Add New Place); Creator Hub's
  "Add a Place" only offers to download Studio for a new place. Plan one short Windows/Mac session
  that creates several spare map places at once; renaming and settings work from a phone browser.
- **Assets** (meshes, textures, audio, animations) need uploading by the owner (Creator Hub web) or
  a desktop session. Prefer primitive/procedural content and Roblox-provided assets. Agents never
  invent asset IDs: use IDs recorded in the design doc.
- **Models authored in Studio** must be exported as `.rbxm` into `src/` to survive. Without a desktop,
  author in Luau.
- **Visual verification is limited.** Agents cannot screenshot the game. Rely on tests, logs,
  and the owner's playtest notes.

## Roblox behavior

- Publishing replaces the entire place. Unmapped content is deleted.
- The Place Publishing API skips `EditableImage`, `EditableMesh`, `PartOperation`, `SurfaceAppearance`, `BaseWrap`.
  Avoid unions; use primitives or imported meshes.
- Properties Rojo cannot set via live sync (MeshId, terrain, CSG) are fine with `rojo build`.
- Group-owned API keys cannot get `universe:publish`. Use a user-owned key.
- Never trust the client: remote arguments can be anything. Validate type, range and rate on the server.
- `game.Players.LocalPlayer` and client-only services do not exist on the server.
- DataStores: version your schema, use `UpdateAsync`, handle failures with retries. Studio/API-key access
  to DataStores needs separate permissions; do not add them to the publish key.
- Place-file builds are deterministic from a commit: to roll back, republish an older commit.
- **Teleports:** `TeleportService:TeleportAsync` only works in a live server (not in Studio) and only
  between places of the same universe. Reserved servers use `TeleportOptions.ReservedServerId`
  set to a fresh GUID (`ShouldReserveServer` and `ReserveServer` are deprecated). Teleport data
  is visible to and editable by clients: never use it for anything of value.
- **Multi-place saving:** DataStores are shared across a universe. The hub and map servers hand
  the profile over with a session lock in the record; a teleport can arrive before the previous
  server released the lock, so loads retry for a while (see `ProfileStore.luau`).
- `Player:LoadCharacter` is deprecated; use `LoadCharacterAsync` (it yields).
- `luau-lsp` (run by `studio/tools/typecheck.sh`) catches API drift that selene cannot, such as
  deprecated or removed members. Keep it green.

## Repo and process

- Pushing `.github/workflows/*` needs a token with the `workflow` scope. If a push is rejected, keep
  the change in `studio/ci/studio-ci.yml` and tell the owner.
- `Packages/` from Wally is git-ignored and recreated by CI.
- Game and map ids are lowercase `a-z0-9_`. Variables are per place:
  `RBX_<GAME>_HUB_DEV_PLACE_ID`, `RBX_<GAME>_MAP_<MAP>_DEV_PLACE_ID` (ids upper-cased).
- Map agents edit only their own `places/maps/<map_id>/` folder; never another map, the hub or `shared/`.
- `studio/tools/new_game.py` is not in use while the studio is focused on one game.
- Never put the API key in a prompt, file, issue, PR or log. If it leaks, tell the owner to revoke it.

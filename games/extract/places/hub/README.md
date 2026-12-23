# Hub place

The universe's **start place**: stash, trader (sell), shop (buy), loadout prep, social
space, and one walk-through gateway per registered map (to become the ring of 7 rift gates in the approved hub, [`docs/hub.md`](../../docs/hub.md); `Shared/MapList.luau`,
[`docs/hub_redesign.md`](../../docs/hub_redesign.md) section 3.1). Walking into a gateway (or its
Join squad prompt) starts a squad countdown; at zero the squad teleports to a reserved server of that map's
place (`Shared/PlaceIds.luau`).

- Code: `src/server/HubWorld.luau` (world built in code), framework `HubServer` in `shared/src/server`.
- CI variable: `RBX_EXTRACT_HUB_DEV_PLACE_ID` (and `_PROD_`). Dev place id: `86461897014183` (universe `10781154263`).
- Build: `rojo build games/extract/places/hub/default.project.json -o build/hub.rbxl`
- Approved overhaul (frontier camp, 7 wedges, rift gate ring, Researcher tent, Homestead Isle): [`docs/hub.md`](../../docs/hub.md). The current island build is described in [`docs/hub-world.md`](../../docs/hub-world.md) (archived).

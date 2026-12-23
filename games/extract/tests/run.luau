-- Offline tests for Extract. Run from the repo root:
--   lune run games/extract/tests/run.luau
-- Covers the pure shared modules (items, loot, stash, shop, sounds, weapons, combat,
-- killer archetypes, the killer brain and abilities), every map manifest, map
-- registration and every map's Build (run against Lune's Roblox Instance API).
-- Exits non-zero on any failure.
--
-- This file is a thin runner. It discovers games/extract/tests/specs/*.spec.luau
-- and runs them in sorted filename order. Add a new spec file per job or feature.
-- Never edit this runner (or harness.luau) just to add tests.
local harness = require("./harness")
harness.run()

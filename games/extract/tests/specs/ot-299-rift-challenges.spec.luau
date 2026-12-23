-- Tests: OT-299 (D173), optional colour-coded Rift Challenges: spawn rules and seeded
-- determinism, rarity weights, objective choice, enemy pools by rarity, the Rift Escalation
-- reward bonus, objective results, and that a challenge starts only when a Rifter activates
-- it and never runs in the hub.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("ot-299 rift challenges")

	local R = loadModule(SHARED .. "RiftChallenges.luau")
	local SERVER = GAME .. "/shared/src/server/"
	local CLIENT = GAME .. "/shared/src/client/"

	local function noComments(src: string): string
		return (src:gsub("%-%-[^\n]*", ""))
	end

	test("ot-299: the rift schedule is seeded, spaced and stays out of the raid's end", function()
		local a = R.schedule(42, 900)
		local b = R.schedule(42, 900)
		eq(#a, #b, "same seed, same schedule")
		for i, t in a do
			eq(t, b[i], "same times")
		end
		check(#a >= 1 and #a <= R.MaxPerRaid, "one to MaxPerRaid rifts in a full raid")
		check(a[1] >= R.FirstAt[1] and a[1] <= R.FirstAt[2], "the first rift inside its window")
		for i = 2, #a do
			local gap = a[i] - a[i - 1]
			check(gap >= R.Gap[1] - 1 and gap <= R.Gap[2] + 1, "spaced by the gap")
		end
		for _, t in a do
			check(t <= 900 - R.EndBuffer, "never in the last minutes")
		end
		eq(#R.schedule(42, 200), 0, "a very short raid gets none")
		local differs = false
		for seed = 1, 20 do
			differs = differs or R.schedule(seed, 900)[1] ~= a[1]
		end
		check(differs, "other seeds give other times")
		check(not R.mayAppear(100, 900, 120, false), "not before its time")
		check(R.mayAppear(130, 900, 120, false), "on time")
		check(not R.mayAppear(130, 900, 120, true), "never while another waits or runs")
		check(not R.mayAppear(800, 900, 120, false), "never in the end buffer")
		check(not R.mayAppear(130, 900, nil, false), "nothing scheduled: nothing")
	end)

	test("ot-299: rarity weights: common most often, legendary rare", function()
		local counts = { common = 0, uncommon = 0, rare = 0, epic = 0, legendary = 0 }
		local r = R.rng(7)
		local n = 20000
		for _ = 1, n do
			local id = R.rarityFor(r())
			counts[id] += 1
		end
		check(counts.common > counts.uncommon, "common > uncommon")
		check(counts.uncommon > counts.rare, "uncommon > rare")
		check(counts.rare > counts.epic, "rare > epic")
		check(counts.epic > counts.legendary, "epic > legendary")
		check(counts.legendary > 0, "legendary happens")
		check(counts.legendary / n < 0.05, "legendary stays rare")
		local total = 0
		for _, id in R.Rarities do
			total += R.Weights[id]
		end
		check(math.abs(counts.common / n - R.Weights.common / total) < 0.02, "common matches its weight")
		eq(R.rarityFor(0), "common", "the lowest roll is common")
		eq(R.rarityFor(0.9999), "legendary", "the top roll is legendary")
		eq(R.rarityFor(5), "legendary", "a roll past 1 is clamped")
	end)

	test("ot-299: objectives by rarity", function()
		local function all(rarity: string): { [string]: boolean }
			local seen = {}
			for i = 0, 99 do
				seen[R.objectiveFor(rarity, i / 100)] = true
			end
			return seen
		end
		local common = all("common")
		check(common.defeat and not common.waves and not common.survive, "common: a timed defeat")
		local unc = all("uncommon")
		check(unc.defeat and unc.waves and not unc.survive, "uncommon: defeat or waves")
		local rare = all("rare")
		check(rare.waves and rare.survive, "rare: waves or survival")
		local epic = all("epic")
		check(epic.defeat and epic.waves and epic.survive, "epic: any")
		local leg = all("legendary")
		check(leg.waves and leg.survive and not leg.defeat, "legendary: waves or survival")
		for _, id in R.Rarities do
			local t = R.Tuning[id]
			check(t.seconds > 0 and t.survive > 0 and t.enemies > 0 and t.waves >= 1, id .. ": tuned")
			check(t.enemies <= R.MaxAlive, id .. ": never more than MaxAlive at once")
		end
	end)

	test("ot-299: enemy pools by rarity (D173)", function()
		local pools = { region = { "hollowed", "glimmer" }, otherRegions = { "thornling" }, crossGenre = { "gremlin" } }
		local function sample(rarity: string, n: number)
			local r = R.rng(99)
			local out = { region = 0, other_region = 0, cross_genre = 0, elite = 0, total = 0 }
			for _ = 1, n do
				local e = R.enemyFor(rarity, pools, r)
				out[e.source] += 1
				out.total += 1
				if e.elite then
					out.elite += 1
				end
				check(e.kind == "mob", "enemyFor gives mobs (bosses come from bringsBoss)")
			end
			return out
		end
		for _, id in { "common", "uncommon", "rare" } do
			local s = sample(id, 2000)
			eq(s.region, s.total, id .. ": only the current region's mobs")
			eq(s.elite, 0, id .. ": no elites")
		end
		local epic = sample("epic", 4000)
		check(epic.elite > 0, "epic: a chance of elites")
		check(epic.other_region > 0, "epic: a chance of other-region mobs")
		eq(epic.cross_genre, 0, "epic: never cross-genre")
		check(epic.region > epic.other_region, "epic: still mostly local")
		local leg = sample("legendary", 20000)
		check(leg.cross_genre > 0, "legendary: a chance of cross-genre mobs")
		check(leg.cross_genre / leg.total < 0.05, "legendary: a very small one")
		check(leg.elite > 0 and leg.other_region > 0, "legendary keeps the epic chances")
		-- bosses: Legendary only
		for _, id in { "common", "uncommon", "rare", "epic" } do
			check(not R.bringsBoss(id, 0), id .. ": never a boss")
		end
		check(R.bringsBoss("legendary", 0.01), "legendary: a chance of a higher-rank boss")
		local archetypes = {
			{ id = "thornmother", genres = { "horror" } },
			{ id = "masked_slasher", genres = { "horror" } },
			{ id = "trapper", genres = { "western" } },
		}
		eq(R.bossFor(archetypes, "western", 0.5), "trapper", "a boss of the rift's genre")
		eq(R.bossFor(archetypes, "horror", 0), "masked_slasher", "seeded pick (sorted ids)")
		eq(R.bossFor(archetypes, "horror", 0.99), "thornmother", "seeded pick, the other end")
		eq(R.bossFor(archetypes, "fantasy", 0.5), nil, "no placed list, no boss of the genre: nil")
		-- the map's own bosses (manifest.killers): the genre first, else any the map places
		local placed = { "masked_slasher", "trapper" }
		eq(R.bossFor(archetypes, "horror", 0.99, placed), "masked_slasher", "only bosses the map places")
		eq(R.bossFor(archetypes, "western", 0, placed), "trapper", "the placed boss of the genre first")
		eq(
			R.bossFor(archetypes, "fantasy", 0, placed),
			"masked_slasher",
			"Sundered Realm: fantasy regions still get a boss the map places"
		)
		eq(R.bossFor(archetypes, "fantasy", 0.99, placed), "trapper", "seeded pick among the placed")
		eq(R.bossFor(archetypes, "horror", 0.5, {}), nil, "a map that places no boss: elite stand-in")
		eq(R.bossFor(archetypes, "horror", 0.5, { "nobody" }), nil, "unknown ids are ignored")
		check(not R.bringsBoss("legendary", 0.99), "but only a chance")
		-- empty pools fall back, then give nothing
		local fallback =
			R.enemyFor("common", { region = {}, otherRegions = { "thornling" }, crossGenre = {} }, R.rng(1))
		eq(fallback.id, "thornling", "no local mobs: the map's other mobs")
		eq(
			R.enemyFor("common", { region = {}, otherRegions = {}, crossGenre = {} }, R.rng(1)),
			nil,
			"nothing at all: nil"
		)
		check(R.Elite.health > 1 and R.Elite.health <= 2, "elites are stronger, still mobs")
		check(R.Elite.damage >= 1 and R.Elite.damage <= 1.5, "elite damage stays modest")
	end)

	test("ot-299: a plan is seeded; rewards scale with rarity and Rift Escalation", function()
		local p1, p2 = R.plan(1234), R.plan(1234)
		eq(p1.rarity, p2.rarity, "same seed, same rarity")
		eq(p1.objective, p2.objective, "same objective")
		eq(p1.seconds, p2.seconds, "same time limit")
		check(#p1.label > 0 and p1.label == R.Look[p1.rarity].label, "labelled")
		local last = 0
		for _, id in R.Rarities do
			local rolls = R.rewardRolls(id, 0)
			check(rolls >= last, id .. ": rewards grow with rarity")
			last = rolls
		end
		check(R.rewardRolls("legendary", 0) > R.rewardRolls("common", 0), "legendary pays more than common")
		eq(R.rewardRolls("rare", 0), R.Tuning.rare.rolls, "no escalation: the base rolls")
		check(R.rewardRolls("rare", 2) > R.rewardRolls("rare", 0), "Rift Escalation adds rolls")
		eq(R.rewardRolls("rare", 5), R.Tuning.rare.rolls + R.MaxEscalationRolls, "escalation rolls are capped")
		eq(R.rewardRolls("rare", 0 / 0), R.Tuning.rare.rolls, "a bad tier counts as 0")
		local cache = {
			entries = {
				{ genres = { "horror", "western" }, item = "gold_watch", weight = 40 },
				{ genres = { "all" }, item = "gemstone", weight = 20 },
				{ genres = { "fantasy" }, item = "strange_idol", weight = 5 },
			},
		}
		local fantasy = R.rewardTableFor(cache, "fantasy")
		eq(#fantasy.entries, 2, "fantasy: the all row and the fantasy row")
		eq(fantasy.rolls, 1, "one roll per reward pass (MobLoot caps each)")
		eq(#R.rewardTableFor(cache, "horror").entries, 2, "horror: gold watch and gemstone")
		eq(R.rewardTableFor(nil, "horror"), nil, "no table: nil")
	end)

	test("ot-299: objective results", function()
		local defeat = { objective = "defeat", seconds = 60, waves = 1 }
		local base = { now = 10, startedAt = 0, killed = 0, alive = 3, near = true, wave = 0 }
		eq(R.status(defeat, base), "running", "defeat: enemies left, time left")
		eq(
			R.status(defeat, { now = 30, startedAt = 0, killed = 3, alive = 0, near = true, wave = 1 }),
			"won",
			"all down in time"
		)
		eq(
			R.status(defeat, { now = 61, startedAt = 0, killed = 1, alive = 2, near = true, wave = 0 }),
			"lost",
			"time ran out"
		)
		local waves = { objective = "waves", seconds = 90, waves = 3 }
		eq(
			R.status(waves, { now = 30, startedAt = 0, killed = 4, alive = 0, near = true, wave = 1 }),
			"running",
			"more waves to come"
		)
		eq(
			R.status(waves, { now = 80, startedAt = 0, killed = 12, alive = 0, near = true, wave = 3 }),
			"won",
			"every wave cleared"
		)
		local survive = { objective = "survive", seconds = 45, waves = 1 }
		eq(
			R.status(survive, { now = 20, startedAt = 0, killed = 0, alive = 4, near = true, wave = 0 }),
			"running",
			"holding"
		)
		eq(
			R.status(survive, { now = 46, startedAt = 0, killed = 0, alive = 4, near = true, wave = 0 }),
			"won",
			"held long enough"
		)
		eq(
			R.status(survive, { now = 20, startedAt = 0, killed = 0, alive = 4, near = false, wave = 0 }),
			"lost",
			"left the rift"
		)
		check(R.objectiveText("defeat", 30, 1, 3):find("Defeat", 1, true) ~= nil, "defeat text")
		check(R.objectiveText("waves", 30, 1, 3):find("wave 2/3", 1, true) ~= nil, "waves text")
		check(R.objectiveText("survive", 12.2, 0, 0):find("13 s", 1, true) ~= nil, "survive text")
		for _, id in { "defeat", "waves", "survive" } do
			check(not R.objectiveText(id, 1, 0, 1):lower():find("player", 1, true), id .. ": copy says Rifter")
		end
	end)

	test("ot-299: rifts appear away from exits and Rifters, deterministically", function()
		local candidates = { { 0, 0, 0 }, { 100, 0, 0 }, { 200, 0, 0 }, { 300, 0, 0 } }
		local exits = { { 5, 0, 0 } }
		local players = { { 205, 0, 0 } }
		for seed = 1, 30 do
			local p = R.pickSpot(seed, candidates, exits, players)
			check(p ~= nil, "a spot")
			check(p[1] == 100 or p[1] == 300, "never near an exit or a Rifter")
			local again = R.pickSpot(seed, candidates, exits, players)
			eq(again[1], p[1], "same seed, same spot")
		end
		eq(R.pickSpot(1, { { 0, 0, 0 } }, exits, {}), nil, "no fitting spot: no rift")
		eq(R.pickSpot(1, {}, {}, {}), nil, "no candidates: no rift")
	end)

	test("ot-299: colour is never the only rarity cue", function()
		local labels, sigs = {}, {}
		for _, id in R.Rarities do
			local look = R.Look[id]
			check(type(look.label) == "string" and look.label:find("Rift", 1, true) ~= nil, id .. ": a name")
			check(not labels[look.label], id .. ": a unique name")
			labels[look.label] = true
			local sig = look.shape .. "/" .. look.shards .. "/" .. look.pattern
			check(not sigs[sig], id .. ": a unique shape, shard count and pattern")
			sigs[sig] = true
		end
		local client = noComments(fs.readFile(CLIENT .. "RiftChallengeClient.luau"))
		check(client:find("RaritiesColorblind", 1, true) ~= nil, "the colour-blind palette is used when set")
		check(client:find("FireServer", 1, true) == nil, "the client sends nothing (the prompt is the server's)")
	end)

	test("ot-299: a challenge starts only when a Rifter activates it; never in the hub", function()
		local server = noComments(fs.readFile(SERVER .. "RiftChallengeServer.luau"))
		-- enemies spawn only from activate (the prompt's Triggered), never when the rift appears
		local appearAt = server:find("local function appear", 1, true)
		local activateAt = server:find("local function activate", 1, true)
		check(appearAt ~= nil and activateAt ~= nil, "appear and activate exist")
		local appearBody = server:sub(appearAt :: number)
		local appearEnd = appearBody:find("\n\tend\n", 1, true)
		local body = appearBody:sub(1, appearEnd or #appearBody)
		check(
			body:find("spawnOne", 1, true) == nil and body:find("startWave", 1, true) == nil,
			"appearing spawns nothing"
		)
		check(body:find("prompt.Triggered:Connect", 1, true) ~= nil, "a hold prompt opens it")
		check(server:find("HoldDuration", 1, true) ~= nil, "a hold, not a tap")
		check(server:find("MobLoot.onKill", 1, true) ~= nil, "rewards go through the normal mob loot path")
		check(server:find("for i = 1, rolls", 1, true) == nil, "one loot pass per Rifter, not one per roll")
		check(server:find("KillerAI.spawn", 1, true) ~= nil, "a Legendary boss roll spawns a real boss")
		check(server:find("manifest.killers", 1, true) ~= nil, "the boss comes from the bosses the map places")
		local sundered = fs.readFile(GAME .. "/places/maps/sundered_realm/src/map/Manifest.luau")
		check(sundered:find('archetype = "masked_slasher"', 1, true) ~= nil, "the Sundered Realm places a boss to pick")
		check(server:find("damagePlayer = function", 1, true) ~= nil, "with this module's own damage callback")
		check(
			server:find("boss.stop", 1, true) ~= nil or server:find("(c.boss :: any).stop", 1, true) ~= nil,
			"the boss leaves when the challenge ends"
		)
		check(server:find("Linger", 1, true) ~= nil, "an unopened rift fades on its own")
		-- the hub: neither boot starts anything there
		local sboot = noComments(fs.readFile(SERVER .. "RiftChallengeBoot.server.luau"))
		check(sboot:find('FindFirstChild("Map")', 1, true) ~= nil, "the server boot needs the raid's Map folder")
		local hub = fs.readFile(GAME .. "/places/hub/default.project.json")
		check(hub:find('"Map"', 1, true) == nil, "the hub mounts no Map folder")
		local cboot = noComments(fs.readFile(CLIENT .. "RiftChallengeBoot.client.luau"))
		check(cboot:find('"RaidHud"', 1, true) ~= nil, "the client boot waits for the raid HUD")
		local hubHud = fs.readFile(CLIENT .. "HubHud.luau")
		check(hubHud:find('Name = "RaidHud"', 1, true) == nil, "the hub never makes a RaidHud")
	end)
end

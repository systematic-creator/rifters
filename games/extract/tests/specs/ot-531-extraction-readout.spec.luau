--!strict
return function(ctx: any)
	local Readout = ctx.loadModule(ctx.SHARED .. "ExtractionReadout.luau")
	local test, eq, check = ctx.test, ctx.eq, ctx.check

	local function fullInput(): { [string]: any }
		local loot: { any } = {}
		for i = 1, 3 do
			table.insert(loot, { name = `Item {i}`, count = i, quality = "good", rarity = "rare" })
		end
		return {
			raidId = "raid-531",
			writtenAt = 1798416000,
			viewed = false,
			xpBySource = { combat = 120, extraction = 80, objectives = 45, quest = 60, bonus = 15 },
			loot = loot,
			quests = {
				{ name = "Clear the mill", progress = 2, target = 3 },
				{ name = "Deliver scrap", progress = 1, target = 1 },
			},
			fpGains = { { faction = "horror", amount = 30 }, { faction = "fantasy", amount = 10 } },
			skillGains = { { skill = "Smithing", xp = 25, levelUps = 1 } },
			codexUnlocks = { "mob:gremlin", "lore:hub-intro" },
		}
	end

	test("OT-531 full snapshot building formats every section", function()
		local snap, err = Readout.build(fullInput())
		eq(err, nil)
		check(snap ~= nil, "snapshot built")
		eq(snap.raidId, "raid-531")
		eq(snap.writtenAt, 1798416000)
		eq(snap.viewed, false)
		eq(snap.xpTotal, 320)
		eq(#snap.xpRows, 5)
		eq(snap.xpRows[1].source, "combat")
		eq(snap.xpRows[1].text, "Combat +120 XP")
		eq(snap.xpRows[4].label, "Quest / Contract")
		eq(snap.xpRows[4].text, "Quest / Contract +60 XP")
		eq(snap.xpBySource.combat, 120)
		eq(#snap.loot, 3)
		eq(snap.loot[1].name, "Item 1")
		eq(snap.loot[1].count, 1)
		eq(snap.loot[1].quality, "Good")
		eq(snap.loot[1].rarity, "rare")
		eq(snap.loot[1].text, "Item 1 x1 · ▲ R Rare · Good")
		eq(#snap.quests, 2)
		eq(snap.quests[1].text, "Clear the mill — 2/3")
		eq(snap.quests[2].completed, true)
		eq(snap.quests[2].text, "Deliver scrap — Completed")
		eq(snap.fpTotal, 40)
		eq(snap.fpGains[1].text, "horror +30 FP")
		eq(snap.skillGains[1].text, "Smithing +25 XP · +1 level")
		eq(snap.codexCount, 2)
		local display, derr = Readout.format(fullInput())
		eq(derr, nil)
		eq(display.codex.text, "2 new Codex unlocks")
		eq(display.codex.keys[1], "mob:gremlin")
		eq(display.xpTotal, 320)
		eq(Readout.summarizeCodex({}).text, "No new Codex unlocks")
		eq(Readout.summarizeCodex({ "a" }).text, "1 new Codex unlock")
	end)

	test("OT-531 row caps clamp loot, quest, skill and codex rows", function()
		local input = fullInput()
		local loot: { any } = {}
		for i = 1, 30 do
			table.insert(loot, { name = `Loot {i}`, count = 1, rarity = "common" })
		end
		input.loot = loot
		local quests: { any } = {}
		for i = 1, 14 do
			table.insert(quests, { name = `Quest {i}`, progress = 0, target = 1 })
		end
		input.quests = quests
		local skills: { any } = {}
		for i = 1, 12 do
			table.insert(skills, { skill = `Skill {i}`, xp = 1 })
		end
		input.skillGains = skills
		local keys: { any } = {}
		for i = 1, 16 do
			table.insert(keys, `mob:mob{i}`)
		end
		table.insert(keys, "mob:mob1")
		input.codexUnlocks = keys
		local snap = Readout.build(input)
		eq(#snap.loot, 24)
		eq(snap.loot[24].name, "Loot 24")
		eq(#snap.quests, 10)
		eq(#snap.skillGains, 8)
		eq(#snap.codexUnlocks, 12)
		eq(snap.codexCount, 12)
		check(#snap.xpRows <= Readout.MaxXpRows, "xp rows within cap")
		eq(Readout.MaxLootRows, 24)
		eq(Readout.MaxQuestRows, 10)
		eq(Readout.MaxSkillRows, 8)
		eq(Readout.MaxCodexKeys, 12)
	end)

	test("OT-531 missing quality defaults to Average and rarity markers are complete", function()
		local row = Readout.formatLootRow({ name = "Scrap Metal", count = 3, rarity = "common" })
		eq(row.quality, "Average")
		eq(row.text, "Scrap Metal x3 · ● C Common · Average")
		eq(Readout.formatLootRow({ name = "X", count = 1, quality = "unknown", rarity = "epic" }).quality, "Average")
		local expected: { [string]: { string } } = {
			common = { "dot", "●", "C", "Common" },
			uncommon = { "diamond", "◆", "U", "Uncommon" },
			rare = { "triangle", "▲", "R", "Rare" },
			epic = { "star", "★", "E", "Epic" },
			legendary = { "hexagon", "⬡", "L", "Legendary" },
		}
		for rarity, marker in expected do
			local r = Readout.formatLootRow({ name = "X", count = 1, rarity = rarity, quality = "great" })
			eq(r.rarityShape, marker[1])
			eq(r.rarityGlyph, marker[2])
			eq(r.rarityTag, marker[3])
			eq(r.rarityLabel, marker[4])
			eq(r.quality, "Great")
		end
		for _, label in { "Terrible", "Bad", "Poor", "Average", "Decent", "Good", "Great" } do
			eq(Readout.formatLootRow({ name = "X", count = 1, quality = string.lower(label) }).quality, label)
		end
	end)

	test("OT-531 rejects malformed and teleport-only input", function()
		local snap, err = Readout.build({ loot = { { name = "X", count = 1 } }, xpBySource = { combat = 10 } })
		eq(snap, nil)
		eq(err, "missing_raid_id")
		local snap2, err2 = Readout.build({ raidId = "r1", loot = {} })
		eq(snap2, nil)
		eq(err2, "missing_written_at")
		local snap3, err3 = Readout.sanitize({ raidId = "r1", writtenAt = "now" })
		eq(snap3, nil)
		eq(err3, "missing_written_at")
		local teleport = fullInput()
		teleport.raidId = nil
		teleport.writtenAt = nil
		teleport.source = "teleport"
		local snap4, err4 = Readout.build(teleport)
		eq(snap4, nil)
		eq(err4, "untrusted_source")
		local stampedTeleport = fullInput()
		stampedTeleport.fromTeleport = true
		local snap5, err5 = Readout.sanitize(stampedTeleport)
		eq(snap5, nil)
		eq(err5, "untrusted_source")
		eq(Readout.build(nil), nil)
		local ok, verr = Readout.validate(fullInput())
		eq(ok, true)
		eq(verr, nil)
		eq(Readout.isServerStamped(fullInput()), true)
		eq(Readout.isServerStamped({ raidId = "r1" }), false)
		local badRows = fullInput()
		badRows.loot = { { count = 1 }, { name = "Kept", count = 0 }, { name = "Kept", count = 2 }, "junk" }
		local cleaned = Readout.build(badRows)
		eq(#cleaned.loot, 1)
		eq(cleaned.loot[1].name, "Kept")
	end)

	test("OT-531 viewed toggle does not mutate payout numbers or the input", function()
		local input = fullInput()
		local snap = Readout.build(input)
		eq(Readout.shouldAutoOpen(snap), true)
		local viewed, err = Readout.markViewed(snap)
		eq(err, nil)
		eq(viewed.viewed, true)
		eq(snap.viewed, false)
		eq(viewed.xpTotal, snap.xpTotal)
		eq(viewed.fpTotal, snap.fpTotal)
		eq(viewed.codexCount, snap.codexCount)
		eq(#viewed.loot, #snap.loot)
		eq(viewed.loot[1].text, snap.loot[1].text)
		eq(viewed.skillGains[1].xp, snap.skillGains[1].xp)
		eq(Readout.shouldAutoOpen(viewed), false)
		eq(Readout.shouldAutoOpen(nil), false)
		-- sanitize round-trips a viewed snapshot unchanged in values
		local again = Readout.sanitize(viewed)
		eq(again.viewed, true)
		eq(again.xpTotal, 320)
		local fresh = Readout.markViewed(fullInput())
		eq(fresh.viewed, true)
	end)

	test("OT-531 pure module has no services, requires or asset ids", function()
		local src = ctx.fs.readFile(ctx.SHARED .. "ExtractionReadout.luau")
		eq(string.find(src, "require(", 1, true), nil)
		eq(string.find(src, "rbxassetid", 1, true), nil)
		for _, word in { "DataStore", "TeleportService", "RemoteEvent", "game:GetService" } do
			eq(string.find(src, word, 1, true), nil)
		end
	end)
end

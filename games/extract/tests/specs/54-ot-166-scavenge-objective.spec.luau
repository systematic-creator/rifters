-- Tests: OT-166 scavenge objective
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local Stash = _ExtractTestCtx.Stash
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local ot137Deps = _ExtractTestCtx.ot137Deps
	local test = _ExtractTestCtx.test

	-- OT-166: the scavenge objective (bring out N of these items; found loot only) -------------
	-- (a function, not a do block: the main chunk is out of local registers)
	local function ot166Tests()
		local Q = loadModule(SHARED .. "Quests/init.luau")
		local pool = loadModule(SHARED .. "Quests/contracts/scavenge_fixture.luau")
		local S = Q.Scavenge
		local function factionData(): { any }
			local out = {}
			for _, file in fs.readDir(SHARED .. "Factions") do
				if string.sub(file, -5) == ".luau" then
					table.insert(out, loadModule(SHARED .. "Factions/" .. file))
				end
			end
			return out
		end
		local function soldDeps(): any
			local deps = ot137Deps()
			deps.sold = Q.soldItems(Shop, factionData())
			return deps
		end

		test("OT-166 scavenge: fixtures validate; shop, weapon, unknown and repeated items are refused", function()
			local deps = soldDeps()
			local list, errs = Q.loadPools({ pool }, deps, true)
			eq(#errs, 0, "fixtures valid: " .. table.concat(errs, "; "))
			eq(#list, 2, "two fixture contracts")
			eq(#Q.loadPools({ pool }, deps), 0, "a test-only pool is never offered (no payouts, economy sim unchanged)")
			-- what the shops sell: the General Store and every faction shop item
			check(deps.sold.battery and deps.sold.fire_axe and deps.sold.vigil_tonic, "store and faction shop items")
			check(
				not deps.sold.porcelain_fragment and not deps.sold.weathered_horseshoe,
				"loot-only items are not sold"
			)
			local base = pool.contracts[1]
			local function rejects(target: any, why: string, d: any?)
				local c = table.clone(base)
				c.target = target
				check(not Q.validate(c, d or deps), why)
			end
			rejects({ items = { "battery" }, count = 2 }, "a General Store item: no buy-then-deliver loop")
			rejects({ items = { "vigil_tonic" }, count = 2 }, "a faction shop item (CP) is refused too")
			rejects({ items = { "machete" }, count = 1 }, "a weapon cannot be asked for")
			rejects({ items = { "not_an_item" }, count = 1 }, "an unknown item")
			rejects({ items = { "gold_bar", "gold_bar" }, count = 1 }, "an item listed twice")
			rejects({ items = {}, count = 1 }, "no items")
			rejects(
				{ items = { "gold_bar", "gemstone", "old_coin", "gold_watch", "music_box" }, count = 1 },
				"five items"
			)
			rejects({ count = 3 }, "items are required")
			rejects({ items = { "gold_bar" }, count = 1, zone = "water_tower" }, "no zone")
			rejects({ items = { "gold_bar" }, count = Config.Quests.MaxTargetCount + 1 }, "the count cap still holds")
			-- the game always checks the shops: QuestService passes them to every pool
			local service = fs.readFile(GAME .. "/shared/src/server/QuestService.luau")
			check(string.find(service, "Quests.soldItems(", 1, true) ~= nil, "QuestService builds the sold list")
			check(string.find(service, "sold = sold", 1, true) ~= nil, "and passes it to validation")
			-- progress: only the named items in an extraction event
			local ev = { kind = S.Event, items = { porcelain_fragment = 2, porcelain_doll = 1, gold_bar = 5 } }
			eq(Q.scavengeProgress(base, ev), 3, "the named items count")
			eq(Q.scavengeProgress(base, { kind = S.Event, items = { gold_bar = 4 } }), 0, "other items do not")
			eq(Q.scavengeProgress(base, { kind = "kill", items = ev.items }), 0, "other events do not")
			eq(Q.scavengeProgress(base, { kind = S.Event, items = { porcelain_doll = 0 / 0 } }), 0, "NaN is ignored")
		end)

		test("OT-166 scavenge: only loot found in this raid counts at extraction; stash items never do", function()
			local f = Q.newFinds()
			eq(next(Q.scavengeLeave(f, { porcelain_doll = 3 })), nil, "three dolls from the stash count nothing")
			Q.scavengeTake(f, "porcelain_doll", 1)
			local credit = Q.scavengeLeave(f, { porcelain_doll = 4 })
			eq(credit.porcelain_doll, 1, "one found doll and three stash dolls: one counts")
			eq(next(Q.scavengeLeave(f, { porcelain_doll = 4 })), nil, "and it never counts twice")
			-- a loadout item handed to a squad mate (a drop and a pick-up) nets to nothing
			local hand = Q.newFinds()
			Q.scavengeGive(hand, "gold_bar", 2)
			Q.scavengeTake(hand, "gold_bar", 2)
			eq(next(Q.scavengeLeave(hand, { gold_bar = 2 })), nil, "a handed-over stash item does not count")
			-- found loot passed between squad mates still counts once
			local pass = Q.newFinds()
			Q.scavengeTake(pass, "gold_bar", 2)
			Q.scavengeGive(pass, "gold_bar", 2)
			Q.scavengeTake(pass, "gold_bar", 2)
			eq(Q.scavengeLeave(pass, { gold_bar = 2 }).gold_bar, 2, "found, dropped, picked up by a mate: counts")
			-- the raid is never credited more than it found, in any order
			local squad = Q.newFinds()
			Q.scavengeTake(squad, "gemstone", 3) -- raider A finds three
			local b = Q.scavengeLeave(squad, { gemstone = 3 }) -- raider B extracts first with three stash gems
			local a = Q.scavengeLeave(squad, { gemstone = 3 })
			eq((b.gemstone or 0) + (a.gemstone or 0), 3, "three found, three credited across the squad")
			-- a downed raider's loot leaves the ledger: nobody's stash copies count in its place
			local lost = Q.newFinds()
			Q.scavengeTake(lost, "old_coin", 2)
			Q.scavengeLeave(lost, { old_coin = 2 }) -- downed carrying them (thrown away)
			eq(next(Q.scavengeLeave(lost, { old_coin = 2 })), nil, "a mate's stash coins do not replace them")
			-- a found item that is used is gone
			local used = Q.newFinds()
			Q.scavengeTake(used, "gold_watch", 1)
			Q.scavengeGive(used, "gold_watch", 1)
			eq(next(Q.scavengeLeave(used, { gold_watch = 1 })), nil, "used, then a stash copy extracted: nothing")
			-- hostile numbers are ignored
			local odd = Q.newFinds()
			for _, n in { -3, 0, 0 / 0, math.huge } do
				Q.scavengeTake(odd, "gold_bar", n)
			end
			Q.scavengeTake(odd, "gold_bar", 1.7)
			eq(Q.scavengeLeave(odd, { gold_bar = 9 }).gold_bar, 1, "only whole, finite, positive counts")
		end)

		test(
			"OT-166 scavenge: server-side only, shared with holders and committed at extraction under the caps",
			function()
				-- the server module: no remote, fed by the raid server, reports one event at extraction
				local src = fs.readFile(GAME .. "/shared/src/server/QuestObjectives/Scavenge.luau")
				check(string.find(src, "Remotes", 1, true) == nil, "no remote: a client can never report loot")
				local reports, objectiveFns = {}, {}
				local fakeService = {
					registerObjective = function(kind: string, fn: any)
						objectiveFns[kind] = fn
					end,
					report = function(player: any, event: any)
						table.insert(reports, { player = player, event = event })
						return 1
					end,
				}
				local function chain(): any
					local node = {}
					function node.WaitForChild(_, key)
						return key
					end
					return node
				end
				local env = table.clone(buildEnv)
				env.game = {
					GetService = function()
						return {
							WaitForChild = function()
								return chain() -- Shared
							end,
						}
					end,
				}
				env.script = { Parent = { Parent = chain() } }
				env.require = function(key: any): any
					return assert(
						({ Quests = Q, QuestService = fakeService } :: any)[key],
						"unexpected require " .. tostring(key)
					)
				end
				local Scav = loadModule(GAME .. "/shared/src/server/QuestObjectives/Scavenge.luau", env)
				Scav.start()
				Scav.start()
				eq(objectiveFns.scavenge, Q.scavengeProgress, "registers the scavenge objective once")
				local ana, ben = { Name = "ana" }, { Name = "ben" }
				eq(next(Scav.onExtract(ben, { porcelain_doll = 2 })), nil, "stash dolls: no credit")
				eq(#reports, 0, "and nothing is reported")
				Scav.onTaken(ana, "porcelain_doll", 2)
				Scav.onTaken(ana, "porcelain_fragment", 1)
				Scav.onGiven(ana, "porcelain_fragment", 1) -- dropped and left behind
				Scav.onLost(ben, { gold_bar = 1 })
				local credit = Scav.onExtract(ana, { porcelain_doll = 2, porcelain_fragment = 1 })
				eq(credit.porcelain_doll, 2, "found dolls count")
				eq(credit.porcelain_fragment, nil, "the dropped fragment does not")
				eq(#reports, 1, "one report")
				eq(reports[1].player, ana, "for the extracting raider")
				eq(reports[1].event.kind, Q.Scavenge.Event, "a scavenge event")
				-- squad credit (OT-137): every member holding the contract shares a member's extraction
				local c
				for _, x in Q.loadPools({ pool }, soldDeps(), true) do
					if x.id == "scavenge_porcelain_pieces" then
						c = x
					end
				end
				local now = 20430 * 86400 + 100
				local key = Q.offerKey(c, Q.period("daily", now))
				local function holderBlock(): any
					local p = Stash.defaultProfile(Config)
					check(Q.accept(Q.block(p), { contract = c, key = key, current = true }, now, Config, 1), "accept")
					return p
				end
				local pa, pb, pc = holderBlock(), holderBlock(), Stash.defaultProfile(Config)
				local holders = { [1] = Q.block(pa), [2] = Q.block(pb), [3] = Q.block(pc) }
				local counts = Q.whoCounts(holders, key)
				eq(#counts, 2, "both holders share it; a mate without the contract does not")
				local add = Q.scavengeProgress(c, reports[1].event)
				eq(add, 2, "two of three")
				-- committed only at extraction, only on a map that counts, clamped to the count
				local byKey = { [key] = c }
				eq(#Q.commitRaid(Q.block(pa), { [key] = add }, byKey, "forest_cabin", MapList), 0, "outside the scope")
				eq(Q.block(pa).active[key].progress, 0, "nothing counted outside the scope")
				eq(#Q.commitRaid(Q.block(pa), { [key] = add }, byKey, "slasher_town", MapList), 0, "2 / 3")
				eq(#Q.commitRaid(Q.block(pa), { [key] = 9 }, byKey, "slasher_town", MapList), 1, "ready")
				eq(Q.block(pa).active[key].progress, 3, "clamped to the count")
				local coins = pa.coins
				check(Q.claim(pa, key, c, now, Config, ItemDb, Config.StashItemCap), "claim")
				eq(pa.coins, coins + 50, "paid")
				check(not Q.claim(pa, key, c, now, Config, ItemDb, Config.StashItemCap), "a claim pays once")
				-- a lost raid commits nothing: the holder who did not extract still has 0
				eq(Q.block(pb).active[key].progress, 0, "a holder who never extracted banks nothing")
			end
		)
	end
	ot166Tests()
end

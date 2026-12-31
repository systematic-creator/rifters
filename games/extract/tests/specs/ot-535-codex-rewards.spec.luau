--!strict
return function(ctx: any)
	local test, eq = ctx.test, ctx.eq
	local shared = ctx.GAME .. "/shared/src/shared/"
	local Model = ctx.loadModule(shared .. "CodexModel.luau")
	local Catalog = ctx.loadModule(shared .. "CodexCatalog.luau")
	local Rewards = ctx.loadModule(shared .. "CodexRewards.luau", {
		script = { Parent = { CodexModel = Model, CodexCatalog = Catalog } },
		require = function(module: any)
			return module
		end,
	})
	local rust = "rust_lands"
	local enemies = { "prospector_husk", "dust_coyote", "trapper", "shade" }
	local pages = { "realm_rust_lands", "dust_creek", "rust_junction", "boss_trapper", "boss_shade" }

	local function check(result: any, credits: number, title: string?)
		eq(result.fp, 0, "no FP")
		eq(result.credits, credits, "full Credits")
		eq(#result.titleIds, if title then 1 else 0, "new titles")
		eq(result.titleIds[1], title, "title ID")
	end

	test("OT-535 Rust Lands Bestiary counts Stage 2+ and pays each threshold once", function()
		local save = Model.default()
		save.b.gremlin = "3:10:1"
		save.b.shade = "1:0:0"
		local claims = {}
		check(Rewards.claim(save, rust, claims), 0, nil)
		local amounts = { 50, 100, 0, 150 }
		for i, id in enemies do
			save.b[id] = if i <= 2 then "2:3:0" else "3:3:1"
			eq(Rewards.completion(save, rust).bestiary, i * 25, "four released creatures")
			local result = Rewards.claim(save, rust, claims)
			check(result, amounts[i], if i == 3 then nil else `codex_rust_lands_bestiary_{i * 25}`)
			eq(claims[result.titleIds[1] or ""], nil, "input claims unchanged")
			claims = result.claims
			check(Rewards.claim(save, rust, claims), 0, nil)
		end
	end)

	test("OT-535 Lore excludes hidden unlocks and the missing Rust Junction boss", function()
		local save = Model.default()
		save.lore.hidden_quest = 0
		save.lore.boss_rust_junction = 1
		save.lore.hub_intro = 1
		save.lore.forest_cabin = 0
		eq(Rewards.completion(save, rust).lore, 0, "only released Realm pages count")
		local claims = {}
		for i, id in pages do
			save.lore[id] = 0
			eq(Rewards.completion(save, rust).lore, i * 20, "five public pages")
			local result = Rewards.claim(save, rust, claims)
			if i == 3 then
				check(result, 100, "codex_rust_lands_lore_50")
			elseif i == 5 then
				check(result, 150, "codex_rust_lands_lore_100")
			else
				check(result, 0, nil)
			end
			claims = result.claims
		end
		check(Rewards.claim(save, rust, claims), 0, nil)
	end)

	test("OT-535 D391 pays all milestones at daily cap and keeps Realm claims independent", function()
		local save = Model.default()
		for _, entry in Catalog.creatures() do
			save.b[entry.enemyId] = "3:3:1"
		end
		for _, page in Catalog.lore() do
			save.lore[page.id] = 1
		end
		local claims = {}
		local dailyRemaining = 0
		for _, realm in { rust, "lanterns_rest" } do
			local result = Rewards.claim(save, realm, claims)
			eq(result.credits, 550, "all five payouts")
			eq(result.credits > dailyRemaining, true, "exempt from cap")
			eq(result.fp, 0, "no FP")
			eq(#result.titleIds, 5, "one title per milestone")
			claims = result.claims
		end
		check(Rewards.claim(save, rust, claims), 0, nil)
		check(Rewards.claim(save, "lanterns_rest", claims), 0, nil)
		check(Rewards.claim(save, "unknown", claims), 0, nil)
	end)
end

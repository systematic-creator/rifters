--!strict
return function(ctx: any)
	local function rules()
		local children = {}
		for _, id in { "glimmer", "gremlin" } do
			table.insert(children, {
				IsA = function(_, class: string)
					return class == "ModuleScript"
				end,
				data = ctx.loadModule(ctx.SHARED .. "Mobs/" .. id .. ".luau"),
			})
		end
		local shared = {
			Mobs = {
				GetChildren = function()
					return children
				end,
			},
			TagRegistry = { data = ctx.loadModule(ctx.SHARED .. "TagRegistry.luau") },
			TagData = { data = ctx.loadModule(ctx.SHARED .. "TagData.luau") },
		}
		return ctx.loadModule(ctx.SHARED .. "Quests/objectives/eliminate.luau", {
			script = { Parent = { Parent = { Parent = shared } } },
			require = function(module: any)
				return module.data
			end,
		})
	end

	local tagged = { kind = "eliminate", variant = "mob_any", target = { tag = "creature.undead", count = 4 } }
	local function kill(E: any, uid: number, family: string)
		return E.mobKill({
			uid = uid,
			data = { id = family },
			damageByUserId = { [10] = 5, [20] = 15 },
		}, { [10] = true, [20] = true })
	end

	ctx.test("OT-523 D143 blocks tagged credit by default", function()
		local E = rules()
		ctx.eq(E.TaggedMobKillsEnabled, false)
		ctx.eq(E.progress(tagged, (kill(E, 1, "glimmer"))), 0)
	end)

	ctx.test("OT-523 matching kills credit top damage once per mob life", function()
		local E = rules()
		E.TaggedMobKillsEnabled = true
		local ledger = E.newLedger()
		local function report(uid: number, family: string)
			local event, key, who = kill(E, uid, family)
			ctx.eq(who, 20)
			return if E.firstTime(ledger, key) then E.progress(tagged, event) else 0
		end
		ctx.eq(report(1, "glimmer"), 1)
		ctx.eq(report(1, "glimmer"), 0)
		ctx.eq(report(2, "glimmer"), 1)
		ctx.eq(report(3, "gremlin"), 0)
	end)

	ctx.test("OT-523 tags preserve family constraints, untagged kills and boss knockdowns", function()
		local E = rules()
		local event = kill(E, 1, "glimmer")
		local family = { kind = "eliminate", variant = "mob_family", target = { family = "gremlin", tag = "tier.mob" } }
		local boss = { kind = "eliminate", variant = "killer_knockout", target = { killer = "killer_doll" } }
		for _, enabled in { false, true } do
			E.TaggedMobKillsEnabled = enabled
			ctx.eq(E.progress({ kind = "eliminate", variant = "mob_any" }, event), 1)
			ctx.eq(E.progress(family, event), 0)
			ctx.eq(E.progress(boss, event), 0)
			ctx.eq(E.progress(boss, { kind = "killer_knockout", killer = "killer_doll" }), 1)
		end
		ctx.eq(E.progress(family, (kill(E, 2, "gremlin"))), 1)
	end)
end

--!strict

return function(ctx: any)
	local ClassKits = ctx.loadModule(ctx.SHARED .. "ClassKits.luau")
	local WeaponAffix = ctx.loadModule(ctx.SHARED .. "WeaponAffix.luau")

	local function checkNoKiller(text: string)
		ctx.check(not string.find(string.lower(text), "killer", 1, true), "Outdated boss wording: " .. text)
	end

	ctx.test("Class skill descriptions use current boss wording", function()
		for _, classId in ClassKits.Ids do
			local kit = ClassKits.Kits[classId]
			ctx.check(kit ~= nil, "Missing kit: " .. classId)
			for _, skill in kit.skills do
				checkNoKiller(skill.description)
			end
		end
		for _, skill in ClassKits.Default.skills do
			checkNoKiller(skill.description)
		end
	end)

	ctx.test("Weapon affix lines use current boss wording", function()
		for _, def in WeaponAffix.Prefixes do
			checkNoKiller(def.line)
		end
	end)

	ctx.test("Skill and affix ids are unchanged", function()
		ctx.eq(
			table.concat(ClassKits.Ids, ","),
			"lamplighter,sexton,drover,prospector,scrapper,wayfarer,knight,runecaller"
		)
		local expectedSkills: { [string]: string } = {
			lamplighter = "searing_sweep,lantern_lure,kindle",
			sexton = "grave_sweep,toll_the_bell,last_rites",
			drover = "stampede_shove,trail_grit,drovers_whistle",
			prospector = "blasting_cap,rattle_pan,camp_coffee",
			scrapper = "scrap_slam,jury_rig,second_wind",
			wayfarer = "low_kick,road_dust,long_road",
			knight = "shield_bash,rally,steadfast",
			runecaller = "rune_pulse,echo_rune,mending_rune",
		}
		for _, classId in ClassKits.Ids do
			local ids = {}
			for _, skill in ClassKits.Kits[classId].skills do
				table.insert(ids, skill.id)
			end
			ctx.eq(table.concat(ids, ","), expectedSkills[classId])
		end
		local defaultIds = {}
		for _, skill in ClassKits.Default.skills do
			table.insert(defaultIds, skill.id)
		end
		ctx.eq(table.concat(defaultIds, ","), "second_wind_basic,field_dressing")
		ctx.eq(ClassKits.Default.id, "default")
		local affixIds = {}
		for _, def in WeaponAffix.Prefixes do
			table.insert(affixIds, def.id)
		end
		ctx.eq(
			table.concat(affixIds, ","),
			"keen,heavy,sturdy,searing,silent,luminous,swift,hexed,warding,notched,assay,gilded"
		)
	end)
end

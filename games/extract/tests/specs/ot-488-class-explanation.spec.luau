--!strict
-- Tests: OT-488 class pick explains each class by plain role and skills, stats behind a toggle
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local eq = ctx.eq
	local check = ctx.check
	local test = ctx.test
	local function identity(value: any): any
		return value
	end
	local kits = ctx.loadModule(ctx.SHARED .. "ClassKits.luau")
	local profile = ctx.loadModule(
		ctx.SHARED .. "ClassProfile.luau",
		{ script = { Parent = { ClassKits = kits } }, require = identity }
	)
	local shared: any = { Config = { Hub = { LayoutV2 = true } }, ClassProfile = profile, ClassKits = kits }
	function shared:WaitForChild(name: string)
		return self[name]
	end
	shared.Shared = shared
	local path = ctx.GAME .. "/shared/src/client/ClassPickPanel.luau"
	local panel = ctx.loadModule(path, {
		game = {
			GetService = function()
				return shared
			end,
		},
		require = identity,
	})
	local src = ctx.fs.readFile(path)

	-- a stand-in player with attributes
	local function player(): any
		local attrs: { [string]: any } = {}
		return {
			GetAttribute = function(_, name: string)
				return attrs[name]
			end,
			SetAttribute = function(_, name: string, value: any)
				attrs[name] = value
			end,
		}
	end

	test("OT-488 every class has a plain role and its base, stats hidden by default", function()
		for _, id in kits.Ids do
			local plain = panel.explain(id, false)
			local lines = string.split(plain, "\n")
			eq(#lines, 2, `{id}: role and base only`)
			check(#lines[1] >= 20 and #lines[1] <= 80, `{id}: a plain role line`)
			check(string.find(lines[1], "per level", 1, true) == nil, `{id}: no stats in the role`)
			check(string.sub(lines[2], 1, 6) == "Base: " and #lines[2] > 6, `{id}: names its base`)
			local advanced = string.split(panel.explain(id, true), "\n")
			eq(#advanced, 3, `{id}: stats added when shown`)
			eq(advanced[1], lines[1], `{id}: the role stays first`)
			check(string.find(advanced[2], "per level", 1, true) ~= nil, `{id}: the stat summary`)
			eq(advanced[3], lines[2], `{id}: the base stays last`)
		end
	end)

	test("OT-488 the stats toggle starts off and is remembered on the player", function()
		local me = player()
		eq(panel.statsShown(me), false, "hidden by default")
		eq(panel.toggleLabel(false), "Stats: Off", "off label")
		me:SetAttribute(panel.StatsAttribute, true)
		eq(panel.statsShown(me), true, "remembered once on")
		eq(panel.toggleLabel(true), "Stats: On", "on label")
		eq(panel.statsShown(me), true, "still on at the next open")
		me:SetAttribute(panel.StatsAttribute, "yes")
		eq(panel.statsShown(me), false, "a malformed value shows no stats")
		eq(panel.statsShown(nil), false, "no player shows no stats")
		-- wiring: the panel reads and flips the attribute, and the explanation uses it
		check(
			string.find(src, "me:SetAttribute(Panel.StatsAttribute, not Panel.statsShown(me))", 1, true) ~= nil,
			"the toggle flips the remembered value"
		)
		check(string.find(src, "Panel.explain(choice, Panel.statsShown(me))", 1, true) ~= nil, "explain reads it")
	end)

	test("OT-488 skill preview fallback: glyph, name, cooldown and description for every skill", function()
		local glyphs: { [string]: boolean } = {}
		for _, id in kits.Ids do
			local kit = kits.forClass(id)
			check(#kit.skills >= 1 and #kit.skills <= 3, `{id}: up to three skills to inspect`)
			for _, skill in kit.skills do
				local text = panel.skillPreview(skill)
				local head, body = table.unpack(string.split(text, "\n"))
				check(string.find(head, skill.name, 1, true) ~= nil, `{skill.id}: name`)
				check(
					string.find(head, `Cooldown {math.floor(skill.cooldown)} s`, 1, true) ~= nil,
					`{skill.id}: cooldown`
				)
				eq(body, skill.description, `{skill.id}: description`)
				local glyph = panel.skillGlyph(skill)
				check(glyph ~= "◆", `{skill.id}: a glyph for its effect`)
				glyphs[skill.effect.kind] = true
			end
		end
		for _, kind in { "strike", "heal", "stamina", "decoy" } do
			check(glyphs[kind], `an effect glyph for {kind}`)
		end
		eq(panel.skillPreview(nil), "", "no skill, no text")
		eq(panel.skillGlyph({}), "◆", "an unknown effect gets the plain glyph")
		eq(
			panel.skillPreview({ name = "Test", description = "Does a thing.", cooldown = -3 }),
			"◆  Test   ·   Cooldown 0 s\nDoes a thing.",
			"a bad cooldown shows 0"
		)
	end)

	test("OT-488 phone taps, Xbox focus and PC hover inspect a skill; no asset ids added", function()
		check(string.find(src, "b.SelectionGained:Connect(inspect)", 1, true) ~= nil, "focus shows the preview")
		check(string.find(src, "b.MouseEnter:Connect(inspect)", 1, true) ~= nil, "hover shows the preview")
		check(string.find(src, "skillShown = i\n\t\t\trender()", 1, true) ~= nil, "a tap shows the preview")
		check(string.find(src, "rbxassetid", 1, true) == nil, "no asset ids")
		check(string.find(src, "Image", 1, true) == nil, "no images: the fallback is text and glyphs")
		-- the existing card rows are unchanged
		local seen = 0
		for i = 1, 5 do
			seen += #panel.rows(i)
		end
		eq(seen, #kits.Ids, "every launch class still has one card")
	end)
end

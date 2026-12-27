--!strict
-- OT-319: sound portrayal data. The new clips are committed under games/extract/art/sfx but are
-- not uploaded yet, so the new keys stay id = nil and no live cue points at them. Every event
-- keeps its current working sound until the lead uploads the clips and wires the new keys.
return function(ctx: any)
	local function mob(id: string)
		return ctx.loadModule(ctx.SHARED .. "Mobs/" .. id .. ".luau").sounds
	end

	local NEW_KEYS: { [string]: string } = {
		shade_swipe = "killer",
		mob_coyote_idle = "mob",
		mob_husk_idle = "mob",
		mob_canid_hurt = "mob",
		mob_canid_death = "mob",
		mob_humanoid_hurt = "mob",
		mob_humanoid_death = "mob",
		mob_pest_hurt = "mob",
		mob_pest_death = "mob",
		mob_plant_hurt = "mob",
		mob_plant_death = "mob",
		mob_wisp_hurt = "mob",
		mob_wisp_death = "mob",
	}

	ctx.test("OT-319 new sound keys exist with playback metadata and wait for upload", function()
		for key, category in NEW_KEYS do
			local sound = assert(ctx.Sounds[key], key)
			ctx.eq(sound.category, category, key .. " category")
			ctx.check(type(sound.volume) == "number" and sound.volume > 0 and sound.volume <= 1, key .. " volume")
			ctx.check(type(sound.use) == "string" and string.find(sound.use, "%S") ~= nil, key .. " use")
			ctx.check(sound.id == nil or type(sound.id) == "number", key .. " id is nil or an uploaded id")
		end
	end)

	ctx.test("OT-319 existing working sounds keep their uploaded ids", function()
		ctx.eq(ctx.Sounds.pickup.id, 9113260699, "pickup keeps its uploaded sound")
		ctx.eq(ctx.Sounds.extract_beep.id, 9117060548, "extract_beep keeps its uploaded sound")
		ctx.eq(ctx.Sounds.clown_laugh.id, 9116239118, "clown_laugh keeps its uploaded sound")
		ctx.eq(ctx.Sounds.doll_music_box.id, 9117044359, "doll_music_box keeps its uploaded sound")
	end)

	ctx.test("OT-319 no live cue points at a sound that is still silent", function()
		local function audible(key: any, label: string)
			if key == nil then
				return
			end
			local sound = assert(ctx.Sounds[key], label .. " names a known sound")
			ctx.check(sound.id ~= nil, label .. " uses " .. tostring(key) .. ", which has no uploaded id yet")
		end
		audible(ctx.archetypes.shade.sounds.attack, "shade attack")
		for _, id in { "dust_coyote", "prospector_husk", "hollowed", "glimmer", "gremlin", "thornling" } do
			for slot, key in mob(id) do
				audible(key, id .. "." .. slot)
			end
		end
	end)

	ctx.test("OT-319 movement portrayal: floating Glimmer has no step, Hollowed uses heavy boots", function()
		ctx.eq(mob("glimmer").step, nil, "floating Glimmer")
		ctx.eq(mob("hollowed").step, "mob_step_heavy", "Hollowed boots")
		ctx.check(ctx.Sounds.mob_step_heavy.id ~= nil, "heavy step is uploaded")
	end)
end

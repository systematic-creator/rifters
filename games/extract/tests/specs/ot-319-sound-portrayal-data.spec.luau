--!strict
return function(ctx: any)
	local function mob(id: string)
		return ctx.loadModule(ctx.SHARED .. "Mobs/" .. id .. ".luau").sounds
	end

	ctx.test("Sound cues match attacks, movement and idle behavior", function()
		ctx.eq(ctx.archetypes.shade.sounds.attack, "shade_swipe", "unarmed Shade")
		ctx.eq(mob("glimmer").step, nil, "floating Glimmer")
		ctx.eq(mob("hollowed").step, "mob_step_heavy", "Hollowed boots")
		ctx.eq(mob("dust_coyote").idle, "mob_coyote_idle", "quiet coyote")
		ctx.eq(mob("dust_coyote").alert, "mob_coyote_yip", "alert yips")
		ctx.eq(mob("prospector_husk").idle, "mob_husk_idle", "quiet husk")
	end)

	ctx.test("Family reactions and event cues have playback metadata", function()
		local function verify(key: string, category: string)
			local sound = assert(ctx.Sounds[key], key)
			ctx.eq(sound.category, category, key)
			ctx.check(type(sound.volume) == "number" and sound.volume > 0 and sound.volume <= 1, key .. " volume")
			ctx.check(type(sound.use) == "string" and string.find(sound.use, "%S") ~= nil, key .. " use")
		end
		for id, family in
			{
				dust_coyote = "canid",
				prospector_husk = "humanoid",
				hollowed = "humanoid",
				glimmer = "wisp",
				gremlin = "pest",
				thornling = "plant",
			}
		do
			local sounds = mob(id)
			for _, event in { "hurt", "death" } do
				local key = `mob_{family}_{event}`
				ctx.eq(sounds[event], key, `{id}.{event}`)
				verify(key, "mob")
			end
		end
		verify("mob_coyote_idle", "mob")
		verify("mob_husk_idle", "mob")
		verify("shade_swipe", "killer")
		verify("clown_laugh", "killer")
		verify("doll_music_box", "killer")
		verify("pickup", "ui")
		verify("extract_beep", "ui")
	end)
end

--!strict
return function(ctx: any)
	local function source(name: string): string
		return ctx.fs.readFile(ctx.GAME .. "/shared/src/server/" .. name .. ".luau")
	end
	local function contains(src: string, call: string)
		ctx.check(string.find(src, call, 1, true), call)
	end
	local function uploaded(key: string)
		ctx.check(ctx.Sounds[key] and ctx.Sounds[key].id ~= nil, key)
	end
	ctx.test("melee uses equipped weapon sounds and distinct mob impacts", function()
		local melee = source("Melee")
		local selector = assert(melee:match("local function weaponSounds.-\nend"))
		local sounds = ctx.luau.load(selector .. "\nreturn weaponSounds")()
		local function family(id: string, swing: string, hit: string)
			local a, b = sounds(id)
			ctx.eq(a, swing, id)
			ctx.eq(b, hit, id)
		end
		family("machete", "cleaver_swing", "weapon_hit")
		family("nail_bat", "weapon_swing", "mallet_hit")
		family("ritual_dagger", "scissors_snip", "weapon_hit")
		family("road_hook", "hook_swing", "weapon_hit")
		for id in ctx.Weapons do
			local swing, hit = sounds(id)
			uploaded(swing)
			uploaded(hit)
		end
		contains(melee, "local swingSound, hitSound = weaponSounds(itemId)")
		contains(melee, "SoundFx.play(swingSound, root)")
		contains(melee, 'SoundFx.play(if killer then hitSound else "mob_hit", target.root)')
		uploaded("mob_hit")
	end)
	ctx.test("revive and Shade light cues are positional and uploaded", function()
		local ai = source("KillerAI")
		local revived = assert(ai:match('if lifeEvent == "revived" then.-emit%("revived"'))
		contains(revived, "SoundFx.play(k.sounds.chase, root)")
		for _, k in ctx.archetypes do
			if k.sounds then
				uploaded(k.sounds.chase)
			end
		end
		-- Bosses with sounds = nil (Wind-Up Mayor, Jack-in-the-Box) fall back to the uploaded stinger.
		local fallback = assert(revived:match("else(.-)end"), "revive fallback branch")
		contains(fallback, 'SoundFx.play("chase_stinger", root)')
		local silent = 0
		for _, k in ctx.archetypes do
			if not (k.sounds and k.sounds.chase) then
				silent += 1
			end
		end
		ctx.check(silent > 0, "a boss without its own chase sound exists")
		uploaded("chase_stinger")
		contains(ai, 'SoundFx.play("shade_flicker", root)')
		uploaded("shade_flicker")
	end)
	ctx.test("killer door pushes slam and sprung traps snap at the trap", function()
		local doors = source("Doors")
		contains(doors, 'setDoor(d, true, "door_slam")')
		contains(doors, 'setDoor(d, not d.isOpen, "door_creak")')
		contains(doors, "SoundFx.play(sound, d.part)")
		local traps = source("KillerAbilities/traps")
		contains(assert(traps:match("t.spent = true.-remove%(t%)")), 'ctx.playSoundAt("trap_snap", t.pos)')
		local ai = source("KillerAI")
		contains(ai, "emitter.WorldPosition = pos")
		contains(ai, "SoundFx.play(name, emitter)")
		for _, key in { "door_slam", "door_creak", "trap_snap", "trap_arm" } do
			uploaded(key)
		end
	end)
end

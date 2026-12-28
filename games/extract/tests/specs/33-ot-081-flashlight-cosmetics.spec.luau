-- Tests: OT-081 flashlight cosmetics
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Cosmetics = _ExtractTestCtx.Cosmetics
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local WeaponAffix = _ExtractTestCtx.WeaponAffix
	local Weapons = _ExtractTestCtx.Weapons
	local affixConfig = _ExtractTestCtx.affixConfig
	local builtRoots = _ExtractTestCtx.builtRoots
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local killerCtx = _ExtractTestCtx.killerCtx
	local killerIds = _ExtractTestCtx.killerIds
	local knockoutConfig = _ExtractTestCtx.knockoutConfig
	local koEvent = _ExtractTestCtx.koEvent
	local loadKillerLoot = _ExtractTestCtx.loadKillerLoot
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local seeded = _ExtractTestCtx.seeded
	local test = _ExtractTestCtx.test

	-- OT-081: wearer-only, authenticated flashlight cosmetics ------------------------------
	do
		local rules = loadModule(SHARED .. "FlashlightRules.luau")
		local serverPath = GAME .. "/shared/src/server/"
		local clientPath = GAME .. "/shared/src/client/"
		local function color(rgb: { number })
			return roblox.Color3.fromRGB(table.unpack(rgb))
		end

		test("OT-081: only an equipped, owned beam can override the default color", function()
			local stock = color(Cosmetics.defaultBeam)
			eq(stock, roblox.Color3.fromRGB(255, 244, 205), "default RGB")
			for _, row in
				{
					{},
					{ "beam_amber", {} },
					{ "beam_amber", { beam_amber = 1 } },
					{ "unknown_beam", { unknown_beam = true } },
				}
			do
				local rgb, changed = rules.tintOf(row[1], row[2], Cosmetics)
				eq(color(rgb), stock, "invalid, unowned or absent selection")
				eq(changed, false, "default means clear the server attribute")
			end
			for _, tint in Cosmetics.List do
				local rgb, changed = rules.tintOf(tint.id, { [tint.id] = true }, Cosmetics)
				eq(color(rgb), color(tint.color), tint.id .. " exact RGB")
				eq(changed, true, "publish the selected color")
				check(math.max(table.unpack(rgb)) >= 200, tint.id .. " retains a bright channel")
			end
		end)

		test("OT-081: all seven tints leave SpotLight range, brightness and behavior unchanged", function()
			local spot
			local head = {
				IsA = function(_, name)
					return name == "BasePart"
				end,
				FindFirstChild = function()
					return spot
				end,
			}
			local avatar = {
				WaitForChild = function()
					return head
				end,
				FindFirstChild = function()
					return head
				end,
			}
			local attrs = {}
			local wearer = {
				Character = avatar,
				GetAttribute = function(_, key)
					return attrs[key]
				end,
				SetAttribute = function(_, key, value)
					attrs[key] = value
				end,
			}
			local sharedFolder = {
				WaitForChild = function(_, name)
					return name
				end,
			}
			local flashlight = loadModule(serverPath .. "Flashlight.luau", {
				game = {
					GetService = function()
						return {
							WaitForChild = function()
								return sharedFolder
							end,
						}
					end,
				},
				require = function(name)
					return if name == "Config" then Config elseif name == "Cosmetics" then Cosmetics else error(name)
				end,
				Instance = {
					new = function(class)
						spot = {
							IsA = function(_, name)
								return name == class
							end,
						}
						return spot
					end,
				},
				Enum = roblox.Enum,
				Color3 = roblox.Color3,
			})
			local function checkSpot(rgb)
				flashlight.setup(wearer, avatar)
				eq(spot.Color, color(rgb), "rendered color")
				eq(spot.Angle, 55, "angle unchanged")
				eq(spot.Range, 60, "range unchanged")
				eq(spot.Brightness, 3, "brightness unchanged")
				eq(spot.Shadows, true, "shadows unchanged")
				eq(spot.Enabled, false, "light starts off")
				eq(spot.Face, roblox.Enum.NormalId.Front, "orientation unchanged")
			end
			checkSpot(Cosmetics.defaultBeam)
			for _, tint in Cosmetics.List do
				attrs.BeamTint = color(tint.color)
				checkSpot(tint.color)
			end
			flashlight.set(wearer, true)
			eq(attrs.FlashlightOn, true, "normal toggle works with a tint")
			attrs.Battery = 0
			flashlight.set(wearer, true)
			eq(attrs.FlashlightOn, false, "tint does not bypass the empty battery")
		end)

		test("OT-081: low-graphics beam refreshes on replicated color and restores ambient when off", function()
			local rgbType = roblox.Color3
			local dark = rgbType.fromRGB(5, 7, 8)
			local lighting = { Ambient = dark, OutdoorAmbient = dark }
			local attrs = { FlashlightOn = true }
			local signals = {}
			local avatarHead = {
				IsA = function(_, kind)
					return kind == "BasePart"
				end,
			}
			local viewer = {
				Character = {
					FindFirstChild = function()
						return avatarHead
					end,
				},
				GetAttribute = function(_, key)
					return attrs[key]
				end,
				GetAttributeChangedSignal = function(_, key)
					return {
						Connect = function(_, handler)
							signals[key] = handler
						end,
					}
				end,
				CharacterAdded = { Connect = function() end },
			}
			local beam
			local sharedFolder = {
				WaitForChild = function(_, name)
					return name
				end,
			}
			local services = {
				Lighting = lighting,
				Players = { LocalPlayer = viewer },
				ReplicatedStorage = {
					WaitForChild = function()
						return sharedFolder
					end,
				},
			}
			local fx = loadModule(clientPath .. "FlashlightFx.luau", {
				game = {
					GetService = function(_, name)
						return assert(services[name], name)
					end,
				},
				script = { Parent = { Device = "Device" } },
				require = function(name)
					if name == "Device" then
						return {
							isTouch = function()
								return true
							end,
							onChange = function() end,
						}
					end
					return if name == "Cosmetics"
						then Cosmetics
						elseif name == "FlashlightRules" then rules
						else error(name)
				end,
				Instance = {
					new = function(class)
						local fxInstance = { Destroy = function() end }
						if class == "Beam" then
							beam = fxInstance
						end
						return fxInstance
					end,
				},
				Color3 = rgbType,
				CFrame = roblox.CFrame,
				ColorSequence = roblox.ColorSequence,
				NumberSequence = roblox.NumberSequence,
			})
			fx.start()
			eq(beam.Color.Keypoints[1].Value, color(Cosmetics.defaultBeam), "default client color")
			local ambient = lighting.Ambient
			local tint = color(Cosmetics.get("beam_magenta").color)
			attrs.BeamTint = tint
			signals.BeamTint()
			eq(beam.Color.Keypoints[1].Value, tint, "late tint updates the same flashlight")
			eq(beam.Width0, rules.Beam.startWidth, "beam width unchanged")
			eq(beam.Width1, rules.Beam.endWidth, "beam spread unchanged")
			check(lighting.Ambient.R > ambient.R and lighting.Ambient.G < ambient.G, "ambient shifts toward tint")
			local total = lighting.Ambient.R + lighting.Ambient.G + lighting.Ambient.B
			check(math.abs(total - (ambient.R + ambient.G + ambient.B)) < 0.00001, "same total ambient lift")
			attrs.FlashlightOn = false
			signals.FlashlightOn()
			eq(lighting.Ambient, dark, "ambient restored")
			eq(lighting.OutdoorAmbient, dark, "outdoor ambient restored")
		end)

		test("OT-081: raid profile publishes tint before spawn and does not alter sensing or battery drain", function()
			local raid = fs.readFile(serverPath .. "RaidManager.luau")
			local loaded = assert(string.find(raid, "ProfileStore.onLoaded(", 1, true))
			local publish = assert(string.find(raid, 'player:SetAttribute("BeamTint"', loaded, true))
			local spawn = assert(string.find(raid, "spawnCharacter(player)", publish, true))
			check(loaded < publish and publish < spawn, "tint published from the loaded raid profile before spawning")
			check(
				string.find(raid, "if equipped then Color3.fromRGB(table.unpack(rgb)) else nil", 1, true) ~= nil,
				"clear on default"
			)
			check(
				string.find(raid, "isLit = Flashlight.isOn", 1, true) ~= nil,
				"killer sense still reads only the on/off state"
			)
			check(string.find(raid, "Flashlight.startDrain(alivePlayers)", 1, true) ~= nil, "battery drain unchanged")
			local flashlight = fs.readFile(serverPath .. "Flashlight.luau")
			local drain = assert(string.match(flashlight, "function Flashlight.startDrain.-return Flashlight"))
			check(not string.find(drain, "BeamTint", 1, true), "no tint in battery logic")
			check(
				string.find(drain, 'player:SetAttribute("Battery", math.max(0, left))', 1, true) ~= nil,
				"normal battery decrement"
			)
			check(string.find(drain, "Flashlight.set(player, false)", 1, true) ~= nil, "normal shutoff")
		end)
	end

	test("final loot: a weapon (Ritual Dagger) drops as a killer instance roll, other items stay plain", function()
		-- the epic list of the horror tables holds the Ritual Dagger: high rolls pick the last
		-- epic, low ones the first, so walk the whole list with one fixed roll per item
		local t = LootTables.killer_slasher_town
		local daggerAt = table.find(t.epic, "ritual_dagger")
		check(daggerAt ~= nil, "the dagger is a horror epic")
		local n = #t.epic
		-- first draw: 0.9 skips the legendary chance; second picks index daggerAt
		local KillerLoot, pickups = loadKillerLoot({ 0.9, (daggerAt - 0.5) / n })
		local ctx = killerCtx("slasher_town", { 11 })
		ctx.lootLevel = 6
		KillerLoot.beginRaid()
		KillerLoot.onLifeEvent(
			koEvent({ kind = "finished", totalDamageByUserId = { [11] = 900 }, damageByUserId = {} }),
			ctx
		)
		eq(#pickups, 1, "one pickup")
		eq(pickups[1].itemId, "ritual_dagger", "the top damager rolled the dagger")
		eq(pickups[1].source, "killer", "rolled as a killer weapon")
		eq(pickups[1].mapId, "slasher_town", "for this map")
		eq(pickups[1].lootLevel, 6, "at the manifest loot level")
		eq(pickups[1].opts.ownerUserId, 11, "still reserved for the recipient")
		eq(pickups[1].opts.lifetime, knockoutConfig.PickupLifetime, "still 60 s")
		-- a non-weapon epic stays a plain pickup
		local KL2, pickups2 = loadKillerLoot({ 0.9, 0.0 })
		local ctx2 = killerCtx("slasher_town", { 11 })
		KL2.beginRaid()
		KL2.onLifeEvent(koEvent({ kind = "finished", totalDamageByUserId = { [11] = 900 }, damageByUserId = {} }), ctx2)
		eq(pickups2[1].itemId, t.epic[1], "the first epic")
		check(Weapons[t.epic[1]] == nil, "which is not a weapon")
		eq(pickups2[1].source, nil, "a plain pickup")
		-- the real roll with those arguments: a killer dagger at loot level 6 is level 16-26
		for seed = 1, 50 do
			local dagger = WeaponAffix.rollWeapon(
				"ritual_dagger",
				"killer",
				"slasher_town",
				6,
				seeded(seed),
				affixConfig,
				ItemDb,
				Weapons
			)
			check(dagger.level >= 16 and dagger.level <= 26, `seed {seed}: level {dagger.level}`)
		end
	end)

	test("OT-051: Gremlin and Hollowed data validate with bounded mob loot", function()
		local Schema = loadModule(SHARED .. "MobSchema.luau")
		local gremlin = loadModule(SHARED .. "Mobs/gremlin.luau")
		local hollowed = loadModule(SHARED .. "Mobs/hollowed.luau")
		for _, mob in { gremlin, hollowed } do
			local ok, problems = Schema.validate(mob, ItemDb, Sounds, Weapons, Config, Schema.BehaviorTypes)
			check(ok, table.concat(problems, "; "))
		end
		eq(gremlin.pack.min, 3, "gremlin pack minimum")
		eq(gremlin.pack.max, 5, "gremlin pack maximum")
		eq(hollowed.senses.aggroLit, 33, "hollowed notices a lit flashlight farther away")
		local function expected(mob)
			local total, value = 0, 0
			for _, row in mob.loot.table.entries do
				local item = ItemDb.get(row.item)
				total += row.weight
				value += row.weight * item.value * ((row.min or 1) + (row.max or row.min or 1)) / 2
			end
			return value / total * (mob.loot.table.rolls or 1)
		end
		check(expected(gremlin) < Config.Mobs.MaxExpectedDropValue, "gremlin expected drop value")
		check(expected(hollowed) < Config.Mobs.MaxExpectedDropValue, "hollowed expected drop value")
		local rare = 0
		for _, row in hollowed.loot.table.entries do
			if ItemDb.get(row.item).rarity == "rare" then
				rare += row.weight
			end
		end
		-- The shared mob-loot test on main allows no rare drop; the listed 1% antique_locket waits for a lead rule change.
		eq(rare, 0, "hollowed has no rare loot under the shared mob-loot rule")
	end)

	test("OT-051: Slasher Town manifest, mob-only item and marker envelopes", function()
		local manifest = loadModule(GAME .. "/places/maps/slasher_town/src/map/Manifest.luau")
		local ok, problems = ManifestSchema.validate(
			manifest,
			ItemDb,
			LootTables,
			LightingPresets,
			killerIds,
			Sounds,
			{ "gremlin", "hollowed", "thornling", "glimmer" } -- OT-334: Forest Cabin's mobs join the pool
		)
		check(ok, table.concat(problems, "; "))
		eq(ItemDb.get("gnawed_button").rarity, "common", "new button rarity")
		local worldTables = table.clone(LootTables)
		for name, table_ in manifest.lootTableOverrides or {} do
			worldTables[name] = table_
		end
		for _, table_ in worldTables do
			for _, row in table_.entries do
				check(row.item ~= "gnawed_button", "gnawed button is mob-only loot")
			end
		end
		local root = builtRoots.slasher_town
		local raidSpawns = {}
		local gremlins, hollowed = 0, 0
		for _, markerPart in root:GetDescendants() do
			if markerPart:IsA("BasePart") and markerPart:HasTag("EX_RaidSpawn") then
				table.insert(raidSpawns, markerPart.CFrame.Position)
			end
		end
		for _, markerPart in root:GetDescendants() do
			if markerPart:IsA("BasePart") and markerPart:HasTag("EX_MobSpawn") then
				local mob = markerPart:GetAttribute("Mob")
				local radius = markerPart:GetAttribute("Radius")
				check(
					(mob == "gremlin" or mob == "hollowed" or mob == "thornling" or mob == "glimmer")
						and radius >= 10
						and radius <= 60,
					"valid mob marker"
				)
				for _, spawn in raidSpawns do
					check((markerPart.CFrame.Position - spawn).Magnitude >= 40, "mob marker away from raid spawn")
				end
				if mob == "gremlin" then
					gremlins += 1
				elseif mob == "hollowed" then
					hollowed += 1
				end
			end
		end
		check(gremlins >= 6 and gremlins <= 8, "six to eight gremlin markers")
		check(hollowed >= 6 and hollowed <= 8, "six to eight hollowed markers")
	end)

	test("OT-052: Thornling and Glimmer data validate with bounded loot and drain", function()
		local Schema = loadModule(SHARED .. "MobSchema.luau")
		local thornling = loadModule(SHARED .. "Mobs/thornling.luau")
		local glimmer = loadModule(SHARED .. "Mobs/glimmer.luau")
		for _, mob in { thornling, glimmer } do
			local ok, problems = Schema.validate(mob, ItemDb, Sounds, Weapons, Config, Schema.BehaviorTypes)
			check(ok, table.concat(problems, "; "))
			local total, value = 0, 0
			for _, row in mob.loot.table.entries do
				local item = ItemDb.get(row.item)
				total += row.weight
				value += row.weight * item.value * ((row.min or 1) + (row.max or row.min or 1)) / 2
			end
			check(
				value / total * (mob.loot.table.rolls or 1) < Config.Mobs.MaxExpectedDropValue,
				mob.id .. " expected drop value"
			)
		end
		eq(thornling.behavior.params.triggerRange, 8, "thornling trigger range")
		eq(thornling.behavior.params.retreatDistance, 20, "thornling retreat distance")
		eq(thornling.behavior.params.rearmSeconds, 6, "thornling rearm time")
		eq(glimmer.attacks[1].effect.kind, "drain_battery", "glimmer drains battery")
		check(glimmer.attacks[1].effect.seconds <= 30, "glimmer drain is at most 30 seconds")
		for _, id in { "bramble_knot", "wisp_glass" } do
			local item = ItemDb.get(id)
			check(item ~= nil and item.rarity == "common", id .. " is common")
			check(item.value >= 5 and item.value <= 15, id .. " value band")
			check(item.weight > 0 and item.stack == 10 and item.category == "horror", id .. " item fields")
		end
	end)

	test("OT-052: Forest Cabin manifest and mob markers stay in their envelopes", function()
		local manifest = loadModule(GAME .. "/places/maps/forest_cabin/src/map/Manifest.luau")
		local ok, problems = ManifestSchema.validate(
			manifest,
			ItemDb,
			LootTables,
			LightingPresets,
			killerIds,
			Sounds,
			{ "thornling", "glimmer" }
		)
		check(ok, table.concat(problems, "; "))
		eq(manifest.mobs.cap, 8, "mob cap")
		eq(manifest.mobs.raidTotalCap, 20, "raid total mob cap")
		local root = builtRoots.forest_cabin
		check(root ~= nil, "Forest Cabin was built")
		local raidSpawns = {}
		local byMob = { thornling = 0, glimmer = 0 }
		for _, markerPart in root:GetDescendants() do
			if markerPart:HasTag("EX_RaidSpawn") then
				table.insert(raidSpawns, markerPart.CFrame.Position)
			elseif markerPart:HasTag("EX_MobSpawn") then
				local mob = markerPart:GetAttribute("Mob")
				local radius = markerPart:GetAttribute("Radius")
				check(byMob[mob] ~= nil, "known mob marker")
				byMob[mob] += 1
				check(radius == if mob == "thornling" then 20 else 30, mob .. " marker radius")
				for _, raid in raidSpawns do
					check(
						(markerPart.CFrame.Position - raid).Magnitude >= 40,
						mob .. " marker is 40 studs from raid spawn"
					)
				end
			end
		end
		check(byMob.thornling >= 4 and byMob.thornling <= 6, "4-6 Thornling markers")
		check(byMob.glimmer >= 3 and byMob.glimmer <= 4, "3-4 Glimmer markers")
	end)
end

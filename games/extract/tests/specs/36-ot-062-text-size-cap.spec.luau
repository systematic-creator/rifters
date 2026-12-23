-- Tests: OT-062 text size cap
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local Inventory = _ExtractTestCtx.Inventory
	local ItemDb = _ExtractTestCtx.ItemDb
	local LightingPresets = _ExtractTestCtx.LightingPresets
	local LootTables = _ExtractTestCtx.LootTables
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local UiTheme = _ExtractTestCtx.UiTheme
	local V = _ExtractTestCtx.V
	local Weapons = _ExtractTestCtx.Weapons
	local Weighted = _ExtractTestCtx.Weighted
	local buildEnv = _ExtractTestCtx.buildEnv
	local builtRoots = _ExtractTestCtx.builtRoots
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local killerIds = _ExtractTestCtx.killerIds
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local scan = _ExtractTestCtx.scan
	local test = _ExtractTestCtx.test

	-- OT-062 acceptance: text that scales always has a size cap ---------------------------------
	-- Finds every TextLabel / TextButton / TextBox a client file creates (Ui.make or
	-- Instance.new) with TextScaled on, and reports the ones that get no UITextSizeConstraint
	-- (Ui.constrain, Ui.minText or a constraint parented to it). Ui.luau is the one place that
	-- builds constrained labels and buttons, so it is not scanned.
	local function unconstrainedText(src: string): { string }
		local bad = {}
		local lines = string.split(src, "\n")
		local function constrained(var: string): boolean
			local v = string.gsub(var, "%p", "%%%0")
			return string.find(src, "Ui%.constrain%(%s*" .. v .. "%s*[,%)]") ~= nil
				or string.find(src, "Ui%.minText%(%s*" .. v .. "%s*[,%)]") ~= nil
				or string.find(src, '"UITextSizeConstraint",%s*{[^}]-Parent%s*=%s*' .. v .. "[%s,}]") ~= nil
				or (
					string.find(src, 'Instance%.new%("UITextSizeConstraint"%)') ~= nil
					and string.find(src, "%.Parent%s*=%s*" .. v .. "%s*\n") ~= nil
				)
		end
		for i, line in lines do
			local class = string.match(line, 'Ui%.make%("(Text%a+)"')
				or string.match(line, 'Instance%.new%("(Text%a+)"%)')
			if class == "TextLabel" or class == "TextButton" or class == "TextBox" then
				local var = string.match(line, "^%s*local%s+([%w_]+)[^=]*=") or string.match(line, "^%s*([%w_]+)%s*=")
				-- TextScaled in the Ui.make props (up to the closing `})`), or set on the variable later
				local scaled = false
				if string.find(line, "Ui.make(", 1, true) then
					local indent = string.match(line, "^(%s*)") or ""
					for j = i + 1, #lines do
						if string.match(lines[j], "^" .. indent .. "}") then
							break
						end
						if string.find(lines[j], "TextScaled%s*=%s*true") then
							scaled = true
						end
					end
				end
				if var then
					local v = string.gsub(var, "%p", "%%%0")
					scaled = scaled or string.find(src, "\n%s*" .. v .. "%.TextScaled%s*=%s*true") ~= nil
				end
				if scaled and (not var or not constrained(var)) then
					table.insert(bad, `line {i}: {class} {var or "(inline)"}`)
				end
			end
		end
		return bad
	end

	test("OT-062: no client file creates a TextScaled label or button without a size cap", function()
		-- the scanner itself: a bare scaled label fails, a constrained one passes
		local bare = 'local t = Ui.make("TextLabel", {\n\tText = "x",\n\tTextScaled = true,\n})\n'
		eq(#unconstrainedText(bare), 1, "a scaled label without a constraint is reported")
		eq(#unconstrainedText(bare .. "Ui.constrain(t, UiTheme.Type.Body)\n"), 0, "Ui.constrain counts")
		local raw = 'local l = Instance.new("TextButton")\nl.TextScaled = true\n'
		eq(#unconstrainedText(raw), 1, "Instance.new plus TextScaled is reported")
		local capped = raw .. 'local c = Instance.new("UITextSizeConstraint")\nc.MaxTextSize = 20\nc.Parent = l\n'
		eq(#unconstrainedText(capped), 0, "a constraint parented to it counts")
		eq(#unconstrainedText('local u = Ui.make("TextLabel", { TextScaled = false })\n'), 0, "unscaled text is fine")

		local files: { string } = {}
		scan(GAME .. "/shared/src/client", files)
		for _, place in { "hub", "maps/slasher_town", "maps/forest_cabin", "maps/dust_creek" } do
			local dir = `{GAME}/places/{place}/src/client`
			if fs.isDir(dir) then
				scan(dir, files)
			end
		end
		check(#files >= 10, "found the client files")
		local problems = {}
		for _, path in files do
			if string.sub(path, -8) ~= "/Ui.luau" then
				for _, problem in unconstrainedText(fs.readFile(path)) do
					table.insert(problems, `{path} {problem}`)
				end
			end
		end
		check(#problems == 0, "unconstrained TextScaled text:\n" .. table.concat(problems, "\n"))
	end)

	test("OT-062: HubHud, Guide, SettingsPanel and FactionPanel use theme colours only", function()
		for _, file in { "HubHud", "Guide", "SettingsPanel", "FactionPanel" } do
			local src = fs.readFile(`{GAME}/shared/src/client/{file}.luau`)
			for _, literal in { "Color3.fromRGB", "Color3.new", "Color3.fromHex", "Color3.fromHSV", "BrickColor.new" } do
				check(not string.find(src, literal, 1, true), `{file} uses {literal}; take the colour from Ui.Colors`)
			end
		end
	end)

	test("OT-062: theme components and the icon-first tab, chip and toggle helpers", function()
		local c = UiTheme.Components
		eq(c.Tab, UiTheme.Touch, "tabs are a full touch target")
		eq(c.TabIcon, 28, "tab glyph (ui-style section 4)")
		eq(c.ChipIcon, 16, "chip glyph")
		eq(c.ToggleKnob, 22, "toggle knob")
		eq(c.ToggleGlyph, 18, "toggle glyph")
		check(c.TabCaption >= 12, "room for an 11 px caption")
		local ui = fs.readFile(GAME .. "/shared/src/client/Ui.luau")
		check(
			string.find(ui, 'Strings.get(if value then "settings.on" else "settings.off")', 1, true),
			"toggle text is localized"
		)
		check(not string.find(ui, '"ON"', 1, true) and not string.find(ui, '"OFF"', 1, true), "no hard-coded ON/OFF")
		check(string.find(ui, 'Ui.icon(knob, "toggle_on"', 1, true), "the knob shows the toggle_on glyph")
		check(string.find(ui, "UiIcons.imageFor(name)", 1, true), "icons come from UiIcons (nil falls back to text)")
		local UiIcons = loadModule(SHARED .. "UiIcons.luau")
		for _, name in
			{
				"tab_stash",
				"tab_trader",
				"tab_shop",
				"tab_factions",
				"coin",
				"level",
				"leave",
				"close",
				"toggle_on",
				"toggle_off",
				"pack",
			}
		do
			check(UiIcons.icons[name] ~= nil, name .. " is a UiIcons entry")
		end
		local hud = fs.readFile(GAME .. "/shared/src/client/HubHud.luau")
		check(string.find(hud, '"tab_" .. name', 1, true), "hub tabs use the tab_* glyphs")
		check(
			string.find(hud, "OfferGrid", 1, true) and string.find(hud, "UIGridLayout", 1, true),
			"the shop is a grid"
		)
		check(not string.find(hud, "toast.Text", 1, true), "the toast shares the one status line")
		check(string.find(hud, "state.stats.raids", 1, true), "raids are in the Stash header")
		check(not string.find(hud, "`{s.coins}¢{last}`", 1, true), "last raid left the coins chip")
		local faction = fs.readFile(GAME .. "/shared/src/client/FactionPanel.luau")
		check(string.find(faction, "BackgroundTransparency = 1", 1, true), "faction rows are transparent")
		check(string.find(faction, "Ui.divider(", 1, true), "faction rows are separated by dividers")
	end)

	test("Dust Creek mobs: schema, balance, manifest and marker contract", function()
		local Schema = loadModule(SHARED .. "MobSchema.luau")
		local husk = loadModule(SHARED .. "Mobs/prospector_husk.luau")
		local coyote = loadModule(SHARED .. "Mobs/dust_coyote.luau")
		for _, mob in { husk, coyote } do
			local ok, errs = Schema.validate(mob, ItemDb, Sounds, Weapons, Config, Schema.BehaviorTypes)
			check(ok, mob.id .. ": " .. table.concat(errs, "; "))
			local expected = 0
			for _, entry in mob.loot.table.entries do
				local item = ItemDb.get(entry.item)
				local min = entry.min or 1
				local max = entry.max or min
				expected += entry.weight * item.value * (min + max) / 2
			end
			expected = expected / 100 * (mob.loot.table.rolls or 1)
			check(expected <= Config.Mobs.MaxExpectedDropValue, mob.id .. ": expected drop value")
		end
		local charm = ItemDb.get("coyote_charm")
		check(charm ~= nil, "coyote_charm exists")
		eq(charm.rarity, "common", "coyote_charm rarity")
		check(charm.value >= 5 and charm.value <= 15, "coyote_charm value band")
		eq(charm.weight, 0.2, "coyote_charm weight")
		eq(charm.stack, 10, "coyote_charm stack")
		eq(charm.category, "western", "coyote_charm category")
		check(type(charm.description) == "string" and #charm.description > 0, "coyote_charm description")
		eq(husk.behavior.params.postLeash, 40, "Husk post leash")
		eq(coyote.pack.min, 2, "Coyote minimum pack")
		eq(coyote.pack.max, 2, "Coyote maximum pack")
		eq(coyote.behavior.params.circleRadius, 14, "Coyote circle radius")
		eq(coyote.behavior.params.giveUpSeconds, 12, "Coyote give-up time")

		local manifest = loadModule(GAME .. "/places/maps/dust_creek/src/map/Manifest.luau")
		local valid, errs = ManifestSchema.validate(
			manifest,
			ItemDb,
			LootTables,
			LightingPresets,
			killerIds,
			Sounds,
			{ "prospector_husk", "dust_coyote" }
		)
		check(valid, "manifest: " .. table.concat(errs, "; "))
		local ids = {}
		for _, spawn in manifest.mobs.spawns do
			ids[spawn.mob] = true
		end
		check(ids.prospector_husk and ids.dust_coyote, "manifest mob ids")

		local root = builtRoots.dust_creek
		check(root ~= nil, "Dust Creek was built")
		local raidSpawns = {
			V(-198, 0, 112),
			V(-198, 0, -116),
			V(-36, 0, -145),
			V(146, 0, -132),
		}
		local extracts = {
			{ center = V(16, 0, -42), half = V(7, 0, 6) },
			{ center = V(197, 0, -40), half = V(6, 0, 6) },
			{ center = V(196, 0, 124), half = V(5, 0, 7) },
		}
		-- OT-144: Rust Junction (Regions/rust_junction) sits beside Dust Creek. These Dust Creek
		-- checks look only at Dust Creek's own markers and parts, outside that region folder.
		local function inRustJunction(inst: Instance): boolean
			return inst:FindFirstAncestor("rust_junction") ~= nil
		end
		local counts = { prospector_husk = 0, dust_coyote = 0 }
		for _, marker in root:GetDescendants() do
			if marker:IsA("BasePart") and marker:HasTag("EX_MobSpawn") and not inRustJunction(marker) then
				local id = marker:GetAttribute("Mob")
				check(counts[id] ~= nil, "unknown Dust Creek mob marker")
				counts[id] += 1
				local pos = marker.CFrame.Position
				eq(marker:GetAttribute("Radius"), if id == "prospector_husk" then 12 else 35, id .. " radius")
				if id == "dust_coyote" then
					eq(marker:GetAttribute("PackSize"), 2, "Coyote pack size")
				end
				for _, raid in raidSpawns do
					check((pos - raid).Magnitude >= 40, marker.Name .. " is too close to a raid spawn")
				end
				if id == "prospector_husk" then
					for _, extract in extracts do
						local dx = math.max(math.abs(pos.X - extract.center.X) - extract.half.X, 0)
						local dz = math.max(math.abs(pos.Z - extract.center.Z) - extract.half.Z, 0)
						check(math.sqrt(dx * dx + dz * dz) > 40, marker.Name .. " Husk leash reaches an extract")
					end
				end
			end
		end
		check(counts.prospector_husk >= 2 and counts.prospector_husk <= 3, "Husk marker count")
		check(counts.dust_coyote >= 4 and counts.dust_coyote <= 6, "Coyote marker count")
	end)

	test("OT-049 pure mob behaviors cover their main transitions", function()
		local V2 = roblox.Vector3
		local pureEnv = table.clone(buildEnv)
		pureEnv.Vector3 = roblox.Vector3
		local function brain()
			return {
				mob = {
					stats = { walkSpeed = 4, chaseSpeed = 8, fleeSpeed = 16 },
					senses = { leash = 40 },
					behavior = { params = {} },
				},
				targetId = 7,
				lastSeenAt = 0,
				lastSeenPos = V(4, 0, 0),
				carrying = false,
				state = "chase",
			}
		end
		local function intent(state: string)
			return { state = state, moveTo = V2.new(4, 0, 0), speed = 8, faceTo = nil, targetId = 7, attack = nil }
		end
		local percept2 = { now = 1, pos = V2.zero, home = V2.zero, visible = {}, packMates = {} }
		local thief = loadModule(SHARED .. "MobBehaviors/pack_thief.luau", pureEnv)
		local tb = brain()
		tb.mob.behavior.params = { tether = 25 }
		local ti = thief.think(tb, percept2, intent("chase"), tb.mob.behavior.params)
		eq(ti.state, "chase", "pack thief chases before stealing")
		tb.carrying = true
		eq(
			thief.think(tb, percept2, intent("chase"), tb.mob.behavior.params).state,
			"flee",
			"pack thief flees with loot"
		)
		local sham = loadModule(SHARED .. "MobBehaviors/shambler.luau", pureEnv)
		eq(sham.think(brain(), percept2, intent("attack"), {}).state, "attack", "shambler keeps its grab telegraph")
		local amb = loadModule(SHARED .. "MobBehaviors/ambusher.luau", pureEnv)
		local ab = brain()
		ab.mob.behavior.params = { triggerRange = 8, retreatDistance = 20, rearmSeconds = 6 }
		ab.lastSeenPos = V2.new(20, 0, 0)
		eq(
			amb.think(ab, percept2, intent("chase"), ab.mob.behavior.params).state,
			"idle",
			"ambusher stays still outside trigger"
		)
		ab.lastSeenPos = V2.new(4, 0, 0)
		amb.onAttackLanded(ab, percept2, { kind = "bite" }, {})
		eq(
			amb.think(ab, percept2, intent("chase"), ab.mob.behavior.params).state,
			"flee",
			"ambusher retreats after dart"
		)
		local drift = loadModule(SHARED .. "MobBehaviors/drifter.luau", pureEnv)
		local db = brain()
		percept2.visible = { { id = 7, pos = V2.new(4, 0, 0), dist = 4, lit = true } }
		eq(
			drift.think(db, percept2, intent("chase"), { avoidDistance = 10 }).state,
			"wander",
			"drifter avoids bright light"
		)
		local guard = loadModule(SHARED .. "MobBehaviors/guard.luau", pureEnv)
		local gb = brain()
		gb.mob.behavior.params = { postLeash = 6 }
		percept2.pos = V2.new(8, 0, 0)
		eq(guard.think(gb, percept2, intent("chase"), gb.mob.behavior.params).state, "wander", "guard returns to post")
		local circle = loadModule(SHARED .. "MobBehaviors/circler.luau", pureEnv)
		local cb = brain()
		cb.mob.behavior.params = { circleRadius = 14, giveUpSeconds = 12 }
		percept2.pos, percept2.now = V2.zero, 1
		cb.lastSeenAt = 1
		local orbit = circle.think(cb, percept2, intent("chase"), cb.mob.behavior.params)
		eq(orbit.state, "chase", "circler orbits a target")
		percept2.now = 14
		eq(circle.think(cb, percept2, intent("chase"), cb.mob.behavior.params).state, "wander", "circler gives up")
	end)

	test("OT-049 server mob contracts enforce floors, caps, restoration and budgets", function()
		local effects = fs.readFile(GAME .. "/shared/src/server/MobEffects.luau")
		check(
			string.find(effects, "Config.Mobs.PlayerHealthFloor", 1, true) == nil,
			"effects do not bypass damage floor"
		)
		check(string.find(effects, "Inventory.remove", 1, true) ~= nil, "steal removes inventory server-side")
		check(string.find(effects, "AntiCheat.allowTeleport", 1, true) ~= nil, "knockback authorizes server movement")
		check(string.find(effects, "Flashlight.drain", 1, true) ~= nil, "drain uses flashlight server API")
		local steering = fs.readFile(GAME .. "/shared/src/server/MobSteering.luau")
		check(string.find(steering, "PathBudgetPerSecond", 1, true) ~= nil, "shared path budget")
		check(string.find(steering, "PathNearRadius", 1, true) ~= nil, "nearby blocked paths only")
		check(string.find(steering, "lastPathAt", 1, true) ~= nil, "per-mob path cooldown")
		local flashlight = fs.readFile(GAME .. "/shared/src/server/Flashlight.luau")
		check(string.find(flashlight, "function Flashlight.drain", 1, true) ~= nil, "flashlight drain exists")
		local runtime = fs.readFile(GAME .. "/shared/src/server/MobRuntime.luau")
		check(string.find(runtime, "function MobRuntime.attack", 1, true) ~= nil, "runtime attack hook")
		check(string.find(runtime, "MaxAttackersPerTarget", 1, true) ~= nil, "runtime attacker cap")
	end)

	test("OT-049 runtime: windup tell, real-distance hit, knockback away, attacker cap and steal", function()
		local v = roblox.Vector3
		local pureEnv = table.clone(buildEnv)
		pureEnv.script = { Parent = { Weighted = "Weighted" } }
		pureEnv.require = function()
			return Weighted
		end
		local MobRules = loadModule(SHARED .. "MobRules.luau", pureEnv)
		local behaviors = {}
		for _, id in { "pack_thief", "shambler", "ambusher", "drifter", "guard", "circler" } do
			behaviors["MobBehaviors/" .. id] = loadModule(SHARED .. "MobBehaviors/" .. id .. ".luau", buildEnv)
		end
		local log = { damage = {}, moved = {}, teleports = 0, slows = {}, noise = {}, drains = {} }
		local died: { [any]: () -> () } = {}
		local function makePlayer(userId: number, pos: any)
			local root = roblox.Instance.new("Part")
			root.Position = pos
			local hum = { Health = 100, Died = {} }
			function hum.Died.Once(_, fn)
				died[hum] = fn
			end
			local player = { UserId = userId, root = root, hum = hum }
			player.Character = {
				GetPivot = function()
					return roblox.CFrame.new(root.Position)
				end,
				PivotTo = function(_, cf)
					table.insert(log.moved, cf.Position)
					root.Position = cf.Position
				end,
			}
			return player
		end
		local fakes = {
			Zones = {
				rootOf = function(p)
					return p.root
				end,
				humanoidOf = function(p)
					return p.hum
				end,
			},
			AntiCheat = {
				allowTeleport = function()
					log.teleports += 1
				end,
			},
			Flashlight = {
				drain = function(p, s)
					table.insert(log.drains, { p, s })
				end,
			},
			Movement = {
				slow = function(p, factor, seconds)
					table.insert(log.slows, { p = p, factor = factor, seconds = seconds })
				end,
			},
			Noise = {
				emit = function(pos, radius, kind)
					table.insert(log.noise, { pos = pos, radius = radius, kind = kind })
				end,
			},
		}
		local function fakeGame(extra)
			local shared = {
				WaitForChild = function(_, key)
					if key == "MobBehaviors" then
						return {
							WaitForChild = function(_, id)
								return "MobBehaviors/" .. id
							end,
						}
					end
					return key
				end,
			}
			return {
				GetService = function()
					return {
						WaitForChild = function()
							return shared
						end,
					}
				end,
			},
				extra
		end
		local deps = {
			Config = Config,
			Inventory = Inventory,
			ItemDb = ItemDb,
			MobRules = MobRules,
			AntiCheat = fakes.AntiCheat,
			Flashlight = fakes.Flashlight,
			Movement = fakes.Movement,
			Zones = fakes.Zones,
			Noise = fakes.Noise,
		}
		for k, m in behaviors do
			deps[k] = m
		end
		local env = table.clone(buildEnv)
		env.game = fakeGame()
		env.script = {
			Parent = {
				AntiCheat = "AntiCheat",
				Flashlight = "Flashlight",
				Movement = "Movement",
				Zones = "Zones",
				Noise = "Noise",
				MobEffects = "MobEffects",
			},
		}
		env.require = function(key)
			return deps[key] or error("unexpected require " .. tostring(key))
		end
		env.setmetatable = setmetatable
		env.os = os
		local MobEffects = loadModule(GAME .. "/shared/src/server/MobEffects.luau", env)
		deps.MobEffects = MobEffects
		local Runtime = loadModule(GAME .. "/shared/src/server/MobRuntime.luau", env)

		local serial = 0
		local function makeMob(behavior: string, attack: any, pos: any, noise: any?)
			serial += 1
			local model = roblox.Instance.new("Model")
			local root = roblox.Instance.new("Part")
			root.Position, root.Parent = pos, model
			for _, x in { -1, 1 } do
				local eye = roblox.Instance.new("Part")
				eye.Name, eye.Parent = "Eye" .. x, model
			end
			local data = {
				id = behavior,
				name = "Fixture " .. behavior,
				stats = { walkSpeed = 4, chaseSpeed = 8, fleeSpeed = 16 },
				senses = { leash = 40 },
				behavior = { type = behavior, params = { tether = 25, rearmSeconds = 6 } },
				attacks = { attack },
				noise = noise,
			}
			local mob = { uid = serial, data = data, model = model, root = root, carrying = false }
			mob.isAlive = function()
				return true
			end
			local brain = { mob = data, targetId = nil, lastSeenPos = nil, carrying = false, pending = nil }
			return mob, brain
		end
		local players = {}
		local stolenNotes = 0
		local noteResult = true
		local inventories = {}
		local ctx = {
			alivePlayers = function()
				return players
			end,
			damagePlayerByMob = function(p, amount, name)
				table.insert(log.damage, { p = p, amount = amount, name = name })
			end,
			inventoryOf = function(p)
				return inventories[p]
			end,
			equippedOf = function()
				return nil
			end,
			stealsSoFar = function()
				return 0
			end,
			sendInventory = function() end,
			noteSteal = function()
				stolenNotes += 1
				return noteResult
			end,
		}
		Runtime.configure(ctx)

		-- windup tell, then the hit; no hit without a finished windup
		local p1 = makePlayer(1, v.new(2, 0, 0))
		players = { p1 }
		local grab = { id = "grab", kind = "grab", damage = 6, range = 3, windup = 0.8, recovery = 0.8, cooldown = 3 }
		grab.effect = { kind = "slow", factor = 0.4, seconds = 1.2 }
		local hollowed, hb = makeMob("shambler", grab, v.zero)
		check(not Runtime.attack(hollowed, hb, grab, 1, 0), "no hit without a windup")
		eq(#log.damage, 0, "nothing landed early")
		check(Runtime.windup(hollowed, grab, 1, 0), "windup starts")
		eq(hollowed.model:GetAttribute("MobTell"), "grab", "the tell is visible during the windup")
		eq(hollowed.model:FindFirstChild("Eye1").Material, roblox.Enum.Material.Neon, "eyes glow during the windup")
		check(not Runtime.attack(hollowed, hb, grab, 1, 0.5), "no hit before the windup ends")
		check(Runtime.attack(hollowed, hb, grab, 1, 0.8), "hit lands after the windup")
		eq(#log.damage, 1, "damage went through damagePlayerByMob")
		eq(log.damage[1].amount, 6, "attack damage")
		eq(hollowed.model:GetAttribute("MobTell"), nil, "tell cleared")
		eq(hollowed.model:FindFirstChild("Eye1").Material, roblox.Enum.Material.Plastic, "eyes back to normal")
		eq(#log.slows, 1, "slow goes through Movement")
		eq(log.slows[1].factor, 0.4, "slow factor")
		check(MobEffects.slowedUntil(p1) ~= nil, "slow is tracked")

		-- the real distance at the moment of the hit
		check(Runtime.windup(hollowed, grab, 1, 10), "second windup")
		p1.root.Position = v.new(12, 0, 0)
		check(not Runtime.attack(hollowed, hb, grab, 1, 10.8), "target moved out of range: miss")
		eq(#log.damage, 1, "a miss deals no damage")

		-- knockback pushes the player away from the mob
		local slam = { id = "slam", kind = "slam", damage = 9, range = 4, windup = 1, recovery = 1, cooldown = 4 }
		slam.effect = { kind = "knockback", studs = 8 }
		local guard, gb = makeMob("guard", slam, v.new(10, 0, 0))
		check(Runtime.windup(guard, slam, 1, 20) and Runtime.attack(guard, gb, slam, 1, 21), "slam lands")
		eq(log.teleports, 1, "knockback authorizes the server move")
		check(p1.root.Position.X > 12, "knockback moved the player away from the mob")
		check(math.abs(p1.root.Position.X - 20) < 0.01, "knockback distance")

		-- attacker cap: a fourth mob waits until a slot frees
		local p2 = makePlayer(2, v.new(0, 0, 50))
		players = { p1, p2 }
		local bite = { id = "bite", kind = "bite", damage = 3, range = 3, windup = 0.5, recovery = 0.5, cooldown = 2 }
		local pack = {}
		for i = 1, 4 do
			pack[i] = { makeMob("ambusher", bite, v.new(i, 0, 50)) }
		end
		for i = 1, 3 do
			check(Runtime.windup(pack[i][1], bite, 2, 30), `attacker {i} allowed`)
		end
		check(not Runtime.windup(pack[4][1], bite, 2, 30), "a fourth attacker is refused")
		check(Runtime.windup(pack[4][1], bite, 2, 31.1), "the fourth attacks once a slot frees")

		-- act(): the director's per-tick call starts the windup from brain.pending and lands the pulse
		local p3 = makePlayer(3, v.new(0, 0, -50))
		players = { p1, p2, p3 }
		local actor, ab = makeMob("shambler", grab, v.new(1, 0, -50))
		ab.targetId, ab.pending = 3, grab
		Runtime.act(actor, ab, { state = "attack", targetId = 3 }, 40)
		eq(actor.model:GetAttribute("MobTell"), "grab", "act starts the windup tell")
		ab.pending = nil
		check(Runtime.act(actor, ab, { state = "attack", targetId = 3, attack = grab }, 40.8), "act lands the pulse")

		-- steal: one eligible item leaves the inventory, the thief carries it and flees
		local p4 = makePlayer(4, v.new(50, 0, 0))
		players = { p4 }
		local inv = Inventory.new({ slots = 10, maxWeight = 50 })
		Inventory.add(inv, ItemDb, "cloth", 2)
		inventories[p4] = inv
		local steal =
			{ id = "steal", kind = "steal", damage = 3, range = 3, windup = 0.4, recovery = 0.4, cooldown = 3 }
		steal.effect = { kind = "steal" }
		local gremlin, grb = makeMob("pack_thief", steal, v.new(51, 0, 0))
		grb.targetId = 4
		check(Runtime.windup(gremlin, steal, 4, 50) and Runtime.attack(gremlin, grb, steal, 4, 50.4), "steal lands")
		eq(inv.items.cloth, 1, "one item taken server-side")
		eq(gremlin.carriedItem, "cloth", "the thief remembers the item")
		check(gremlin.carrying and grb.carrying, "the thief is carrying")
		eq(stolenNotes, 1, "MobLoot books the steal")
		local thiefView = { now = 51, pos = v.new(51, 0, 0), home = v.new(60, 0, 0), visible = {}, packMates = {} }
		local intent = { state = "chase", moveTo = v.zero, speed = 8, targetId = 4 }
		eq(behaviors["MobBehaviors/pack_thief"].think(grb, thiefView, intent, { tether = 25 }).state, "flee", "flees")
		noteResult = false
		local second, sb = makeMob("pack_thief", steal, v.new(51, 0, 0))
		check(Runtime.windup(second, steal, 4, 60) and Runtime.attack(second, sb, steal, 4, 60.4), "second steal lands")
		eq(inv.items.cloth, 1, "a steal MobLoot refuses gives the item back")
		check(not second.carrying and second.carriedItem == nil, "nothing carried after a refused steal")
	end)

	test("OT-049 runtime: one mob_alert per raid-wide cooldown, effects clear on death and raid end", function()
		local v = roblox.Vector3
		local pureEnv = table.clone(buildEnv)
		pureEnv.script = { Parent = { Weighted = "Weighted" } }
		pureEnv.require = function()
			return Weighted
		end
		local noise, slows, cleared = {}, {}, {}
		local died = {}
		local deps = {
			Config = Config,
			MobRules = loadModule(SHARED .. "MobRules.luau", pureEnv),
			Noise = {
				emit = function(pos, radius, kind)
					table.insert(noise, { pos = pos, radius = radius, kind = kind })
				end,
			},
			Zones = {
				rootOf = function(p)
					return p.root
				end,
				humanoidOf = function(p)
					return p.hum
				end,
			},
			MobEffects = {
				slow = function(p)
					slows[p] = true
				end,
				clear = function(p)
					slows[p] = nil
					table.insert(cleared, p)
				end,
			},
		}
		for _, id in { "pack_thief", "shambler", "ambusher", "drifter", "guard", "circler" } do
			deps["MobBehaviors/" .. id] = loadModule(SHARED .. "MobBehaviors/" .. id .. ".luau", buildEnv)
		end
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				return {
					WaitForChild = function()
						return {
							WaitForChild = function(_, key)
								if key == "MobBehaviors" then
									return {
										WaitForChild = function(_, id)
											return "MobBehaviors/" .. id
										end,
									}
								end
								return key
							end,
						}
					end,
				}
			end,
		}
		env.script = { Parent = { Noise = "Noise", Zones = "Zones", MobEffects = "MobEffects" } }
		env.require = function(key)
			return deps[key] or error("unexpected require " .. tostring(key))
		end
		env.setmetatable = setmetatable
		local Runtime = loadModule(GAME .. "/shared/src/server/MobRuntime.luau", env)
		local function makePlayer(id: number)
			local root = roblox.Instance.new("Part")
			root.Position = v.zero
			local hum = { Health = 100, Died = {} }
			function hum.Died.Once(_, fn)
				died[id] = fn
			end
			return { UserId = id, root = root, hum = hum }
		end
		local players = { makePlayer(1), makePlayer(2) }
		Runtime.configure({
			alivePlayers = function()
				return players
			end,
			damagePlayerByMob = function() end,
		})
		local serial = 0
		local function makeMob(alert: any?)
			serial += 1
			local model = roblox.Instance.new("Model")
			local root = roblox.Instance.new("Part")
			root.Position, root.Parent = v.new(1, 0, 0), model
			local data = {
				name = "Fixture",
				behavior = { type = "shambler", params = {} },
				noise = if alert then { alert = alert } else nil,
			}
			local mob = { uid = serial, data = data, model = model, root = root }
			mob.isAlive = function()
				return true
			end
			return mob
		end
		-- alerts: first notice only, raid-wide limiter, mobs without noise.alert stay quiet
		local alert = { radius = 18, cooldown = 25 }
		local a, b, quiet = makeMob(alert), makeMob(alert), makeMob(nil)
		check(not Runtime.notice(a, { targetId = nil }, 100), "no target, no alert")
		check(Runtime.notice(a, { targetId = 1 }, 100), "first notice alerts")
		eq(#noise, 1, "one Noise event")
		eq(noise[1].kind, "mob_alert", "mob_alert kind")
		eq(noise[1].radius, 18, "declared radius")
		check(not Runtime.notice(a, { targetId = 1 }, 101), "same target, no repeat")
		check(not Runtime.notice(b, { targetId = 2 }, 100 + Config.Mobs.AlertMinCooldown - 1), "raid-wide limiter")
		check(not Runtime.notice(quiet, { targetId = 1 }, 200), "no noise.alert, no alert")
		local c = makeMob(alert)
		check(Runtime.notice(c, { targetId = 2 }, 100 + Config.Mobs.AlertMinCooldown), "alert after the cooldown")
		eq(#noise, 2, "two alerts in total")

		-- death: the Died hook restores effects and frees attacker slots
		local grab = { id = "grab", kind = "grab", damage = 1, range = 3, windup = 0, recovery = 5, cooldown = 3 }
		grab.effect = { kind = "slow", factor = 0.5, seconds = 1 }
		local mobs = {}
		for i = 1, 3 do
			mobs[i] = makeMob(nil)
			check(Runtime.windup(mobs[i], grab, 1, 0), `attacker {i}`)
		end
		check(Runtime.attack(mobs[1], {}, grab, 1, 0), "slow lands")
		check(slows[players[1]], "player 1 slowed")
		local fourth = makeMob(nil)
		check(not Runtime.windup(fourth, grab, 1, 0.1), "cap full")
		check(died[1] ~= nil, "Humanoid.Died is hooked")
		died[1]()
		check(not slows[players[1]], "death clears mob effects")
		eq(cleared[#cleared], players[1], "MobEffects.clear ran for the dead player")
		check(Runtime.windup(fourth, grab, 1, 0.2), "death frees the attacker slots")

		-- raid end: reset clears every affected player and every pending tell
		local m = makeMob(nil)
		check(Runtime.windup(m, grab, 2, 1) and Runtime.attack(m, {}, grab, 2, 1), "slow on player 2")
		check(slows[players[2]], "player 2 slowed")
		local pending = makeMob(nil)
		local slow = { id = "slow_grab", kind = "grab", damage = 1, range = 3, windup = 2, recovery = 1, cooldown = 3 }
		check(Runtime.windup(pending, slow, 2, 2), "pending windup")
		eq(pending.model:GetAttribute("MobTell"), "slow_grab", "tell shown")
		Runtime.reset()
		check(not slows[players[2]], "raid end clears mob effects")
		eq(pending.model:GetAttribute("MobTell"), nil, "raid end clears pending tells")
		check(not Runtime.attack(pending, {}, slow, 2, 4), "no hit after the raid ends")
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.unconstrainedText = unconstrainedText
end

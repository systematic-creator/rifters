-- Tests: loot world models and containers
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local GAME = _ExtractTestCtx.GAME
	local ItemDb = _ExtractTestCtx.ItemDb
	local LootTables = _ExtractTestCtx.LootTables
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local Sounds = _ExtractTestCtx.Sounds
	local Stash = _ExtractTestCtx.Stash
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadLootSpawner = _ExtractTestCtx.loadLootSpawner
	local loadModule = _ExtractTestCtx.loadModule
	local luau = _ExtractTestCtx.luau
	local mapDirs = _ExtractTestCtx.mapDirs
	local roblox = _ExtractTestCtx.roblox
	local stashDeps = _ExtractTestCtx.stashDeps
	local test = _ExtractTestCtx.test

	-- t57u: loot world models and lootable containers ----------------------------------
	local LootModels = loadModule(SHARED .. "LootModels.luau")
	local PropBuilder = loadModule(SHARED .. "PropBuilder.luau", buildEnv)
	local ContainerTypes = loadModule(SHARED .. "ContainerTypes.luau")
	local ContainerRules = loadModule(SHARED .. "ContainerRules.luau", buildEnv)

	local function specColorNames(): { [string]: boolean }
		return { main = true, accent = true }
	end

	local function countParts(root: any): number
		local n = if root:IsA("BasePart") then 1 else 0
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
			end
		end
		return n
	end

	local function buildMapWithManifest(mapId: string): (any, any)
		local dir = MAPS_DIR .. "/" .. mapId .. "/src/map/"
		local manifest = loadModule(dir .. "Manifest.luau")
		local root = roblox.Instance.new("Folder")
		loadModule(dir .. "Build.luau", buildEnv)(root, manifest)
		return root, manifest
	end

	local function lootSpots(root: any): ({ any }, { any })
		local markers, spots = {}, {}
		for _, node in root:GetDescendants() do
			-- OT-144: Dust Creek's loot spots only; Rust Junction (Regions/rust_junction) adds its own.
			if node:HasTag("EX_LootSpawn") and node:FindFirstAncestor("rust_junction") == nil then
				local p = node.CFrame.Position
				local t = node:GetAttribute("LootTable")
				table.insert(markers, node)
				table.insert(spots, { x = p.X, y = p.Y, z = p.Z, lootTable = t })
			end
		end
		return markers, spots
	end

	test("loot models: every item gets a part-built model, never the plain cube", function()
		for _, item in ItemDb.List do
			local spec, colors, source = LootModels.specFor(item)
			check(spec ~= nil, item.id .. " has a model")
			check(source == "override" or source == "template", item.id .. " model source")
			check(colors ~= nil and colors.main ~= nil and colors.accent ~= nil, item.id .. " has colours")
			check(LootModels.Items[item.id] ~= nil, item.id .. " has its own colour entry")
			if spec then
				check(#spec <= LootModels.MaxParts, `{item.id}: {#spec} parts <= {LootModels.MaxParts}`)
				local problems = PropBuilder.problems(spec, specColorNames())
				check(#problems == 0, item.id .. ": " .. table.concat(problems, "; "))
				local _, size = PropBuilder.bounds(spec)
				check(size[1] <= 3.2 and size[2] <= 2.2 and size[3] <= 3.2, item.id .. " stays small")
				check(math.max(size[1], size[2], size[3]) >= 0.6, item.id .. " is big enough to spot")
				local center = PropBuilder.bounds(spec)
				local bottom = center[2] - size[2] / 2
				check(bottom > -0.03 and bottom < 0.06, `{item.id} rests on the ground ({bottom})`)
			end
		end
	end)

	test("loot models: templates cover every category and entries only name real things", function()
		for _, kind in { "weapon", "tool", "consumable", "valuable", "trinket", "material", "bag" } do
			check(LootModels.Templates[kind] ~= nil, "template " .. kind)
		end
		for kind, spec in LootModels.Templates do
			check(#spec <= LootModels.MaxParts, "template " .. kind .. " part cap")
			local problems = PropBuilder.problems(spec, specColorNames())
			check(#problems == 0, "template " .. kind .. ": " .. table.concat(problems, "; "))
		end
		for id, spec in LootModels.Overrides do
			check(ItemDb.get(id) ~= nil, "override for a real item: " .. id)
			check(#spec <= LootModels.MaxParts, "override " .. id .. " part cap")
			local problems = PropBuilder.problems(spec, specColorNames())
			check(#problems == 0, "override " .. id .. ": " .. table.concat(problems, "; "))
		end
		for id, entry in LootModels.Items do
			check(ItemDb.get(id) ~= nil, "colour entry for a real item: " .. id)
			check(entry.kind == nil or LootModels.Templates[entry.kind] ~= nil, id .. " kind is a template")
			check(entry.like == nil or LootModels.Overrides[entry.like] ~= nil, id .. " like is an override")
			for _, key in { "main", "accent" } do
				local c = entry[key]
				check(type(c) == "table" and #c == 3, id .. " " .. key .. " is RGB")
			end
		end
		eq(LootModels.kindOf(ItemDb.get("crowbar")), "weapon_bar", "crowbar is a bar")
		eq(LootModels.kindOf({ id = "x", category = "horror" }), "trinket", "theme keepsakes are trinkets")
		eq(LootModels.kindOf({ id = "x", category = "western", use = "heal" }), "consumable", "a usable is a bottle")
		eq(LootModels.kindOf({ id = "x", category = "supply" }), "bag", "supplies are sacks")
		eq(LootModels.specFor({ id = "x" }), nil, "no category, no override: cube fallback")
	end)

	test("loot models: no Neon, no lights, no meshes, no assets in any loot or container spec", function()
		local function scanSpec(label: string, spec: any)
			for _, part in spec do
				check(part.material ~= "Neon", label .. " " .. part.name .. " is not Neon")
			end
		end
		for kind, spec in LootModels.Templates do
			scanSpec("template " .. kind, spec)
		end
		for id, spec in LootModels.Overrides do
			scanSpec("override " .. id, spec)
		end
		for id, def in ContainerTypes.Types do
			scanSpec("container " .. id, def.parts)
		end
		for _, file in { "LootModels.luau", "ContainerTypes.luau", "PropBuilder.luau" } do
			local src = fs.readFile(SHARED .. file)
			check(string.find(src, "rbxassetid", 1, true) == nil, file .. " has no asset ids")
			check(string.find(src, "PointLight", 1, true) == nil, file .. " has no lights")
			check(string.find(src, "MeshPart", 1, true) == nil, file .. " has no meshes")
		end
	end)

	test("loot models: a pickup is an invisible root around its model, within the part cap", function()
		local LootSpawner, world = loadLootSpawner()
		for _, item in ItemDb.List do
			local p = LootSpawner.createPickup(item.id, 1, roblox.Vector3.new(0, 2, 0), function() end)
			check(p ~= nil, item.id .. " pickup")
			if p then
				eq(p.Name, "Pickup_" .. item.id, item.id .. " keeps the pickup name")
				eq(p.Transparency, 1, item.id .. " root is invisible")
				eq(p.CanQuery, false, item.id .. " root never blocks rays")
				local parts = countParts(p)
				check(parts <= LootModels.MaxPickupParts, `{item.id}: {parts} parts <= {LootModels.MaxPickupParts}`)
				local spec = LootModels.specFor(item)
				local ring = p:FindFirstChild("RarityRing")
				local order = ItemDb.Rarities[item.rarity].order
				local rolled = p:GetAttribute("Rarity")
				if rolled then
					order = ItemDb.Rarities[rolled].order
				end
				eq(ring ~= nil, order >= 2, item.id .. " rarity ring only for uncommon and better")
				eq(parts, 1 + #spec + (if ring then 1 else 0), item.id .. " root + model + ring")
				for _, d in p:GetDescendants() do
					if d:IsA("BasePart") then
						check(d.Anchored and not d.CanCollide and not d.CanQuery, item.id .. " model parts are inert")
						check(d.Material ~= roblox.Enum.Material.Neon, item.id .. " no Neon")
					end
				end
				-- OT-105 glows sit on the root's top face: the root spans the model's height
				local _, size = PropBuilder.bounds(spec)
				check(math.abs(p.Size.Y - math.max(size[2], 0.4)) < 1e-3, item.id .. " glow anchor on the model top")
				-- resting on the ground: offline the ground is 0.6 under the asked point
				local bottom = p.CFrame.Position.Y - p.Size.Y / 2
				check(math.abs(bottom - 1.42) < 0.05, item.id .. " rests on the ground")
			end
		end
		world:Destroy()
	end)

	test("loot models: a rolled weapon's ring follows the weapon that is left", function()
		local LootSpawner, world = loadLootSpawner()
		local a = LootSpawner.rollWeapon("machete", "killer", "slasher_town", nil, 5)
		local b = LootSpawner.rollWeapon("machete", "world", "slasher_town", nil, 6)
		a.rarity, b.rarity = "legendary", "uncommon"
		local p = LootSpawner.createPickup("machete", 2, roblox.Vector3.new(), function() end, { weapons = { a, b } })
		local ring = p:FindFirstChild("RarityRing")
		local c = ItemDb.Rarities.legendary.color
		check(ring.Color == roblox.Color3.fromRGB(c[1], c[2], c[3]), "legendary ring first")
		LootSpawner.takeWeapons(p, 1)
		c = ItemDb.Rarities.uncommon.color
		check(ring.Color == roblox.Color3.fromRGB(c[1], c[2], c[3]), "the ring shows the weapon left")
		world:Destroy()
	end)

	test("loot spawner: spawnRoll reserves searched loot for the searcher from creation", function()
		local LootSpawner, world = loadLootSpawner()
		local fixture = { rolls = 2, entries = { { item = "battery", weight = 1, min = 1, max = 1 } } }
		local asked = {}
		local made = LootSpawner.spawnRoll(fixture, { id = "slasher_town" }, function() end, function(slot)
			table.insert(asked, slot)
			return roblox.Vector3.new(slot * 2, 1, 0)
		end, { ownerUserId = 42 })
		check(#made >= 1, "pickups made")
		for i, p in made do
			eq(p:GetAttribute("OwnerUserId"), 42, "reserved for the searcher")
			check(type(p:GetAttribute("CreatedAt")) == "number", "the reservation clock starts")
			eq(p:GetAttribute("ExpiresAt"), nil, "searched loot does not expire")
			eq(asked[i], i - 1, "slots count from zero")
		end
		world:Destroy()
	end)

	test("containers: every type is a small valid prop with a real open move", function()
		local ids = ContainerTypes.ids()
		check(#ids >= 7, "at least seven container types")
		for _, want in { "drawer", "cabinet", "crate", "locker", "toolbox", "fridge", "safe" } do
			check(ContainerTypes.Types[want] ~= nil, "type " .. want)
		end
		for _, id in ids do
			local def = ContainerTypes.Types[id]
			check(type(def.name) == "string" and #def.name > 0 and #def.name <= 16, id .. " name")
			check(def.searchSeconds >= 1 and def.searchSeconds <= 6, id .. " search time 1-6 s")
			check(#def.parts <= ContainerTypes.MaxParts, `{id}: {#def.parts} parts <= {ContainerTypes.MaxParts}`)
			local problems = PropBuilder.problems(def.parts, specColorNames())
			check(#problems == 0, id .. ": " .. table.concat(problems, "; "))
			local names = {}
			for _, part in def.parts do
				names[part.name] = part
				check(part.transparency == nil, id .. " parts are opaque (map transparency budget)")
			end
			check(names.Body ~= nil, id .. " has a Body (prompt and distance anchor)")
			local _, size = PropBuilder.bounds(def.parts)
			check(size[2] <= 6.2 and size[1] <= 3.4 and size[3] <= 3.4, id .. " fits a room")
			check(
				def.small == (size[2] <= 2.3 and math.max(size[1], size[3]) <= 2.3),
				id .. " small flag matches its size"
			)
			check(def.promptHeight > 0 and def.promptHeight <= size[2], id .. " prompt on the prop")
			check(#def.open > 0, id .. " has an opened look")
			local origin = roblox.CFrame.new(10, 0, 5) * roblox.CFrame.Angles(0, math.rad(37), 0)
			for _, entry in def.open do
				for _, name in entry.parts do
					local part = names[name]
					check(part ~= nil, id .. " opens a real part " .. tostring(name))
					if part then
						local closed = origin * PropBuilder.localCFrame(part)
						local opened = PropBuilder.swing(origin, entry, closed)
						local before = origin:PointToObjectSpace(closed.Position)
						local after = origin:PointToObjectSpace(opened.Position)
						check((after - before).Magnitude > 0.3, `{id}.{name} visibly moves when opened`)
						check(
							after.Z < before.Z - 0.05 or after.Y > before.Y + 0.05 or after.Z > before.Z + 0.3,
							`{id}.{name} opens out, up or back`
						)
					end
				end
			end
		end
	end)

	test("containers: placement validation rejects malformed manifest data", function()
		local tables = { common_room = {}, storage = {} }
		eq(#ContainerRules.validate(nil, ContainerTypes.Types, tables), 0, "no containers is fine")
		eq(#ContainerRules.validate({ { type = "safe", at = { 1, 2 } } }, ContainerTypes.Types, tables), 0, "valid")
		local cases = {
			{ "not a list", "x" },
			{ "unknown type", { { type = "piano", at = { 1, 2 } } } },
			{ "bad at", { { type = "safe", at = { 1 } } } },
			{ "nan at", { { type = "safe", at = { 0 / 0, 1 } } } },
			{ "unknown key", { { type = "safe", at = { 1, 2 }, loot = "storage" } } },
			{ "unknown table", { { type = "safe", at = { 1, 2 }, lootTable = "nope" } } },
			{ "bad yaw", { { type = "safe", at = { 1, 2 }, yaw = "north" } } },
			{ "holes", { [1] = { type = "safe", at = { 1, 2 } }, [3] = { type = "safe", at = { 5, 2 } } } },
		}
		for _, case in cases do
			check(#ContainerRules.validate(case[2], ContainerTypes.Types, tables) > 0, case[1] .. " is rejected")
		end
	end)

	test("containers: placements take the nearest unclaimed spot within the match radius", function()
		local spots = { { x = 0, y = 1, z = 0 }, { x = 10, y = 1, z = 0 }, { x = 11.5, y = 1, z = 0 } }
		local matched, problems = ContainerRules.match({
			{ type = "safe", at = { 0.5, 0.5 } },
			{ type = "crate", at = { 11, 0 } },
		}, spots)
		eq(matched[1], 1, "first spot")
		eq(matched[2], 3, "nearest of two")
		eq(#problems, 0, "no problems")
		local _, far = ContainerRules.match({ { type = "safe", at = { 5, 5 } } }, spots)
		eq(#far, 1, "off any spot")
		local _, shared =
			ContainerRules.match({ { type = "safe", at = { 0, 0 } }, { type = "safe", at = { 1, 0 } } }, spots)
		eq(#shared, 1, "two containers can't share a spot")
		eq(
			ContainerRules.lootTableFor({ type = "safe", at = { 0, 0 } }, { lootTable = "storage" }, {}),
			"storage",
			"spot"
		)
		eq(
			ContainerRules.lootTableFor(
				{ type = "safe", at = { 0, 0 }, lootTable = "valuables" },
				{ lootTable = "storage" },
				{}
			),
			"valuables",
			"placement override"
		)
		eq(
			ContainerRules.lootTableFor({ type = "safe", at = { 0, 0 } }, {}, { defaultLootTable = "dc_water" }),
			"dc_water",
			"map default"
		)
	end)

	test("containers: the server only accepts a full hold, nearby, once", function()
		local cfg = Config.Containers
		local box, other = {}, {}
		local secs = 2
		local function hold(began: number, ended: number?): any
			return { container = box, began = began, ended = ended }
		end
		local ok = ContainerRules.mayFinish(false, hold(10), box, 12, secs, 3, cfg)
		check(ok, "a full hold nearby")
		check(ContainerRules.mayFinish(false, hold(10, 12.01), box, 12.02, secs, 3, cfg), "released as it completed")
		local cases = {
			{ "searched", true, hold(10), 12, 3 },
			{ "no_hold", false, nil, 12, 3 },
			{ "no_hold", false, { container = other, began = 10 }, 12, 3 },
			{ "too_fast", false, hold(10), 10.5, 3 },
			{ "too_fast", false, hold(10, 10.4), 12, 3 },
			{ "no_hold", false, hold(10), 10 + secs + cfg.HoldGraceSeconds + 1, 3 },
			{ "too_far", false, hold(10), 12, cfg.SearchRange + 0.5 },
		}
		for _, case in cases do
			local allowed, reason = ContainerRules.mayFinish(case[2], case[3], box, case[4], secs, case[5], cfg)
			check(not allowed, case[1] .. " is refused")
			eq(reason, case[1], "reason " .. case[1])
		end
		check(cfg.MinHoldFraction >= 0.75 and cfg.MinHoldFraction < 1, "a lag margin, not a free pass")
		check(cfg.SearchRange >= cfg.PromptDistance, "the server range covers the prompt reach")
		check(cfg.SearchCooldown > 0, "a per-player search cooldown")
	end)

	test("containers: searched loot lands in front of the container, apart", function()
		for _, n in { 1, 2, 4, 6, 8 } do
			local slots = ContainerRules.dropSlots(n, 2.4, 1.6)
			eq(#slots, n, "one slot per drop")
			for i, a in slots do
				check(a[2] < -0.8, "in front of the container")
				for j = i + 1, #slots do
					local b = slots[j]
					check(math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) >= 1.1, "drops don't stack")
				end
			end
		end
	end)

	test("containers: every map's containers are valid and each wraps its own loot spot", function()
		local total = 0
		for _, mapId in mapDirs do
			local root, manifest = buildMapWithManifest(mapId)
			local tables = table.clone(LootTables)
			for name, t in manifest.lootTableOverrides or {} do
				tables[name] = t
			end
			local placements = manifest.containers or {}
			local problems = ContainerRules.validate(manifest.containers, ContainerTypes.Types, tables)
			check(#problems == 0, mapId .. ": " .. table.concat(problems, "; "))
			local markers, spots = lootSpots(root)
			local matched, matchProblems = ContainerRules.match(placements, spots)
			check(#matchProblems == 0, mapId .. ": " .. table.concat(matchProblems, "; "))
			check(#placements >= 4, mapId .. " has a first set of containers")
			check(#placements < #markers, mapId .. " keeps some loot in the open")
			for i, placement in placements do
				local s = matched[i]
				if s then
					local t = ContainerRules.lootTableFor(placement, spots[s], manifest)
					check(tables[t] ~= nil, `{mapId} container {i} rolls a real table`)
					-- economy-neutral: no map overrides a wrapped spot's table yet
					eq(placement.lootTable, nil, `{mapId} container {i} keeps its spot's table`)
				end
			end
			total += #placements
			root:Destroy()
		end
		check(total >= 20, "at least 20 containers across the maps")
	end)

	test("containers: map budgets count the containers and still pass", function()
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		for _, mapId in mapDirs do
			local root, manifest = buildMapWithManifest(mapId)
			local before = RaidMapBudget.measure(root, manifest.size)
			local added = RaidMapBudget.addContainers(root, manifest)
			eq(added, #(manifest.containers or {}), mapId .. ": every placement is counted")
			local after = RaidMapBudget.measure(root, manifest.size)
			check(after.parts > before.parts or added == 0, mapId .. ": container parts are counted")
			eq(after.neon, before.neon, mapId .. ": containers add no Neon")
			eq(after.transparent, before.transparent, mapId .. ": containers add no transparency")
			eq(after.lights, before.lights, mapId .. ": containers add no lights")
			eq(#RaidMapBudget.violations(after), 0, mapId .. ": within budget with containers")
			root:Destroy()
		end
	end)

	test("containers: the economy sim counts wrapped spots with the same tables", function()
		local src = fs.readFile(GAME .. "/tools/economy_sim.luau")
		check(string.find(src, "ContainerRules.match(manifest.containers, positions)", 1, true) ~= nil, "sim matches")
		check(string.find(src, "ContainerRules.lootTableFor(placement", 1, true) ~= nil, "sim uses the same table rule")
	end)

	test("containers: the raid wires containers before open loot and keeps the server in charge", function()
		local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
		local startAt = string.find(raid, "Containers.start(markers.loot, manifest, markers.root, {", 1, true)
		local spawnAt = string.find(raid, "LootSpawner.spawnAll(openLoot, manifest, onPickup)", 1, true)
		check(startAt ~= nil and spawnAt ~= nil and startAt < spawnAt, "containers take their spots first")
		check(string.find(raid, 'Analytics.log(player, "container_search", fields)', 1, true) ~= nil, "analytics")
		local src = fs.readFile(GAME .. "/shared/src/server/Containers.luau")
		for _, needle in
			{
				"PromptButtonHoldBegan",
				"PromptButtonHoldEnded",
				"ContainerRules.mayFinish(",
				'AntiCheat.cooldown(player, "container_search", cfg.SearchCooldown)',
				'AntiCheat.flag(player, "interaction"',
				"{ ownerUserId = player.UserId }",
				"LootSpawner.spawnRoll(",
				"prompt.HoldDuration = def.searchSeconds",
				"prompt.GamepadKeyCode = Enum.KeyCode.ButtonX",
				"prompt.RequiresLineOfSight = false",
				'SetAttribute("Opened", true)',
				"box.searched = true",
				"ctx.rootOf(player)",
			}
		do
			check(string.find(src, needle, 1, true) ~= nil, "Containers.luau: " .. needle)
		end
		check(
			table.find(stashDeps.Config == Config and Stash.FlagKinds or {}, "interaction") ~= nil,
			"a saved flag kind"
		)
	end)

	test("containers: the analytics enum lists exactly the container types", function()
		local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
		local event = Events.catalogue.container_search
		check(event ~= nil, "container_search is in the catalogue")
		local ids = {}
		for id in event.fields.container.values do
			table.insert(ids, id)
		end
		table.sort(ids)
		eq(table.concat(ids, ","), table.concat(ContainerTypes.ids(), ","), "enum matches ContainerTypes")
		check(Events.validate("container_search", event.sample) ~= nil, "sample validates")
		check(
			Events.validate("container_search", { map = "dust_creek", container = "safe", found = 21 }) == nil,
			"found cap"
		)
		check(
			Events.validate("container_search", { map = "dust_creek", container = "piano", found = 1 }) == nil,
			"enum"
		)
		check(
			Events.validate("container_search", { map = "dust_creek", container = "safe", found = 0 }) ~= nil,
			"empty"
		)
	end)

	test("OT-106 killer presence preserves stealth, distance and graphics gates", function()
		local fx = loadModule(GAME .. "/shared/src/client/KillerFx.luau")
		local roam, roamRed, near = fx.describe("medium", "idle", false, 0, false, 50)
		local ch, red = fx.describe("medium", "chase", false, 0, true, 30)
		check(ch < roam, "the local chase is brighter than roaming")
		check(not roamRed and red and near, "only the chase shows red; 50 studs inclusive")
		local _, otherRed = fx.describe("medium", "chase", false, 0, false, 20)
		local _, staleRed = fx.describe("medium", "idle", false, 0, true, 20)
		check(not otherRed and not staleRed, "no red for someone else's chase or after it ends")
		local stealthAlpha, _, stealthMotes = fx.describe("medium", "stalk", false, 0.87, false, 9)
		eq(stealthAlpha, 0.87, "a concealed head stays at least as faint")
		eq(stealthMotes, false, "don't expose stealth with particles")
		local _, _, far = fx.describe("medium", "idle", false, 0, false, 51)
		local lowAlpha, _, lowMotes = fx.describe("low", "idle", false, 0, false, 10)
		check(not far and not lowMotes and lowAlpha > roam, "range and low-quality limits")
		eq(fx.describe("minimal", "chase", false, 0, true, 10), nil, "minimal switches cues off")
		eq(fx.describe("high", "idle", true, 0, true, 7), nil, "knockout tell gets the silhouette")
		eq(fx.describe("high", "dead", false, 0, true, 7), nil, "dead rigs are dark")
		eq(fx.describe("high", "stalk", false, 1, false, 7), nil, "invisible rigs stay invisible")

		local source = fs.readFile(GAME .. "/shared/src/client/KillerFx.luau")
		for _, word in { "rbxassetid", "http", "Heartbeat", "RenderStepped", "PointLight", "SpotLight" } do
			check(not string.find(source, word, 1, true), "no " .. word)
		end
		check(string.find(source, 'Net.get("KillerChase")', 1, true), "listens to the existing chase event")
		check(string.find(source, "VisualQuality.tier", 1, true), "uses shared graphics tier")
		for _, map in MapList do
			local entry = fs.readFile(GAME .. "/places/maps/" .. map.id .. "/src/client/Main.client.luau")
			local hud = assert(string.find(entry, "RaidHud.start()", 1, true), "HUD started")
			local guard = assert(string.find(entry, "local killerFxOk, killerFxErr = pcall", 1, true), "FX is guarded")
			local start = assert(string.find(entry, ':WaitForChild("KillerFx")).start()', 1, true), "FX starts")
			check(hud < guard and guard < start, "optional cues are booted after the HUD")
		end
	end)

	test("OT-106 killer effect runner reuses emitters and releases cues at raid end", function()
		local function signal()
			local callbacks = {}
			local event = {}
			function event:Connect(fn)
				callbacks[fn] = true
				return {
					Disconnect = function()
						callbacks[fn] = nil
					end,
				}
			end
			function event:Once(fn)
				local once
				once = self:Connect(function(...)
					once:Disconnect()
					fn(...)
				end)
			end
			function event.fire(...)
				local current = table.clone(callbacks)
				for fn in current do
					if callbacks[fn] then
						fn(...)
					end
				end
			end
			return event
		end
		local function rigPart(x)
			return {
				Position = roblox.Vector3.new(x, 0, 0),
				CFrame = roblox.CFrame.new(x, 0, 0),
				Size = roblox.Vector3.new(1.4, 1.6, 1.3),
				Transparency = 0,
				LocalTransparencyModifier = 0,
				IsA = function(_, class)
					return class == "BasePart"
				end,
			}
		end
		local settings, choice = { SavedQualityLevel = { Value = 0 } }, signal()
		settings.GetPropertyChangedSignal = function()
			return choice
		end
		local head, rigRoot, playerRoot = rigPart(20), rigPart(20), rigPart(0)
		local faceParts = {}
		local rig = {
			Name = "The Phantom Bride",
			GetChildren = function()
				return faceParts
			end,
			state = "idle",
			down = false,
			IsA = function(_, class)
				return class == "Model"
			end,
			IsDescendantOf = function()
				return true
			end,
			FindFirstChild = function(_, key)
				return if key == "Head" then head else rigRoot
			end,
			GetAttribute = function(self, attr)
				return if attr == "State" then self.state else self.down
			end,
		}
		local rigs = { rig }
		local player = {
			Character = {
				FindFirstChild = function()
					return playerRoot
				end,
				FindFirstChildOfClass = function()
					return { Health = 100 }
				end,
			},
		}
		local world = {}
		local lighting = {}
		local chase, raid, destroying = signal(), signal(), signal()
		local created, pending, tweenCount = {}, nil, 0
		local services = {
			Players = { LocalPlayer = player },
			Lighting = lighting,
			CollectionService = {
				GetTagged = function(_, tag)
					eq(tag, "EX_Killer", "watches only killer rigs")
					return rigs
				end,
			},
			TweenService = {
				Create = function(_, effect, info, goals)
					eq(info.seconds, 0.4, "chase grades fade gently")
					tweenCount += 1
					local completed = signal()
					return {
						Completed = completed,
						Destroy = function() end,
						Cancel = function() end,
						Play = function()
							for key, value in goals do
								effect[key] = value
							end
							completed.fire()
						end,
					}
				end,
			},
			UserInputService = { TouchEnabled = true, KeyboardEnabled = false },
			ReplicatedStorage = {
				WaitForChild = function()
					return {
						WaitForChild = function(_, key)
							return key
						end,
					}
				end,
			},
		}
		local net = {
			get = function(event)
				return { OnClientEvent = if event == "KillerChase" then chase else raid }
			end,
		}
		local quality = loadModule(SHARED .. "VisualQuality.luau")
		local presenceEnv = table.clone(buildEnv)
		presenceEnv.NumberSequenceKeypoint = roblox.NumberSequenceKeypoint
		presenceEnv.TweenInfo = {
			new = function(seconds)
				return { seconds = seconds }
			end,
		}
		presenceEnv.game = {
			GetService = function(_, service)
				return services[service]
			end,
		}
		presenceEnv.require = function(key)
			return if key == "Net" then net else quality
		end
		presenceEnv.UserSettings = function()
			return {
				GetService = function()
					return settings
				end,
			}
		end
		presenceEnv.workspace = world
		presenceEnv.script = { Destroying = destroying }
		presenceEnv.Instance = {
			new = function(class)
				local stub = {
					class = class,
					Destroy = function(self)
						self.gone = true
					end,
				}
				table.insert(created, stub)
				return stub
			end,
		}
		presenceEnv.task = {
			delay = function(_, fn)
				pending = fn
				return fn
			end,
			cancel = function()
				pending = nil
			end,
		}
		local fx = loadModule(GAME .. "/shared/src/client/KillerFx.luau", presenceEnv)
		local function live(class)
			local out = {}
			for _, obj in created do
				if obj.class == class and not obj.gone then
					table.insert(out, obj)
				end
			end
			return out
		end
		fx.start()
		eq(#live("Part"), 2, "two eyes")
		local firstEye = live("Part")[1]
		check(
			firstEye.Parent ~= rig and not firstEye.CanCollide and firstEye.Massless,
			"eyes are cosmetic and outside the rig"
		)
		eq(#live("ParticleEmitter"), 1, "one nearby emitter")
		local emitter = live("ParticleEmitter")[1]
		check(emitter.Rate <= 6 and emitter.Parent == rigRoot, "muted root motes")
		pending()
		eq(live("ParticleEmitter")[1], emitter, "scan reuses the emitter")
		rig.state = "chase"
		chase.fire({ killer = rig.Name, active = true })
		local tint = live("ColorCorrectionEffect")[1]
		eq(tint.Name, "EX_ChaseTint", "separate color grade")
		eq(tint.Saturation, -0.10, "restrained chase grade")
		check(tint.Enabled and firstEye.Color.R > firstEye.Color.G, "eyes go red during local chase")
		chase.fire({ killer = rig.Name, active = false })
		eq(tweenCount, 2, "fade in and back out")
		check(not tint.Enabled, "finished fade disables tint")
		rigRoot.Position = roblox.Vector3.new(52, 0, 0)
		pending()
		eq(#live("ParticleEmitter"), 0, "step out of range removes the emitter")
		local socketLeft, socketRight = rigPart(20), rigPart(20)
		for idx, socket in { socketLeft, socketRight } do
			socket.Name = "EyeHole"
			socket.Size = roblox.Vector3.new(0.25, 0.12, 0.05)
			socket.CFrame = roblox.CFrame.new(20 + (idx * 2 - 3) * 0.3, 0.2, -0.78)
		end
		faceParts = { socketLeft, socketRight }
		pending()
		eq(#live("Part"), 2, "masked rigs get only two pupils")
		check(live("Part")[1].CFrame.Position.Z < -0.78, "pupils sit just in front of the shadowed mask sockets")
		for _, socket in faceParts do
			socket.Name = "Eye"
			socket.Color = roblox.Color3.fromRGB(170, 220, 255)
			socket.Material = roblox.Enum.Material.Neon
			socket.Parent = rig
		end
		local authoredColor = socketLeft.Color
		pending()
		eq(#live("Part"), 0, "authored eyes do not get duplicated")
		chase.fire({ killer = rig.Name, active = true })
		check(socketLeft.Color.R > socketLeft.Color.B, "authored eye goes red locally")
		chase.fire({ killer = rig.Name, active = false })
		eq(socketLeft.Color, authoredColor, "authored color restores after chase")
		settings.SavedQualityLevel.Value = 2
		choice.fire()
		eq(#live("Part"), 0, "minimal removes local geometry")
		raid.fire({ phase = "ended" })
		eq(pending, nil, "raid end cancels scans")
		eq(#live("ColorCorrectionEffect"), 0, "raid end removes the local grade")
	end)

	test("OT-114 Slasher Town interiors preserve the loot roll multiset and cover every building", function()
		local townRoot, townManifest = buildMapWithManifest("slasher_town")
		local _, spots = lootSpots(townRoot)
		-- OT-334: Forest Cabin joins as region 2 and brings its 13 loot spots
		-- (common_room 6, storage 3, valuables 2, cabin_cellar 1, rare_cache 1).
		local expected = {
			cabin_cellar = 1,
			carnival_prizes = 4,
			common_room = 9,
			diner_kitchen = 2,
			horror_cache = 2,
			horror_room = 10,
			rare_cache = 1,
			storage = 7,
			toy_shop = 3,
			valuables = 6,
			weapons = 6,
		}
		local actual = {}
		for _, spot in spots do
			actual[spot.lootTable] = (actual[spot.lootTable] or 0) + 1
		end
		eq(#spots, 51, "exactly the old loot slot count (38 in town + 13 in Forest Cabin)")
		for name, count in expected do
			eq(actual[name], count, name .. " roll count")
		end
		for name in actual do
			check(expected[name] ~= nil, "unexpected loot table " .. name)
		end

		local matched, issues = ContainerRules.match(townManifest.containers, spots)
		eq(#issues, 0, table.concat(issues, "; "))
		local roomQuotas = {
			House_Maple = 1,
			House_Ashford = 1,
			House_Corner = 1,
			House_Willow = 2,
			House_Bell = 1,
			House_Elm1 = 1,
			House_Elm2 = 1,
			House_Elm3 = 1,
			StarliteDiner = 3,
			ToyShop = 2,
			HardwareStore = 3,
			SheriffOffice = 2,
			Church = 2,
			Funhouse = 2,
		}
		local floors = {}
		for roomName in roomQuotas do
			local roomFolder = assert(townRoot:FindFirstChild(roomName, true), roomName)
			floors[roomName] = assert(roomFolder:FindFirstChild("Floor"), roomName .. " floor")
		end
		for roomName in roomQuotas do
			if string.sub(roomName, 1, 6) == "House_" then
				local decor = assert(floors[roomName].Parent:FindFirstChild("Interior Details"), roomName .. " details")
				for _, furnishing in { "BedFrame", "KitchenTableTop", "ChairSeat", "EntryRunner", "PictureFrame" } do
					local prop = assert(decor:FindFirstChild(furnishing), roomName .. " " .. furnishing)
					check(prop.Anchored, roomName .. " furnishings stay anchored")
				end
			end
		end
		local toyEntry = assert(floors.ToyShop.Parent:FindFirstChild("Door"))
		for _, display in floors.ToyShop.Parent:GetChildren() do
			if display.Name == "DollPlinth" then
				local localX = toyEntry.CFrame:PointToObjectSpace(display.CFrame.Position).X
				check(math.abs(localX) - display.Size.X / 2 >= toyEntry.Size.X / 2, "toy displays clear the entrance")
			end
		end
		local wrapped = {}
		for index, placement in townManifest.containers do
			local spot = spots[assert(matched[index], `Slasher Town placement {index} has no loot spot`)]
			eq(placement.lootTable, nil, "container cannot override the underlying roll")
			local roomNameFound = nil
			for roomName, floor in floors do
				local localPoint = floor.CFrame:PointToObjectSpace(roblox.Vector3.new(spot.x, spot.y, spot.z))
				if math.abs(localPoint.X) < floor.Size.X / 2 and math.abs(localPoint.Z) < floor.Size.Z / 2 then
					check(roomNameFound == nil, "container is only in one building")
					roomNameFound = roomName
				end
			end
			if roomNameFound then
				check(placement.yaw ~= nil, roomNameFound .. " container faces into the room")
				wrapped[roomNameFound] = (wrapped[roomNameFound] or 0) + 1
			else
				check(
					(spot.x == -178 and spot.z == -166 and placement.type == "crate")
						or (spot.x == -144 and spot.z == 42 and placement.type == "crate")
						or (spot.x == -144 and spot.z == -60 and placement.type == "cash_box")
						or (spot.x == 140 and spot.z == 64 and placement.type == "cash_box")
						-- OT-334: Forest Cabin's own outdoor containers (region starts at x = 250).
						or spot.x > 250,
					"only the truck and OT-117 shelter containers are outdoors"
				)
			end
		end
		for roomName, count in roomQuotas do
			eq(wrapped[roomName], count, roomName .. " container count")
		end
		townRoot:Destroy()
	end)

	test("OT-114 Slasher Town indoor containers have support and clear front and drop points", function()
		local townRoot, townManifest = buildMapWithManifest("slasher_town")
		local _, spots = lootSpots(townRoot)
		local matched = ContainerRules.match(townManifest.containers, spots)
		local solids = {}
		for _, solid in townRoot.World:GetDescendants() do
			if solid:IsA("BasePart") and solid.CanCollide then
				table.insert(solids, solid)
			end
		end
		-- OT-334: Forest Cabin's containers stand on floors under Regions/forest_cabin.
		local forest = townRoot:FindFirstChild("Regions") and townRoot.Regions:FindFirstChild("forest_cabin")
		if forest then
			for _, solid in forest:GetDescendants() do
				if solid:IsA("BasePart") and solid.CanCollide then
					table.insert(solids, solid)
				end
			end
		end
		-- Local-space point tests account for the quarter-turned houses. This measures
		-- authored geometry, not the Studio raycast or a player's pathfinder.
		local function inside(solid, point)
			local p = solid.CFrame:PointToObjectSpace(point)
			local h = solid.Size / 2
			return math.abs(p.X) < h.X and math.abs(p.Y) < h.Y and math.abs(p.Z) < h.Z
		end
		for index, placement in townManifest.containers do
			if placement.yaw == nil then
				continue
			end -- the unchanged truck crate
			local spot = spots[assert(matched[index], `Slasher Town placement {index} has no loot spot`)]
			local supportY, supportName = -math.huge, nil
			for _, solid in solids do
				local top = solid.CFrame.Position.Y + solid.Size.Y / 2
				if
					top <= spot.y + 0.5
					and top > supportY
					and inside(solid, roblox.Vector3.new(spot.x, top - 0.025, spot.z))
				then
					supportY, supportName = top, solid.Name
				end
			end
			check(
				supportName == "Floor"
					or supportName == "Counter"
					or supportName == "VestryDesk"
					or supportName == "Shelter Floor"
					or (type(supportName) == "string" and string.find(supportName, "Top$", 1) ~= nil),
				`expected a proper support for {placement.type} at {spot.x},{spot.z}; got {supportName}`
			)
			local origin = roblox.CFrame.new(spot.x, supportY, spot.z)
				* roblox.CFrame.Angles(0, math.rad(placement.yaw), 0)
			local d = ContainerTypes.Types[placement.type].parts[1].size
			local function free(x, y, z, label)
				local p = origin:PointToWorldSpace(roblox.Vector3.new(x, y, z))
				for _, solid in solids do
					check(not inside(solid, p), `{placement.type} #{index} {label} intersects {solid.Name}`)
				end
			end
			for _, x in { -0.55, 0, 0.55 } do
				for _, depth in { 0.5, 1, 1.5 } do
					free(x, 0.35, -d[3] / 2 - depth, "front")
				end
			end
			for _, drop in ContainerRules.dropSlots(8, d[1], d[3]) do
				free(drop[1], 1.2, drop[2], "pickup")
			end
		end
		townRoot:Destroy()
	end)

	test("OT-114 Slasher Town interiors stay inside the existing map budget", function()
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		local budget = RaidMapBudget.build("slasher_town")
		eq(#RaidMapBudget.violations(budget), 0, "existing map limits")
		-- OT-334: the joined map adds Forest Cabin and stays under the 4,999 part cap.
		check(budget.parts > 2159 and budget.parts <= 4999, "inside the 4,999 part cap (including containers)")
		eq(budget.lights, 19, "no extra lights beyond the Forest Cabin campfire (OT-334)")
		eq(budget.neon, 29, "no extra Neon beyond Forest Cabin's 2 (OT-334)")
		-- Transparent count 122 -> 126: the 4 Butcher markers (OT-150: 1 spawn + 3 patrol points) are counted. Approved by the owner on Dec 8.
		-- OT-334: hidden point markers are built opaque (MapLoader hides them at load): 48 on the joined map.
		eq(budget.transparent, 48, "joined map transparent parts after the hidden markers are built opaque")
	end)

	test("OT-115 Forest Cabin interiors keep all loot odds and cover each enterable building", function()
		local forestRoot, forestManifest = buildMapWithManifest("forest_cabin")
		local _, spots = lootSpots(forestRoot)
		local expected = { cabin_cellar = 1, common_room = 6, rare_cache = 1, storage = 3, valuables = 2 }
		local actual = {}
		for _, spot in spots do
			actual[spot.lootTable] = (actual[spot.lootTable] or 0) + 1
		end
		eq(#spots, 13, "same number of loot spots")
		for source, count in expected do
			eq(actual[source], count, source .. " existing table count")
		end
		for source in actual do
			check(expected[source] ~= nil, "no extra loot table")
		end

		local matched, problems = ContainerRules.match(forestManifest.containers, spots)
		eq(#problems, 0, table.concat(problems, "; "))
		local byRoom = { Cabin = {}, Shed = {} }
		local interiorCount = 0
		local shells = { Cabin = forestRoot.World.Cabin.Floor, Shed = forestRoot.World.Shed.Floor }
		for index, placement in forestManifest.containers do
			local spot = spots[assert(matched[index], `container {index} has no assigned spot`)]
			eq(placement.lootTable, nil, "wrap only the original loot")
			check(placement.yaw ~= nil, "face the search into clear space")
			local roomName = nil
			for name, floor in shells do
				local p = floor.CFrame:PointToObjectSpace(roblox.Vector3.new(spot.x, spot.y, spot.z))
				if math.abs(p.X) < floor.Size.X / 2 and math.abs(p.Z) < floor.Size.Z / 2 then
					roomName = name
				end
			end
			-- Count the original rooms here; the dedicated OT-117 test covers outdoor shelter searches.
			if not roomName then
				continue
			end
			interiorCount += 1
			eq(byRoom[roomName][placement.type], nil, "no duplicate container type in this room")
			byRoom[roomName][placement.type] = spot.lootTable
		end
		eq(byRoom.Cabin.drawer, "common_room", "main room")
		eq(byRoom.Cabin.cabinet, "storage", "pantry")
		eq(byRoom.Cabin.safe, "cabin_cellar", "hatch-side cache")
		eq(byRoom.Shed.crate, "storage", "shed stock")
		eq(byRoom.Shed.toolbox, "storage", "shed bench")
		eq(interiorCount, 5, "three cabin searches and two shed searches")
		forestRoot:Destroy()
	end)

	test("OT-115 Forest Cabin staged furnishings preserve entrances and usable container faces", function()
		local forestRoot, forestManifest = buildMapWithManifest("forest_cabin")
		local _, spots = lootSpots(forestRoot)
		local matched = ContainerRules.match(forestManifest.containers, spots)
		local solids = {}
		for _, solid in forestRoot.World:GetDescendants() do
			if solid:IsA("BasePart") and solid.CanCollide then
				table.insert(solids, solid)
			end
		end
		local function inside(solid, pt)
			local p, h = solid.CFrame:PointToObjectSpace(pt), solid.Size / 2
			return math.abs(p.X) < h.X and math.abs(p.Y) < h.Y and math.abs(p.Z) < h.Z
		end
		local function clear(pt, label)
			for _, solid in solids do
				check(not inside(solid, pt), label .. " intersects " .. solid.Name)
			end
		end
		for _, roomName in { "Cabin", "Shed" } do
			local roomFolder = forestRoot.World[roomName]
			local floor = roomFolder.Floor
			local details = assert(roomFolder:FindFirstChild("Interior Details"), roomName .. " has furnishings")
			for _, elem in details:GetChildren() do
				check(elem.Anchored and not elem.CastShadow, roomName .. " dressing is anchored and shadow-free")
				if not elem.CanCollide then
					check(not elem.CanQuery and not elem.CanTouch, "trim stays out of casts")
				end
			end
			for _, x in { -2.5, 0, 2.5 } do
				for _, z in { 0, 2, 4.5, 6.5 } do
					for _, y in { 1.2, 4 } do
						clear(
							floor.CFrame:PointToWorldSpace(roblox.Vector3.new(x, y, -floor.Size.Z / 2 + z)),
							roomName .. " entry"
						)
					end
				end
			end
		end
		local interiorFloors = { forestRoot.World.Cabin.Floor, forestRoot.World.Shed.Floor }
		local facesChecked = 0
		for index, placement in forestManifest.containers do
			local spot = spots[assert(matched[index], `container {index} has no assigned spot`)]
			local indoors = false
			for _, floor in interiorFloors do
				if inside(floor, roblox.Vector3.new(spot.x, floor.CFrame.Position.Y, spot.z)) then
					indoors = true
					break
				end
			end
			if not indoors then
				continue
			end
			facesChecked += 1
			local supportY, supportName = -math.huge, nil
			for _, solid in solids do
				local top = solid.CFrame.Position.Y + solid.Size.Y / 2
				if
					top <= spot.y + 0.5
					and top > supportY
					and inside(solid, roblox.Vector3.new(spot.x, top - 0.025, spot.z))
				then
					supportY, supportName = top, solid.Name
				end
			end
			eq(
				supportName,
				if placement.type == "toolbox" then "ShedWorkbenchTop" else "Floor",
				"support under " .. placement.type
			)
			local origin = roblox.CFrame.new(spot.x, supportY, spot.z)
				* roblox.CFrame.Angles(0, math.rad(placement.yaw), 0)
			local d = ContainerTypes.Types[placement.type].parts[1].size
			for _, x in { -0.55, 0, 0.55 } do
				for _, depth in { 0.5, 1, 1.5 } do
					clear(
						origin:PointToWorldSpace(roblox.Vector3.new(x, 0.35, -d[3] / 2 - depth)),
						placement.type .. " search face"
					)
				end
			end
			for _, drop in ContainerRules.dropSlots(8, d[1], d[3]) do
				clear(
					origin:PointToWorldSpace(roblox.Vector3.new(drop[1], 1.2, drop[2])),
					placement.type .. " pickup point"
				)
			end
		end
		eq(facesChecked, 5, "check every original indoor search face")
		forestRoot:Destroy()
	end)

	test("OT-115 Forest Cabin interiors stay within mobile scene limits", function()
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		local budget = RaidMapBudget.build("forest_cabin")
		eq(#RaidMapBudget.violations(budget), 0, "existing limits stay unchanged")
		check(
			budget.parts > 1697 and budget.parts <= 1697 + 803,
			"budget includes the dressed container geometry (OT-269 outer ring)"
		)
		eq(budget.lights, 1, "campfire is the only light")
		eq(budget.neon, 2, "no new Neon")
		eq(budget.transparent, 49, "no new transparent parts (47 + the two OT-209 rift zones)")
	end)

	test("OT-116 Dust Creek interiors stock every venue without changing the loot tables", function()
		local dustRoot, dustManifest = buildMapWithManifest("dust_creek")
		local markers, spots = lootSpots(dustRoot)
		local expected = {
			dc_bank = 2,
			dc_boot = 2,
			dc_church = 2,
			dc_depot = 4,
			dc_mine = 2,
			dc_saloon = 4,
			dc_sheriff = 2,
			dc_water = 2,
		}
		local actual = {}
		for _, spot in spots do
			actual[spot.lootTable] = (actual[spot.lootTable] or 0) + 1
		end
		eq(#spots, 20, "existing loot marker count")
		for source, count in expected do
			eq(actual[source], count, source .. " roll count")
		end
		for source in actual do
			check(expected[source] ~= nil, "no extra loot table")
		end

		local roster = {
			Saloon = { cash_box = "dc_saloon", drawer = "dc_saloon", cabinet = "dc_saloon" },
			Bank = { cash_box = "dc_bank", safe = "dc_bank" },
			Sheriff = { cash_box = "dc_sheriff", locker = "dc_sheriff" },
			Depot = { cash_box = "dc_depot", locker = "dc_depot" },
			["Freight Shed"] = { crate = "dc_depot" },
			Church = { cash_box = "dc_church", crate = "dc_church" },
			["Mine Entrance"] = { toolbox = "dc_mine", crate = "dc_mine" },
			["Pump Hut"] = { toolbox = "dc_water" },
			["Water Tower"] = { toolbox = "dc_water" },
		}
		local match, issues = ContainerRules.match(dustManifest.containers, spots)
		eq(#issues, 0, table.concat(issues, "; "))
		local exteriorShelters = dustRoot:FindFirstChild("Open Area Shelters")
		local originalCount = 0
		for index, placement in dustManifest.containers do
			local spotIndex = assert(match[index], `Dust Creek container {index} needs a marker`)
			local markerPart = markers[spotIndex]
			eq(placement.lootTable, nil, "never override a table")
			-- OT-117 verifies the new outdoor venues separately. The existing repair
			-- toolbox stays in this roster, with its marker still under Water Tower.
			if exteriorShelters and markerPart:IsDescendantOf(exteriorShelters) then
				continue
			end
			originalCount += 1
			local venue = markerPart.Parent.Name
			local list = assert(roster[venue], "unlisted original venue " .. venue)
			eq(list[placement.type], spots[spotIndex].lootTable, venue .. " wraps its original table")
			if venue ~= "Water Tower" then
				check(placement.yaw ~= nil, "interior search faces are explicit")
			end
			list[placement.type] = nil
		end
		eq(originalCount, 16, "15 indoors and the original repair toolbox")
		for venue, list in roster do
			eq(next(list), nil, venue .. " is fully stocked")
		end
		dustRoot:Destroy()
	end)

	test("OT-116 Dust Creek furniture preserves doorway paths and container search points", function()
		local dustRoot, dustManifest = buildMapWithManifest("dust_creek")
		local markers, spots = lootSpots(dustRoot)
		local exteriorShelters = dustRoot:FindFirstChild("Open Area Shelters")
		local match = ContainerRules.match(dustManifest.containers, spots)
		local solids, supportSurfaces = {}, {}
		for _, elem in dustRoot:GetDescendants() do
			if elem:IsA("BasePart") and elem.Transparency < 0.95 then
				if elem.CanCollide then
					table.insert(solids, elem)
				end
				if elem.CanCollide or elem.CanQuery then
					table.insert(supportSurfaces, elem)
				end
			end
		end
		local function inside(solid, pt)
			local q, half = solid.CFrame:PointToObjectSpace(pt), solid.Size / 2
			return math.abs(q.X) < half.X and math.abs(q.Y) < half.Y and math.abs(q.Z) < half.Z
		end
		local function clear(pt, label)
			for _, solid in solids do
				check(not inside(solid, pt), label .. " intersects " .. solid.Name)
			end
		end
		-- Sample the inside of the openings, beyond the authored leaves in their closed pose.
		for _, route in
			{
				{ -68, 10.0, 0, 1, "saloon front" },
				{ -52.8, 23, -1, 0, "saloon side" },
				{ 37, 36.0, 0, 1, "bank front" },
				{ 30, 58, 0, -1, "bank rear" },
				{ 49, 48, 1, 0, "vault" },
				{ -108, -69.2, 0, 1, "sheriff front" },
				{ -90.5, -55, -1, 0, "sheriff side" },
				{ 130, -36.7, 0, 1, "depot" },
				{ 158, -25.2, 0, 1, "freight shed" },
				{ -115, 39.3, 0, 1, "chapel" },
				{ -111, 60.5, 0, 1, "vestry" },
				{ 125, 129, 0, 1, "mine" },
				{ -139, 95.8, 0, 1, "pump hut" },
			}
		do
			for _, offset in { -1.55, 0, 1.55 } do
				for _, height in { 0.9, 2.7 } do
					clear(
						roblox.Vector3.new(route[1] - route[4] * offset, height, route[2] + route[3] * offset),
						route[5]
					)
				end
			end
		end
		local checkedInteriors = 0
		for index, placement in dustManifest.containers do
			local i = assert(match[index], `Dust Creek container {index} has no spot`)
			local markerPart = markers[i]
			if
				markerPart.Parent.Name == "Water Tower"
				or (exteriorShelters and markerPart:IsDescendantOf(exteriorShelters))
			then
				continue -- outdoor faces instead belong to OT-117
			end
			checkedInteriors += 1
			local spot = spots[i]
			local supportY, supportName = -math.huge, nil
			for _, solid in supportSurfaces do
				local top = solid.CFrame.Position.Y + solid.Size.Y / 2
				if
					top <= spot.y + 0.5
					and top > supportY
					and inside(solid, roblox.Vector3.new(spot.x, top - 0.025, spot.z))
				then
					supportY, supportName = top, solid.Name
				end
			end
			check(
				supportName == "Plank Floor" or (supportName and string.match(supportName, " Top$")),
				"solid support under " .. placement.type
			)
			local origin = roblox.CFrame.new(spot.x, supportY, spot.z)
				* roblox.CFrame.Angles(0, math.rad(placement.yaw), 0)
			local d = ContainerTypes.Types[placement.type].parts[1].size
			for _, x in { -0.55, 0, 0.55 } do
				for _, depth in { 0.5, 1, 1.5 } do
					clear(
						origin:PointToWorldSpace(roblox.Vector3.new(x, 0.35, -d[3] / 2 - depth)),
						placement.type .. " front"
					)
				end
			end
			for _, drop in ContainerRules.dropSlots(8, d[1], d[3]) do
				clear(origin:PointToWorldSpace(roblox.Vector3.new(drop[1], 1.2, drop[2])), placement.type .. " pickup")
			end
		end
		eq(checkedInteriors, 15, "covers every original indoor search face")
		dustRoot:Destroy()
	end)

	test("OT-116 Dust Creek interiors leave the original mobile limits unchanged", function()
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		-- OT-144: Dust Creek's own region row (its parts plus shared parts), not the whole map,
		-- which now also holds Rust Junction.
		local map, builtManifest = RaidMapBudget.buildMap("dust_creek")
		local budget = RaidMapBudget.build("dust_creek")
		for _, row in RaidMapBudget.regions(map, builtManifest) do
			if row.id == "dust_creek" then
				budget = table.clone(budget)
				budget.parts, budget.lights = row.stats.parts, row.stats.lights
				budget.neon, budget.transparent = row.stats.neon, row.stats.transparent
			end
		end
		map:Destroy()
		eq(#RaidMapBudget.violations(budget), 0, "map budget")
		check(budget.parts > 2639 and budget.parts <= 2639 + 700, "part allowance includes the searchable containers")
		eq(budget.lights, 10, "same lights")
		eq(budget.neon, 10, "same Neon")
		eq(budget.transparent, 52, "same transparent parts (plus the four OT-210 rift zones)")
	end)

	test("OT-112 every horror keepsake uses a distinct grounded override within the pickup budget", function()
		local ids = {
			cassette_tape = "Blue Cassette Shell",
			carnival_token = "Stamped Rim",
			bramble_knot = "Crossed Root",
			wisp_glass = "Pale Glass Facet",
			gnawed_button = "Loose Thread",
			porcelain_doll = "Porcelain Face",
			polaroid_photo = "Blue Image Panel",
			antique_locket = "Pointed Gilt Heart",
			music_box = "Raised Lid",
			carnival_ticket_stub = "Torn Stub",
			faded_playbill = "Folded Corner",
			porcelain_fragment = "Irregular Shard Tip",
			unmarked_vhs_tape = "VHS Case",
			cursed_charm = "Teal Charm Stone",
			vigil_tonic = "Mint Medical Label",
		}
		local modelsSeen = {}
		for id, landmark in ids do
			local item = assert(ItemDb.get(id), id .. " exists")
			local spec, colors, source = LootModels.specFor(item)
			eq(source, "override", id .. " uses its authored props")
			eq(spec, LootModels.Overrides[id], id .. " does not alias another model")
			check(not modelsSeen[spec], id .. " has its own geometry")
			modelsSeen[spec] = true
			check(#spec >= 3 and #spec <= LootModels.MaxParts, id .. " at most six model parts")
			check(#spec + 2 <= LootModels.MaxPickupParts, id .. " leaves room for the invisible root and ring")
			check(colors and #colors.main == 3 and #colors.accent == 3, id .. " has both icon colours")
			local problems = PropBuilder.problems(spec, { main = true, accent = true })
			eq(#problems, 0, id .. ": " .. table.concat(problems, "; "))
			local centre, dimensions = PropBuilder.bounds(spec)
			local bottom = centre[2] - dimensions[2] / 2
			check(math.abs(bottom) < 0.02 and dimensions[2] <= 2.2, id .. " rests on local ground and stays low")
			check(math.max(dimensions[1], dimensions[3]) >= dimensions[2], id .. " lies flat")
			local feature = false
			for _, part in spec do
				feature = feature or part.name == landmark
				check(part.material ~= "Neon" and (part.transparency or 0) == 0, id .. " is opaque with no Neon")
				local mid, extent = PropBuilder.bounds({ part })
				check(mid[2] - extent[2] / 2 >= -0.015, `{id}.{part.name} does not sink below the ground`)
			end
			check(feature, id .. " keeps its signature icon feature")
		end
	end)

	test("OT-112 the vigil tonic has a flat medical label and cross rather than a bottle silhouette", function()
		local spec = LootModels.Overrides.vigil_tonic
		local parts = {}
		for _, part in spec do
			parts[part.name] = part
		end
		local body = assert(parts["Square Medical Ampoule"], "flat ampoule")
		local label = assert(parts["Mint Medical Label"], "label")
		local vertical = assert(parts["Medical Cross Long"], "long cross stroke")
		local horizontal = assert(parts["Medical Cross Short"], "short cross stroke")
		check(body.size[2] < body.size[1] and body.size[2] < body.size[3], "vial lies on its broad side")
		eq(vertical.pos[1], horizontal.pos[1], "vertical and horizontal marks intersect")
		eq(vertical.pos[3], horizontal.pos[3], "the medical cross is centred")
		eq(vertical.pos[1], label.pos[1], "cross is on the label")
		eq(horizontal.pos[3], label.pos[3], "cross is on the label")
		check(vertical.pos[2] > label.pos[2] and horizontal.pos[2] > label.pos[2], "cross faces up")
		check(
			vertical.size[3] > vertical.size[1] and horizontal.size[1] > horizontal.size[3],
			"cross uses two directions"
		)
	end)

	test("OT-118 every container has a registered opening sound and the hooks have uploaded ids", function()
		local expected = {
			drawer = "container_open_wood",
			cabinet = "container_open_wood",
			crate = "container_open_wood",
			locker = "container_open_metal",
			toolbox = "container_open_metal",
			fridge = "container_open_metal",
			safe = "container_safe_unlock",
			cash_box = "container_open_metal",
		}
		for key, def in ContainerTypes.Types do
			eq(def.sound, expected[key], key .. " opening sound")
			check(def.sound == nil or Sounds[def.sound] ~= nil, key .. " sound is registered")
		end
		local files: { [string]: boolean } = {}
		local dir = GAME .. "/art/sfx/"
		for _, name in fs.readDir(dir) do
			files[name] = true
		end
		for _, key in { "container_open_wood", "container_open_metal", "container_safe_unlock", "container_rummage" } do
			local cue = assert(Sounds[key], key .. " registered")
			check(type(cue.id) == "number" and cue.id > 0, key .. " has an uploaded id")
			eq(cue.name, "Extract SFX " .. key .. " (procedural)", key .. ": display name")
			eq(cue.category, "world", key .. ": world category")
			check(cue.volume > 0 and cue.volume <= 0.4, key .. " volume is restrained")
			eq(cue.looped, key == "container_rummage", key .. " loop mode")
			local file = key .. ".ogg"
			check(files[file], file .. " is missing")
			local audio = fs.readFile(dir .. file)
			check(#audio <= 150000 and string.sub(audio, 1, 4) == "OggS", file .. ": must be a small Ogg file")
		end
		local source = fs.readFile(GAME .. "/shared/src/server/Containers.luau")
		check(
			string.find(source, 'SoundFx.play(box.def.sound or "door_creak", body)', 1, true),
			"server delegates the opening sound"
		)
	end)

	test("OT-118 search wobble cleanup exactly restores local appearance without writing server poses", function()
		local stub: any = {}
		stub.WaitForChild = function()
			return stub
		end
		local env = table.clone(buildEnv)
		env.game = {
			GetService = function()
				return stub
			end,
		}
		env.require = function()
			return stub
		end
		local ContainerFx = loadModule(GAME .. "/shared/src/client/ContainerFx.luau", env)
		local pose = roblox.CFrame.new(3, 2, -6) * roblox.CFrame.Angles(0, math.pi / 2, 0)
		local target = ContainerFx.wobbleTarget(pose)
		local _, angle = pose:ToObjectSpace(target):ToAxisAngle()
		check((target.Position - pose.Position).Magnitude < 0.1 and math.deg(angle) <= 4, "shake limits")
		local parent = {}
		local copy: any = {
			Parent = parent,
			CFrame = pose,
			ClearAllChildren = function(self)
				self.childrenCleared = true
			end,
			Destroy = function(self)
				self.Parent = nil
			end,
		}
		local original: any = {
			Parent = parent,
			CFrame = pose,
			Archivable = true,
			LocalTransparencyModifier = 0.22,
			Clone = function()
				return copy
			end,
		}
		local ghost = assert(ContainerFx.copyPart(original, parent), "local part copied")
		check(ghost.copy == copy and ghost.source == original, "separate originals and fx parts")
		check(
			copy.childrenCleared
				and copy.Anchored
				and not copy.CanCollide
				and not copy.CanQuery
				and not copy.CanTouch
				and not copy.CastShadow,
			"copy is inert and cannot own a prompt"
		)
		eq(original.LocalTransparencyModifier, 1, "closed part hidden only locally")
		copy.CFrame = target
		local cancelled, destroyed = false, false
		ghost.tween = {
			Cancel = function()
				cancelled = true
			end,
			Destroy = function()
				destroyed = true
			end,
		}
		local tracked = { ghost }
		ContainerFx.restore(tracked)
		check(cancelled and destroyed and copy.Parent == nil and #tracked == 0, "release destroys transient objects")
		eq(original.LocalTransparencyModifier, 0.22, "saved local transparency restored")
		eq(original.CFrame, pose, "closed pose is unchanged exactly")

		local again = assert(ContainerFx.copyPart(original, parent), "second local part copied")
		local authoritativeOpen = pose * roblox.CFrame.Angles(0, math.rad(100), 0)
		original.CFrame = authoritativeOpen
		ContainerFx.restore({ again })
		eq(original.CFrame, authoritativeOpen, "release cannot close a part that the server just opened")

		local dust, full = ContainerFx.flags("minimal")
		check(not dust and not full, "minimal disables the effect")
		dust, full = ContainerFx.flags("low")
		check(dust and not full, "low uses dust only")
		dust, full = ContainerFx.flags("medium")
		check(dust and full, "medium permits other cues")
		local dims = roblox.Vector3.new(2.4, 3, 2)
		check(
			ContainerFx.isInFront(pose, dims, pose:PointToWorldSpace(roblox.Vector3.new(0, -2.5, -3))),
			"raised-box drop in front"
		)
		check(not ContainerFx.isInFront(pose, dims, pose:PointToWorldSpace(roblox.Vector3.new(0, 0, 1))), "behind box")
		check(
			not ContainerFx.isInFront(pose, dims, pose:PointToWorldSpace(roblox.Vector3.new(8, 0, -2))),
			"other side of room"
		)
		local pivot = roblox.Vector3.new(3, 1, -6)
		local small = ContainerFx.pickupPose(pivot, pose, 0.68)
		check(
			(small.Position - pivot).Magnitude < (pose.Position - pivot).Magnitude and small.Rotation == pose.Rotation,
			"model-only pop preserves orientation"
		)
	end)

	test("OT-118 failing ContainerFx is isolated after the HUD and HitFx in each raid", function()
		for _, mapId in mapDirs do
			local calls = {}
			local node: any = {}
			node.Parent = node
			node.WaitForChild = function(_, name)
				return setmetatable({ moduleName = name }, { __index = node })
			end
			local env = {
				script = node,
				pcall = pcall,
				warn = function(msg)
					table.insert(calls, msg)
				end,
				require = function(ref)
					local name = ref.moduleName
					return {
						start = function()
							table.insert(calls, name)
							if name == "ContainerFx" then
								error("forced container failure")
							end
						end,
					}
				end,
			}
			loadModule(MAPS_DIR .. "/" .. mapId .. "/src/client/Main.client.luau", env)
			eq(calls[2], "RaidHud", mapId .. " HUD first")
			eq(calls[3], "HitFx", mapId .. " hit feedback before container effects")
			eq(calls[4], "ContainerFx", mapId .. " attempts container effects")
			check(string.find(calls[5], "[EX] container search effects failed", 1, true), mapId .. " only warns")
			eq(calls[6], "WorldFx", mapId .. " remaining local effects are not stopped")
		end
	end)

	test("OT-113 western and faction pickups have individual grounded overrides", function()
		local signature = {
			saloon_token = "Crescent Stamp",
			coyote_charm = "Pointed Muzzle",
			trail_badge = "Teal Trail Seal",
			engraved_spurs = "Brass Spur Rowel",
			trail_canteen = "Worn Strap Left",
			moonwell_draught = "Moon Label Crescent",
			zip_soda = "Ring Pull Tab",
			road_rations = "Paper Ration Label",
		}
		local checkedModels = {}
		for id, key in signature do
			local item = assert(ItemDb.get(id), id .. " exists")
			local spec, colors, source = LootModels.specFor(item)
			eq(source, "override", id .. " does not use a template")
			eq(spec, LootModels.Overrides[id], id .. " resolves to its own model")
			check(not checkedModels[spec], id .. " does not alias another model")
			checkedModels[spec] = true
			check(colors and #colors.main == 3 and #colors.accent == 3, id .. " has icon colors")
			check(#spec <= LootModels.MaxParts and #spec + 2 <= LootModels.MaxPickupParts, id .. " mobile part budget")
			local problems = PropBuilder.problems(spec, { main = true, accent = true })
			eq(#problems, 0, id .. " " .. table.concat(problems, "; "))
			local center, extent = PropBuilder.bounds(spec)
			check(math.abs(center[2] - extent[2] / 2) < 0.02, id .. " is grounded")
			check(extent[2] <= 2.2 and extent[2] <= math.max(extent[1], extent[3]), id .. " lies low on one side")
			local feature = false
			for _, atom in spec do
				feature = feature or atom.name == key
				check(atom.material ~= "Neon" and (atom.transparency or 0) == 0, id .. " remains opaque and unlit")
			end
			check(feature, id .. " keeps its signature detail")
		end
	end)

	test("OT-113 trade and drink props have separate icon silhouettes", function()
		local function named(id)
			local partNames = {}
			for _, atom in LootModels.Overrides[id] do
				partNames[atom.name] = atom
			end
			return partNames
		end
		local token = named("saloon_token")
		eq(token["Brass Trade Rim"].shape, "Cylinder", "flat stamped token")
		eq(token["Brass Trade Rim"].rot[3], 90, "token's face points up")
		check(token["Crescent Stamp"] and token["Crescent Cutout"], "crescent on the brass face")

		local can = named("zip_soda")
		eq(can["Pink Soda Can Body"].shape, "Cylinder", "lightweight aluminum can")
		eq(can["Pink Soda Can Body"].rot[2], 90, "soda can lies on its side")
		check(
			can["Ring Pull Tab"] and can["Bolt Top Stroke"] and can["Bolt Bottom Stroke"],
			"soda has a pull tab and bright label"
		)

		local canteen = named("trail_canteen")
		check(
			canteen["Worn Strap Left"] and canteen["Worn Strap Right"] and canteen["Water Drop Mark"],
			"flat water canteen with straps"
		)
		check(named("moonwell_draught")["Moon Label Crescent"], "the elixir has a moon-shaped label")
	end)

	test("OT-111 the twelve stylized game pickups use valid, grounded individual models", function()
		local visualKey = {
			crowbar = "Blunt Hook Tip",
			nail_bat = "Toy Bat Barrel",
			machete = "Broad Pale Profile",
			fire_axe = "Signal Red Axe Head",
			ritual_dagger = "Purple Diamond Silhouette",
			sexton_spade = "Pale Spade Scoop",
			oath_blade = "Gold Oath Guard",
			arc_cutter = "Cyan Core Plate",
			squeak_mallet = "Pink Inflatable Head",
			road_hook = "Rounded Hook End",
			prospectors_pick = "Pick Head Center",
			neon_baton = "Matte Violet Light Strip",
		}
		local uniqueArt = {}
		for id, key in visualKey do
			local item = assert(ItemDb.get(id), id .. " exists")
			local spec, colors, source = LootModels.specFor(item)
			eq(source, "override", id .. " source")
			eq(spec, LootModels.Overrides[id], id .. " independent override")
			check(not uniqueArt[spec], id .. " reuses another model")
			uniqueArt[spec] = true
			check(colors and #colors.main == 3 and #colors.accent == 3, id .. " palette defined")
			check(#spec <= LootModels.MaxParts and #spec + 2 <= LootModels.MaxPickupParts, id .. " part cap")
			local issues = PropBuilder.problems(spec, { main = true, accent = true })
			eq(#issues, 0, id .. ": " .. table.concat(issues, "; "))
			local center, extent = PropBuilder.bounds(spec)
			local foot = center[2] - extent[2] / 2
			local width = math.max(extent[1], extent[3])
			check(
				foot >= -0.03 and foot <= 0.06 and width <= 3.2 and extent[2] < width,
				id .. " lies flat within the footprint limit"
			)
			local hasLandmark = false
			for _, atom in spec do
				hasLandmark = hasLandmark or atom.name == key
				check(
					atom.material ~= "Neon" and (atom.transparency or 0) <= 0.3,
					id .. " is not emissive or highly transparent"
				)
				check(type(atom.color) == "string", id .. " uses the shared palette")
			end
			check(hasLandmark, id .. " keeps its signature silhouette or color accent")
		end
	end)

	test("OT-117 Forest Cabin shelters are supported, searchable, and clear of raid markers", function()
		local forestRoot, forestManifest = buildMapWithManifest("forest_cabin")
		local _, spots = lootSpots(forestRoot)
		local expected = { cabin_cellar = 1, common_room = 6, rare_cache = 1, storage = 3, valuables = 2 }
		local actual = {}
		for _, spot in spots do
			actual[spot.lootTable] = (actual[spot.lootTable] or 0) + 1
		end
		eq(#spots, 13, "no added outdoor loot slots")
		for lootTable, count in expected do
			eq(actual[lootTable], count, lootTable .. " roll count")
		end
		for lootTable in actual do
			check(expected[lootTable] ~= nil, "no unexpected table")
		end

		local pack = assert(forestRoot.World:FindFirstChild("Open Area Shelters"), "shelter group")
		local wanted = {
			["Camp Canvas Lean-to"] = { crate = "common_room", safe = "valuables" },
			["Western Hunter Blind"] = { safe = "valuables" },
			["Northern Ranger Lookout"] = { locker = "common_room" },
			["South Trail Woodshed"] = { crate = "common_room" },
		}
		eq(#pack:GetChildren(), 4, "four shelters")
		local floors = {}
		local solids = {}
		for _, elem in forestRoot.World:GetDescendants() do
			if elem:IsA("BasePart") and elem.CanCollide then
				table.insert(solids, elem)
			end
		end
		for name in wanted do
			local shelter = assert(pack:FindFirstChild(name), name .. " shelter exists")
			local deck = assert(shelter:FindFirstChild("Shelter Floor"), name .. " floor")
			floors[name] = deck
			local roofs, posts = 0, 0
			for _, elem in shelter:GetChildren() do
				check(elem:IsA("BasePart") and elem.Anchored, name .. " anchored primitives")
				if string.find(elem.Name, "Shelter Roof", 1, true) then
					roofs += 1
				end
				if elem.Name == "Roof Post" then
					posts += 1
					local bottom = elem.CFrame.Position.Y - elem.Size.Y / 2
					check(
						math.abs(bottom - (deck.CFrame.Position.Y + deck.Size.Y / 2)) < 0.03,
						name .. " post sits on floor"
					)
				end
				local half = elem.Size / 2
				local cf = elem.CFrame
				local xr, yr, zr = cf.RightVector, cf.UpVector, cf.LookVector
				local rx = math.abs(xr.X) * half.X + math.abs(yr.X) * half.Y + math.abs(zr.X) * half.Z
				local rz = math.abs(xr.Z) * half.X + math.abs(yr.Z) * half.Y + math.abs(zr.Z) * half.Z
				for _, markerPart in forestRoot.Markers:GetChildren() do
					if markerPart:IsA("BasePart") and not markerPart:HasTag("EX_LootSpawn") then
						local at = markerPart.CFrame.Position - cf.Position
						local dx = math.max(0, math.abs(at.X) - rx - markerPart.Size.X / 2)
						local dz = math.max(0, math.abs(at.Z) - rz - markerPart.Size.Z / 2)
						check(dx * dx + dz * dz >= 4 - 0.01, name .. " clears " .. markerPart.Name)
					end
				end
			end
			check(roofs >= 1 and posts == 4, name .. " has a real roof on four supports")
			local front = deck.CFrame:PointToWorldSpace(roblox.Vector3.new(0, 1.8, -deck.Size.Z / 2 + 0.45))
			for _, solid in solids do
				local hit, h = solid.CFrame:PointToObjectSpace(front), solid.Size / 2
				check(
					not (math.abs(hit.X) < h.X and math.abs(hit.Y) < h.Y and math.abs(hit.Z) < h.Z),
					name .. " entry stays open"
				)
			end
		end

		local matched, issues = ContainerRules.match(forestManifest.containers, spots)
		eq(#issues, 0, table.concat(issues, "; "))
		local sheltered = 0
		for i, placement in forestManifest.containers do
			local spot = spots[assert(matched[i], `container {i} matched a slot`)]
			eq(placement.lootTable, nil, "no placement overrides a loot table")
			for name, deck in floors do
				local p = deck.CFrame:PointToObjectSpace(roblox.Vector3.new(spot.x, spot.y, spot.z))
				if math.abs(p.X) < deck.Size.X / 2 and math.abs(p.Z) < deck.Size.Z / 2 then
					sheltered += 1
					eq(wanted[name][placement.type], spot.lootTable, name .. " wraps the original roll table")
					wanted[name][placement.type] = nil
					local d = ContainerTypes.Types[placement.type].parts[1].size
					local base = roblox.CFrame.new(spot.x, deck.CFrame.Position.Y + deck.Size.Y / 2, spot.z)
						* roblox.CFrame.Angles(0, math.rad(placement.yaw), 0)
					for _, drop in ContainerRules.dropSlots(8, d[1], d[3]) do
						local q = base:PointToWorldSpace(roblox.Vector3.new(drop[1], 1.2, drop[2]))
						for _, solid in solids do
							local at, h = solid.CFrame:PointToObjectSpace(q), solid.Size / 2
							check(
								not (math.abs(at.X) < h.X and math.abs(at.Y) < h.Y and math.abs(at.Z) < h.Z),
								name .. " pickup is not trapped"
							)
						end
					end
				end
			end
		end
		eq(sheltered, 5, "five searches across four shelters")
		eq(#forestManifest.containers, 5 + sheltered, "no undesignated outdoor searches")
		for name, list in wanted do
			eq(next(list), nil, name .. " has every planned search")
		end
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		local stats = RaidMapBudget.build("forest_cabin")
		eq(#RaidMapBudget.violations(stats), 0, "existing limits pass")
		check(stats.parts <= 1766 + 734, "shelter part budget (OT-269 outer ring)")
		eq(stats.lights, 1, "no new lights")
		eq(stats.neon, 2, "no new Neon")
		eq(stats.transparent, 49, "no new transparent parts (47 + the two OT-209 rift zones)")
		forestRoot:Destroy()
	end)

	test("OT-117 Dust Creek shelters cover original searches without blocking routes", function()
		local dustRoot, dustManifest = buildMapWithManifest("dust_creek")
		local _, spots = lootSpots(dustRoot)
		local counts = {}
		for _, spot in spots do
			counts[spot.lootTable] = (counts[spot.lootTable] or 0) + 1
		end
		local expected = {
			dc_bank = 2,
			dc_boot = 2,
			dc_church = 2,
			dc_depot = 4,
			dc_mine = 2,
			dc_saloon = 4,
			dc_sheriff = 2,
			dc_water = 2,
		}
		eq(#spots, 20, "no extra slots")
		for key, count in expected do
			eq(counts[key], count, key .. " roll count")
		end
		for key in counts do
			check(expected[key] ~= nil, "no other table")
		end

		local pack = assert(dustRoot:FindFirstChild("Open Area Shelters"), "outdoor shelter group")
		local sites = {
			["Prospector Repair Shack"] = { kind = "toolbox", loot = "dc_water", height = 1.52, yaw = 0 },
			["Boot Hill Tool Hut"] = { kind = "toolbox", loot = "dc_boot", height = 0.22, yaw = 0 },
			["Stagecoach Layby"] = { kind = "crate", loot = "dc_boot", height = 0.19, yaw = 180 },
		}
		eq(#pack:GetChildren(), 3, "three shelters")
		local blockers, protected = {}, {}
		for _, elem in dustRoot:GetDescendants() do
			if elem:IsA("BasePart") then
				if elem.CanCollide then
					table.insert(blockers, elem)
				end
				if
					elem:HasTag("EX_RaidSpawn")
					or elem:HasTag("EX_Extract")
					or elem:HasTag("EX_Hazard")
					or elem:HasTag("EX_KillerSpawn")
					or elem:HasTag("EX_MobSpawn")
					or elem:HasTag("EX_PatrolPoint")
				then
					table.insert(protected, elem)
				end
			end
		end
		local function clear(point, label)
			for _, blocker in blockers do
				local q, h = blocker.CFrame:PointToObjectSpace(point), blocker.Size / 2
				check(
					not (math.abs(q.X) < h.X and math.abs(q.Y) < h.Y and math.abs(q.Z) < h.Z),
					label .. " hits " .. blocker.Name
				)
			end
		end
		local floors = {}
		for name, profile in sites do
			local shelter = assert(pack:FindFirstChild(name), name)
			local deck = assert(shelter:FindFirstChild("Shelter Floor"), name .. " has a floor")
			floors[name] = deck
			local roof, posts = 0, 0
			for _, elem in shelter:GetChildren() do
				check(elem:IsA("BasePart") and elem.Anchored, name .. " has anchored pieces")
				if string.find(elem.Name, "Shelter Roof", 1, true) then
					roof += 1
				end
				if elem.Name == "Roof Post" then
					posts += 1
					check(
						math.abs(elem.CFrame.Position.Y - elem.Size.Y / 2 - (deck.CFrame.Position.Y + deck.Size.Y / 2))
							< 0.02,
						name .. " post is supported"
					)
				end
				local cf, h = elem.CFrame, elem.Size / 2
				local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
				local rx = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z
				local rz = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
				for _, markerPart in protected do
					local delta = markerPart.CFrame.Position - cf.Position
					local dx = math.max(0, math.abs(delta.X) - rx - markerPart.Size.X / 2)
					local dz = math.max(0, math.abs(delta.Z) - rz - markerPart.Size.Z / 2)
					check(dx * dx + dz * dz >= 16 - 0.01, name .. " stays away from " .. markerPart.Name)
				end
			end
			check(roof >= 1 and posts == 4, name .. " has a supported roof")
			eq(profile.yaw, if name == "Stagecoach Layby" then 180 else 0, name .. " approach")
			for _, x in { -1.5, 0, 1.5 } do
				clear(
					deck.CFrame:PointToWorldSpace(roblox.Vector3.new(x, 1.45, -deck.Size.Z / 2 + 0.45)),
					name .. " entry"
				)
			end
		end

		local matches, issues = ContainerRules.match(dustManifest.containers, spots)
		eq(#issues, 0, table.concat(issues, "; "))
		local sheltered = 0
		for index, placement in dustManifest.containers do
			local spot = spots[assert(matches[index], "container matches an original slot")]
			eq(placement.lootTable, nil, "no custom table")
			for name, deck in floors do
				local p = deck.CFrame:PointToObjectSpace(roblox.Vector3.new(spot.x, spot.y, spot.z))
				if math.abs(p.X) < deck.Size.X / 2 and math.abs(p.Z) < deck.Size.Z / 2 then
					local profile = assert(sites[name], "one search in " .. name)
					sites[name] = nil
					sheltered += 1
					eq(placement.type, profile.kind, name .. " container type")
					eq(spot.lootTable, profile.loot, name .. " original roll table")
					eq(placement.yaw, profile.yaw, name .. " faces the entry")
					if name == "Prospector Repair Shack" then
						eq(spot.x, -158, "legacy repair x")
						eq(spot.z, 87, "legacy repair z")
					end
					local d = ContainerTypes.Types[placement.type].parts[1].size
					local base = roblox.CFrame.new(spot.x, profile.height, spot.z)
						* roblox.CFrame.Angles(0, math.rad(placement.yaw), 0)
					for _, drop in ContainerRules.dropSlots(8, d[1], d[3]) do
						clear(base:PointToWorldSpace(roblox.Vector3.new(drop[1], 1.2, drop[2])), name .. " pickup")
					end
				end
			end
		end
		eq(sheltered, 3, "exactly three covered searches")
		eq(#dustManifest.containers, 18, "15 indoors and three shelters")
		eq(next(sites), nil, "no empty shelters")
		local RaidMapBudget = luau.load(fs.readFile(GAME .. "/tools/map_budget.luau"))("module")
		-- OT-144: Dust Creek's own region row (its parts plus shared parts), not the whole map,
		-- which now also holds Rust Junction.
		local map, builtManifest = RaidMapBudget.buildMap("dust_creek")
		local stats = RaidMapBudget.build("dust_creek")
		for _, row in RaidMapBudget.regions(map, builtManifest) do
			if row.id == "dust_creek" then
				stats = table.clone(stats)
				stats.parts, stats.lights = row.stats.parts, row.stats.lights
				stats.neon, stats.transparent = row.stats.neon, row.stats.transparent
			end
		end
		map:Destroy()
		eq(#RaidMapBudget.violations(stats), 0, "existing limits")
		check(stats.parts <= 2792 + 500, "shelter part allowance (OT-271 outer ring)")
		eq(stats.lights, 10, "no new lights")
		eq(stats.neon, 10, "no new Neon")
		eq(stats.transparent, 52, "no new transparent parts (bar the four OT-210 rift zones)")
		dustRoot:Destroy()
	end)

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.ContainerRules = ContainerRules
	_ExtractTestCtx.ContainerTypes = ContainerTypes
	_ExtractTestCtx.LootModels = LootModels
	_ExtractTestCtx.PropBuilder = PropBuilder
	_ExtractTestCtx.buildMapWithManifest = buildMapWithManifest
	_ExtractTestCtx.lootSpots = lootSpots
end

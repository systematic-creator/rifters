--!strict
-- Rolls loot at every LootSpawn marker and creates pickups with a ProximityPrompt.
-- The server owns every pickup: the prompt only asks; RaidManager decides.
-- Weapons (OT-069, docs/weapon-scaling.md): each weapon pickup holds one weapon instance in
-- a server-only table (rarity, level, prefixes, seed, durability). Only display attributes
-- (Rarity, Level) replicate; the client never picks or sends any of them. Map loot rolls
-- its weapons here; a pickup that is given no instance (a mob drop, a thief's loot) holds a
-- plain catalog weapon and never rolls, so dropping and taking again can never reroll.
-- World models (t57u): each pickup is an invisible root part (name, prompt, attributes, the
-- part everything else reads) holding a small part-built model from LootModels, resting on
-- the ground under the requested position, plus a flat rarity ring for uncommon and better.
-- Items without a model keep the old 1.2-stud cube.
-- Equippable gear (OT-288, GearSlots / GearAffixes): a table's `gear` chance can add one
-- server-rolled Weapon, Armor or Relic piece per roll. Like weapons, the piece stays in a
-- server-only store (EX_GearStore); only display attributes replicate. Off while
-- GearSlots.DropsLive is false (nothing can keep the piece until OT-285).
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemDb = require(Shared:WaitForChild("ItemDb"))
local Config = require(Shared:WaitForChild("Config"))
local LootModels = require(Shared:WaitForChild("LootModels"))
local LootTables = require(Shared:WaitForChild("LootTables"))
local PropBuilder = require(Shared:WaitForChild("PropBuilder"))
local WeaponAffix = require(Shared:WaitForChild("WeaponAffix"))
local Weapons = require(Shared:WaitForChild("Weapons"))
local Weighted = require(Shared:WaitForChild("Weighted"))

local LootSpawner = {}

local folder: Folder? = nil
local rng = Random.new()
local yawRng = Random.new() -- separate stream: model facing never shifts the loot rolls
-- The weapon instances a pickup holds (server only; one per Count), keyed by a store id that
-- the pickup carries in its EX_WeaponStore attribute. Not keyed by the pickup Instance: Luau
-- can collect an Instance's userdata while the instance is still in the DataModel, so a
-- weak-keyed table lost the instances at random (CI flake, and a live weapon pickup that
-- RaidManager would refuse), and a strong-keyed one would keep destroyed pickups alive.
local weaponsByKey: { [string]: { any } } = {}
local nextWeaponKey = 0
local gearByKey: { [string]: any } = {}
local nextGearKey = 0

-- GearSlots loaded on first use, like LootLayers: a host without it spawns no gear.
local gearSlots: any = nil
local function gearModule(): any
	if gearSlots == nil then
		local ok, mod = pcall(function()
			return require(Shared:WaitForChild("GearSlots"))
		end)
		gearSlots = if ok and type(mod) == "table" then mod else false
	end
	return gearSlots or nil
end

-- The pickup's store id, or nil when it holds no weapon instances.
local function weaponKeyOf(pickup: BasePart): string?
	local key = pickup:GetAttribute("EX_WeaponStore")
	return if type(key) == "string" then key else nil
end

local function random(): number
	return rng:NextNumber()
end

local function container(): Folder
	if not folder then
		local f = Instance.new("Folder")
		f.Name = "Loot"
		f.Parent = workspace
		folder = f
	end
	return folder :: Folder
end

local function holdFor(rarity: string): number
	local order = ItemDb.Rarities[rarity] and ItemDb.Rarities[rarity].order or 1
	return 0.3 + 0.3 * (order - 1)
end

function LootSpawner.isWeapon(itemId: any): boolean
	return type(itemId) == "string" and Weapons[itemId] ~= nil
end

-- A fresh roll seed (never 0: WeaponAffix's seeded generator needs a non-zero state).
function LootSpawner.newSeed(): number
	return rng:NextInteger(1, 2147483646)
end

-- Rolls one weapon instance (rarity, level, prefixes) for a source: "world", "mob",
-- "killer" or "convergence". `lootLevel` is the manifest's (nil: the map's default).
-- The same seed always gives the same weapon.
function LootSpawner.rollWeapon(itemId: string, source: string, mapId: string?, lootLevel: number?, seed: number): any
	return WeaponAffix.rollWeapon(itemId, source, mapId, lootLevel, seed, Config.WeaponAffix, ItemDb, Weapons)
end

-- A plain catalog weapon: catalog rarity, level 1, no prefixes, full durability. What a
-- weapon pickup holds when it is created without an instance; never rolled.
function LootSpawner.plainWeapon(itemId: string): any
	local inst = WeaponAffix.rollWeapon(itemId, "tutorial", nil, 1, 1, Config.WeaponAffix, ItemDb, Weapons)
	inst.seed = 0
	return inst
end

local function copyWeapon(inst: any): any
	local c = table.clone(inst)
	c.prefixes = table.clone(inst.prefixes or {})
	c.uid = nil -- the taker's profile issues a new one
	return c
end

-- How many weapon instances a pickup still holds (0 for stackables).
function LootSpawner.weaponCount(pickup: BasePart): number
	local key = weaponKeyOf(pickup)
	local list = if key then weaponsByKey[key] else nil
	return if list then #list else 0
end

-- Removes and returns the first `n` weapon instances of a pickup (copies without a uid).
-- RaidManager calls it for exactly the count Inventory.add accepted.
function LootSpawner.takeWeapons(pickup: BasePart, n: number): { any }
	local key = weaponKeyOf(pickup)
	local list = if key then weaponsByKey[key] else nil
	local out = {}
	if list then
		for _ = 1, math.min(n, #list) do
			table.insert(out, copyWeapon(table.remove(list, 1)))
		end
		local first = list[1]
		if first then
			pickup:SetAttribute("Rarity", first.rarity)
			pickup:SetAttribute("Level", first.level)
			local ring = pickup:FindFirstChild("RarityRing")
			local def = ItemDb.Rarities[first.rarity]
			if ring and ring:IsA("BasePart") and def then
				ring.Color = Color3.fromRGB(def.color[1], def.color[2], def.color[3])
			end
		else
			weaponsByKey[key :: string] = nil -- emptied: the store entry goes too
		end
	end
	return out
end

function LootSpawner.updatePrompt(pickup: BasePart)
	local prompt = pickup:FindFirstChildOfClass("ProximityPrompt")
	local item = ItemDb.get(pickup:GetAttribute("ItemId") :: string)
	if prompt and item then
		local rarity = pickup:GetAttribute("Rarity")
		local level = pickup:GetAttribute("Level")
		if type(rarity) == "string" and type(level) == "number" then
			prompt.ObjectText = `{item.name} Lv {level} x{pickup:GetAttribute("Count")} ({rarity})`
		else
			prompt.ObjectText = `{item.name} x{pickup:GetAttribute("Count")} ({item.rarity})`
		end
	end
end

-- Where a pickup asked for at `position` rests: the first anchored surface below it (within
-- 12 studs), else 0.6 studs under the point (the old cube's centre height). Only a real
-- Workspace is cast against; offline tests get the fallback.
function LootSpawner.groundAt(position: Vector3): Vector3
	local fallback = position - Vector3.new(0, 0.6, 0)
	local world: any = workspace
	if not (typeof(world) == "Instance" and world:IsA("Workspace")) then
		return fallback
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { container() }
	for _ = 1, 4 do
		params.FilterDescendantsInstances = ignore
		local hit = world:Raycast(position + Vector3.new(0, 0.5, 0), Vector3.new(0, -12.5, 0), params)
		if not hit then
			return fallback
		end
		if hit.Instance.Anchored then
			return hit.Position
		end
		-- a character, a mob or a loose part: look past it
		table.insert(ignore, hit.Instance)
	end
	return fallback
end

-- Turns pickup root `p` into an invisible box around a part-built model of `spec` standing
-- on `ground`, turned `yaw` radians. Uncommon and better get a flat ring in rarity colour.
function LootSpawner.dressModel(
	p: BasePart,
	spec: { any },
	colors: { [string]: { number } },
	rarity: string,
	ground: Vector3,
	yaw: number
)
	local origin = CFrame.new(ground + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, yaw, 0)
	local center, size = PropBuilder.bounds(spec)
	p.Size = Vector3.new(math.max(size[1], 0.6), math.max(size[2], 0.4), math.max(size[3], 0.6))
	-- the root's bottom face is the model's bottom, so it always rests where the model does
	p.CFrame = origin * CFrame.new(center[1], center[2] - size[2] / 2 + p.Size.Y / 2, center[3])
	p.Transparency = 1
	PropBuilder.build(p, spec, origin, colors)
	local def = ItemDb.Rarities[rarity]
	if def and def.order >= 2 then
		local d = math.clamp(math.max(size[1], size[3]) + 0.35, 1, 2.8)
		local ring = Instance.new("Part")
		ring.Name = "RarityRing"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.04, d, d)
		ring.CFrame = origin * CFrame.new(center[1], 0.0, center[3]) * CFrame.Angles(0, 0, math.rad(90))
		ring.Color = Color3.fromRGB(def.color[1], def.color[2], def.color[3])
		ring.Material = Enum.Material.SmoothPlastic
		ring.Transparency = 0.35
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.Parent = p
	end
end

export type PickupOptions = {
	ownerUserId: number?, -- sets the OwnerUserId attribute; RaidManager reserves it for a while
	lifetime: number?, -- seconds until the pickup removes itself (sets CreatedAt and ExpiresAt)
	-- weapons only: the instances the pickup holds, one per count (a roll or a dropped
	-- weapon). Without it a weapon pickup holds plain catalog weapons.
	weapons: { any }?,
}

-- Creates one pickup. onTriggered(player, pickup) is called when a player uses it. Options
-- are only used for mob drops (OT-050); map loot has none and never expires.
function LootSpawner.createPickup(
	itemId: string,
	count: number,
	position: Vector3,
	onTriggered: (Player, BasePart) -> (),
	options: PickupOptions?
): BasePart?
	local item = ItemDb.get(itemId)
	if not item or count < 1 then
		return nil
	end
	local weapons: { any }? = nil
	if LootSpawner.isWeapon(itemId) then
		local list = {}
		local given = options and options.weapons
		if given and #given > 0 then
			for _, inst in given do
				if inst.id == itemId then
					table.insert(list, copyWeapon(inst))
				end
			end
		else
			for _ = 1, math.floor(count) do
				table.insert(list, LootSpawner.plainWeapon(itemId))
			end
		end
		if #list < 1 then
			return nil
		end
		count = #list
		weapons = list
	end
	local shown = if weapons then weapons[1].rarity else item.rarity
	local rarityDef = ItemDb.Rarities[shown] or ItemDb.Rarities[item.rarity]
	local c = rarityDef.color
	local p = Instance.new("Part")
	p.Name = "Pickup_" .. itemId
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false -- must not block line-of-sight rays (killer senses, weapon hits)
	p.CanTouch = false
	local spec, colors = LootModels.specFor(item)
	if spec and colors then
		LootSpawner.dressModel(
			p,
			spec,
			colors,
			shown,
			LootSpawner.groundAt(position),
			yawRng:NextNumber() * math.pi * 2
		)
	else
		-- No model for this item: the old cube.
		p.Size = Vector3.new(1.2, 1.2, 1.2)
		p.Material = if shown == "common" then Enum.Material.SmoothPlastic else Enum.Material.Neon
		p.Color = Color3.fromRGB(c[1], c[2], c[3])
		p.CFrame = CFrame.new(position)
	end
	p:SetAttribute("ItemId", itemId)
	p:SetAttribute("Count", count)
	if weapons then
		nextWeaponKey += 1
		local key = `w{nextWeaponKey}`
		weaponsByKey[key] = weapons
		p:SetAttribute("EX_WeaponStore", key)
		p:SetAttribute("Rarity", weapons[1].rarity)
		p:SetAttribute("Level", weapons[1].level)
	end
	if options then
		local created = os.clock()
		if options.ownerUserId then
			p:SetAttribute("OwnerUserId", options.ownerUserId)
			p:SetAttribute("CreatedAt", created) -- the reservation runs from now
		end
		if options.lifetime then
			p:SetAttribute("CreatedAt", created)
			p:SetAttribute("ExpiresAt", created + options.lifetime)
			Debris:AddItem(p, options.lifetime)
		end
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Take"
	prompt.HoldDuration = holdFor(shown)
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
	prompt.Parent = p
	prompt.Triggered:Connect(function(player)
		onTriggered(player, p)
	end)
	p.Parent = container()
	LootSpawner.updatePrompt(p)
	return p
end

-- A rolled weapon pickup: killer final-death or drive-off loot ("killer") and Convergence
-- rewards ("convergence") call this once that code lands (no grant code exists yet).
function LootSpawner.dropRolledWeapon(
	itemId: string,
	source: string,
	mapId: string?,
	lootLevel: number?,
	position: Vector3,
	onTriggered: (Player, BasePart) -> (),
	options: PickupOptions?
): BasePart?
	if not LootSpawner.isWeapon(itemId) then
		return nil
	end
	local o: PickupOptions = if options then table.clone(options) else {}
	o.weapons = { LootSpawner.rollWeapon(itemId, source, mapId, lootLevel, LootSpawner.newSeed()) }
	return LootSpawner.createPickup(itemId, 1, position, onTriggered, o)
end

-- OT-288: rolls one equippable gear piece on the server (seeded; the client never sends a
-- seed or a value). The item level is the map's loot level.
function LootSpawner.rollGear(lootLevel: number?, seed: number): any
	local GearSlots = gearModule()
	if not GearSlots then
		return nil
	end
	return GearSlots.roll(seed, lootLevel or 1, nil, nil)
end

-- The gear piece a gear pickup holds (server only), or nil.
function LootSpawner.gearOf(pickup: BasePart): any
	local key = pickup:GetAttribute("EX_GearStore")
	return if type(key) == "string" then gearByKey[key] else nil
end

-- Takes the gear piece out of its pickup (once) and removes the pickup.
function LootSpawner.takeGear(pickup: BasePart): any
	local key = pickup:GetAttribute("EX_GearStore")
	local gear = if type(key) == "string" then gearByKey[key] else nil
	if gear then
		gearByKey[key :: string] = nil
		pickup:Destroy()
	end
	return gear
end

-- Creates a gear pickup: a cube in its rarity colour (neon from Uncommon up, the item glow
-- rule), named with GearSlots.displayName. Returns nil for a malformed piece.
function LootSpawner.createGearPickup(
	gear: any,
	position: Vector3,
	onTriggered: (Player, BasePart) -> (),
	options: PickupOptions?
): BasePart?
	local GearSlots = gearModule()
	if not GearSlots or not GearSlots.valid(gear) then
		return nil
	end
	local rarityDef = ItemDb.Rarities[gear.rarity] or ItemDb.Rarities.common
	local c = rarityDef.color
	local p = Instance.new("Part")
	p.Name = "Gear_" .. gear.slot
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = Vector3.new(1.1, 1.1, 1.1)
	p.Material = if gear.rarity == "common" then Enum.Material.SmoothPlastic else Enum.Material.Neon
	p.Color = Color3.fromRGB(c[1], c[2], c[3])
	p.CFrame = CFrame.new(LootSpawner.groundAt(position) + Vector3.new(0, 0.6, 0))
	nextGearKey += 1
	local key = `g{nextGearKey}`
	gearByKey[key] = table.clone(gear)
	p:SetAttribute("EX_GearStore", key)
	p:SetAttribute("GearSlot", gear.slot)
	p:SetAttribute("Rarity", gear.rarity)
	p:SetAttribute("Level", gear.itemLevel)
	p:SetAttribute("Count", 1)
	if options and options.lifetime then
		local created = os.clock()
		p:SetAttribute("CreatedAt", created)
		p:SetAttribute("ExpiresAt", created + options.lifetime)
		Debris:AddItem(p, options.lifetime)
	end
	if options and options.ownerUserId then
		p:SetAttribute("OwnerUserId", options.ownerUserId)
		p:SetAttribute("CreatedAt", os.clock())
	end
	p.Destroying:Connect(function()
		gearByKey[key] = nil
	end)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Take"
	prompt.ObjectText = GearSlots.displayName(gear)
	prompt.HoldDuration = holdFor(gear.rarity)
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
	prompt.Parent = p
	prompt.Triggered:Connect(function(player)
		onTriggered(player, p)
	end)
	p.Parent = container()
	return p
end

-- Whether one roll of a table with `chance` drops gear (only while drops are live). `roll`
-- is only drawn then, so tables without gear never shift the loot stream.
function LootSpawner.gearDrops(chance: any, roll: () -> number): boolean
	if type(chance) ~= "number" or not (chance > 0) then
		return false
	end
	local GearSlots = gearModule()
	if not GearSlots or not GearSlots.DropsLive then
		return false
	end
	return roll() < math.min(chance, 0.25)
end

-- OT-179: LootLayers loaded on first use (spawnAll), so a host without it (an older test
-- double) still spawns from the raw tables; a real failure is warned once.
local lootLayers: any = nil
local function layers(): any
	if lootLayers == nil then
		local ok, mod = pcall(function()
			return require(Shared:WaitForChild("LootLayers"))
		end)
		if not ok then
			warn("[LootSpawner] LootLayers unavailable, raw tables: " .. tostring(mod))
		end
		lootLayers = if ok and type(mod) == "table" then mod else false
	end
	return lootLayers or nil
end

-- The loot tables a map can use: the defaults plus its manifest overrides.
function LootSpawner.tablesFor(manifest: any): { [string]: any }
	local tables: { [string]: any } = table.clone(LootTables)
	if manifest.lootTableOverrides then
		for name, t in manifest.lootTableOverrides do
			tables[name] = t
		end
	end
	return tables
end

-- Rolls one loot table and creates its pickups. `positionOf(slot)` gives where pickup number
-- `slot` (0-based) goes. Every weapon rolled becomes its own pickup with a "world" roll at the
-- manifest's lootLevel. `options` (owner reservation) apply to every pickup. Returns the
-- pickups created.
function LootSpawner.spawnRoll(
	lootTable: any,
	manifest: any,
	onTriggered: (Player, BasePart) -> (),
	positionOf: (number) -> Vector3,
	options: PickupOptions?
): { BasePart }
	local made: { BasePart } = {}
	local results = Weighted.roll(lootTable, random)
	local slot = 0
	local function place(itemId: string, count: number, weapons: { any }?)
		local o: PickupOptions? = options
		if weapons then
			o = if options then table.clone(options) else {}
			(o :: PickupOptions).weapons = weapons
		end
		local pickup = LootSpawner.createPickup(itemId, count, positionOf(slot), onTriggered, o)
		slot += 1
		if pickup then
			table.insert(made, pickup)
		end
	end
	for _, r in results do
		if LootSpawner.isWeapon(r.item) then
			for _ = 1, r.count do
				local inst =
					LootSpawner.rollWeapon(r.item, "world", manifest.id, manifest.lootLevel, LootSpawner.newSeed())
				place(r.item, 1, { inst })
			end
		else
			place(r.item, r.count)
		end
	end
	-- OT-288: one possible equippable gear piece per roll of the table (server-rolled)
	if LootSpawner.gearDrops(lootTable.gear, random) then
		local gear = LootSpawner.rollGear(manifest.lootLevel, LootSpawner.newSeed())
		local pickup = gear and LootSpawner.createGearPickup(gear, positionOf(slot), onTriggered, options)
		slot += 1
		if pickup then
			table.insert(made, pickup)
		end
	end
	return made
end

-- Spawns loot for all markers. Returns the number of pickups created. Markers a container
-- wraps are not passed here: their loot is rolled when the container is searched.
function LootSpawner.spawnAll(markers: { BasePart }, manifest: any, onTriggered: (Player, BasePart) -> ()): number
	local tables = LootSpawner.tablesFor(manifest)
	local default = manifest.defaultLootTable or "common_room"
	local created = 0
	for _, marker in markers do
		local tableName = marker:GetAttribute("LootTable")
		-- OT-179: the composed (general / genre / map) table, not the raw one (loot_layers.md)
		local name = if type(tableName) == "string" and tables[tableName] then tableName else default
		local composer = layers()
		local lootTable = tables[name]
		if composer then
			local at = marker.Position
			local regionId = composer.regionAt(manifest, at.X, at.Z)
			lootTable = composer.compose(manifest.id, regionId, name, { tables = tables })
			-- the composed table keeps the raw table's gear chance (OT-288)
			local raw = tables[name]
			if lootTable and lootTable.gear == nil and raw and raw.gear ~= nil then
				lootTable = table.clone(lootTable)
				lootTable.gear = raw.gear
			end
		end
		if lootTable then
			local made = LootSpawner.spawnRoll(lootTable, manifest, onTriggered, function(slot: number): Vector3
				return marker.Position + Vector3.new(slot * 1.6, 0.6, 0)
			end)
			created += #made
		else
			warn(`[LootSpawner] unknown loot table {tableName} on {marker:GetFullName()}`)
		end
	end
	return created
end

return LootSpawner

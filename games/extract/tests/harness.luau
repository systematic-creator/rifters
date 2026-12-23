-- Shared test context for Extract Lune tests.
-- Loaded by run.luau. Killer archetypes and ability modules are found by listing
-- their folders, like the server does, so a new killer is picked up without editing
-- this file.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local GAME = "games/extract"
local SHARED = GAME .. "/shared/src/shared/"

local function loadModule(path: string, env: { [string]: any }?): any
	local src = fs.readFile(path)
	local chunk = luau.load(src, { debugName = path, environment = env })
	return chunk()
end

local Config = loadModule(SHARED .. "Config.luau")
local ItemDb = loadModule(SHARED .. "ItemDb.luau")
local Cosmetics = loadModule(SHARED .. "Cosmetics.luau")
local Weighted = loadModule(SHARED .. "Weighted.luau")
local LootTables = loadModule(SHARED .. "LootTables.luau")
local Inventory = loadModule(SHARED .. "Inventory.luau")
-- Stash (v5) requires its weapon rules through script.Parent.
local stashDeps = {
	Config = Config,
	ItemDb = ItemDb,
	Weapons = loadModule(SHARED .. "Weapons.luau"),
	WeaponAffix = loadModule(SHARED .. "WeaponAffix.luau"),
}
local Stash = loadModule(SHARED .. "Stash.luau", {
	script = { Parent = { Config = "Config", ItemDb = "ItemDb", Weapons = "Weapons", WeaponAffix = "WeaponAffix" } },
	require = function(name: string): any
		return stashDeps[name] or error("Stash requires an unknown module " .. tostring(name))
	end,
})
local Shop = loadModule(SHARED .. "Shop.luau")
local MapList = loadModule(SHARED .. "MapList.luau")
local PlaceIds = loadModule(SHARED .. "PlaceIds.luau")
local Markers = loadModule(SHARED .. "Markers.luau")
local LightingPresets = loadModule(SHARED .. "LightingPresets.luau")
local ManifestSchema = loadModule(SHARED .. "ManifestSchema.luau")
local Sounds = loadModule(SHARED .. "Sounds.luau")
local Weapons = loadModule(SHARED .. "Weapons.luau")
local KillerKnockout =
	loadModule(SHARED .. "KillerKnockout.luau", { math = math, table = table, type = type, string = string })
-- Combat requires Config and KillerKnockout through `script.Parent` (D31).
local Combat = loadModule(SHARED .. "Combat.luau", {
	math = math,
	table = table,
	type = type,
	script = { Parent = { Config = "Config", KillerKnockout = "KillerKnockout" } },
	require = function(name: string)
		return if name == "Config" then Config else KillerKnockout
	end,
})
local KillerSchema = loadModule(SHARED .. "KillerSchema.luau")
local KillerBrain = loadModule(SHARED .. "KillerBrain.luau", { Vector3 = roblox.Vector3, math = math, table = table })

-- Globals a Build function or a killer ability may use (everything else is nil in tests).
local buildEnv = {
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	BrickColor = roblox.BrickColor,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	ColorSequence = roblox.ColorSequence,
	Enum = roblox.Enum,
	math = math,
	table = table,
	string = string,
	ipairs = ipairs,
	pairs = pairs,
	next = next,
	type = type,
	typeof = typeof,
	tostring = tostring,
	tonumber = tonumber,
	select = select,
	error = error,
	assert = assert,
	print = print,
	warn = print,
}

-- Killer archetypes and ability modules are found by listing their folders, like the
-- server does, so a new killer is picked up without editing this file.
local ABILITIES_DIR = GAME .. "/shared/src/server/KillerAbilities"
local KILLERS_DIR = SHARED .. "Killers"
local abilityMods: { [string]: any } = {}
local abilityIds: { string } = {}
for _, name in fs.readDir(ABILITIES_DIR) do
	local mod = loadModule(ABILITIES_DIR .. "/" .. name, buildEnv)
	abilityMods[mod.id] = mod
	table.insert(abilityIds, mod.id)
end
local archetypes: { [string]: any } = {}
local archetypeFiles: { [string]: string } = {}
local killerIds: { string } = {}
for _, name in fs.readDir(KILLERS_DIR) do
	local k = loadModule(KILLERS_DIR .. "/" .. name)
	archetypes[k.id] = k
	archetypeFiles[k.id] = name
	table.insert(killerIds, k.id)
end
table.sort(killerIds)

local passed, failed = 0, 0
local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
		print("  ok   " .. name)
	else
		failed += 1
		print("  FAIL " .. name .. "\n       " .. tostring(err))
	end
end
local function check(cond: any, msg: string)
	if not cond then
		error(msg, 2)
	end
end
local function eq(a: any, b: any, msg: string)
	if a ~= b then
		error(`{msg}: expected {tostring(b)}, got {tostring(a)}`, 2)
	end
end
local function seeded(seed: number): () -> number
	-- Small LCG so results are the same on every machine.
	local state = seed % 2147483647
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

local function context(): { [string]: any }
	return {
		fs = fs,
		luau = luau,
		process = process,
		roblox = roblox,
		GAME = GAME,
		SHARED = SHARED,
		loadModule = loadModule,
		Config = Config,
		ItemDb = ItemDb,
		Cosmetics = Cosmetics,
		Weighted = Weighted,
		LootTables = LootTables,
		Inventory = Inventory,
		stashDeps = stashDeps,
		Stash = Stash,
		Shop = Shop,
		MapList = MapList,
		PlaceIds = PlaceIds,
		Markers = Markers,
		LightingPresets = LightingPresets,
		ManifestSchema = ManifestSchema,
		Sounds = Sounds,
		Weapons = Weapons,
		KillerKnockout = KillerKnockout,
		Combat = Combat,
		KillerSchema = KillerSchema,
		KillerBrain = KillerBrain,
		buildEnv = buildEnv,
		ABILITIES_DIR = ABILITIES_DIR,
		KILLERS_DIR = KILLERS_DIR,
		abilityMods = abilityMods,
		abilityIds = abilityIds,
		archetypes = archetypes,
		archetypeFiles = archetypeFiles,
		killerIds = killerIds,
		test = test,
		check = check,
		eq = eq,
		seeded = seeded,
	}
end

local function isSpec(name: string): boolean
	return string.sub(name, -10) == ".spec.luau"
end

local function run()
	local ctx = context()
	local specDir = GAME .. "/tests/specs"
	local names = fs.readDir(specDir)
	table.sort(names)
	local found = false
	for _, name in names do
		if isSpec(name) then
			found = true
			local path = `{specDir}/{name}`
			local spec = loadModule(path)
			spec(ctx)
		end
	end
	if not found then
		error(`no *.spec.luau files in {specDir}`)
	end
	print(`\n{passed} passed, {failed} failed`)
	process.exit(if failed == 0 then 0 else 1)
end

return { run = run }

--!strict
-- Offline validator for the tag registry (spec 01 section 5.2).
-- Runs format, references, structure, swaps, sources, undead and privacy,
-- plus the ledger comparison. Coverage is enforced for items, gear bases
-- and Personal Realm builds (OT-455); enemies, regions and quests join with
-- their assignment job, and carrier checks once every type is assigned.
-- CLI (from the repo root): lune run games/extract/tools/tag_check.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local GAME = "games/extract"
local SHARED = GAME .. "/shared/src/shared/"
local SERVER = GAME .. "/shared/src/server/"

local function loadModule(path: string, env: { [string]: any }?): any
	local src = fs.readFile(path)
	return luau.load(src, { debugName = path, environment = env })()
end

-- A module that requires siblings by script.Parent name, with those siblings supplied.
local function loadWith(path: string, deps: { [string]: any }): any
	local names: { [string]: string } = {}
	for name in deps do
		names[name] = name
	end
	return loadModule(path, {
		script = { Parent = names },
		require = function(name: string): any
			return deps[name] or error(`{path} requires an unknown module {tostring(name)}`)
		end,
	})
end

local TagData = loadModule(SHARED .. "TagData.luau")
local TagRegistry = loadModule(SHARED .. "TagRegistry.luau")
local InternalTagData = loadModule(SERVER .. "InternalTagData.luau")

-- Catalogs for the covered types: every ItemDb item, the gear bases and the
-- builds keyed <action>:<id> from BaseRules.Upgrades (spec 01 section 3.1).
local ItemDb = loadModule(SHARED .. "ItemDb.luau")
local GearSlots = loadWith(SHARED .. "GearSlots.luau", { GearAffixes = loadModule(SHARED .. "GearAffixes.luau") })
local BaseRules = loadWith(SHARED .. "BaseRules.luau", { PlotState = loadModule(SHARED .. "PlotState.luau") })
local builds: { [string]: any } = {}
for _, upgrade in BaseRules.Upgrades do
	builds[`{upgrade.action}:{upgrade.id}`] = upgrade
end
local gearBases: { [string]: any } = {}
for _, bases in GearSlots.Bases do
	for _, base in bases do
		gearBases[base.id] = base
	end
end
local catalogs = { item = ItemDb.ById, gear = gearBases, build = builds }

local problems: { string } = {}
local options = { internalData = InternalTagData, checkCoverage = true }
for _, problem in TagRegistry.validate(TagData, catalogs, options) do
	table.insert(problems, problem)
end

-- Ledger: one id per line, sorted, exactly the issued ids.
local ledgerPath = GAME .. "/tests/fixtures/tag_ledger.txt"
local issued: { [string]: boolean } = {}
for id in TagData.tags do
	issued[id] = true
end
for id in InternalTagData.tags do
	issued[id] = true
end
local ledgerSeen: { [string]: boolean } = {}
local ledgerLines: { string } = {}
local okRead, raw = pcall(fs.readFile, ledgerPath)
if not okRead then
	table.insert(problems, "ledger: cannot read " .. ledgerPath)
else
	for line in string.gmatch(raw, "[^\n]+") do
		local trimmed = string.match(line, "^%s*(.-)%s*$") :: string
		if trimmed ~= "" then
			if ledgerSeen[trimmed] then
				table.insert(problems, `ledger: duplicate line {trimmed}`)
			end
			ledgerSeen[trimmed] = true
			table.insert(ledgerLines, trimmed)
		end
	end
	for i = 2, #ledgerLines do
		if ledgerLines[i] < ledgerLines[i - 1] then
			table.insert(problems, "ledger: lines are not in ascending order")
			break
		end
	end
	for id in issued do
		if not ledgerSeen[id] then
			table.insert(problems, `ledger: missing issued tag {id}`)
		end
	end
	for id in ledgerSeen do
		if not issued[id] then
			table.insert(problems, `ledger: line {id} is not an issued tag`)
		end
	end
end

if #problems > 0 then
	table.sort(problems)
	for _, problem in problems do
		print("FAIL " .. problem)
	end
	print(`tag_check: {#problems} problem(s)`)
	process.exit(1)
end

local publicCount = 0
for _ in TagData.tags do
	publicCount += 1
end
local internalCount = 0
for _ in InternalTagData.tags do
	internalCount += 1
end
local function count(map: { [string]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end
print(`tag_check: ok ({publicCount} public tags, {internalCount} internal tags, {#ledgerLines} ledger lines)`)
print(`tag_check: coverage ok ({count(ItemDb.ById)} items, {count(gearBases)} gear bases, {count(builds)} builds)`)
print("tag_check: enemy, region and quest coverage and carrier checks are not enforced yet")
process.exit(0)

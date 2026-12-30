--!strict
-- Offline validator for the tag registry (spec 01 section 5.2).
-- Runs the checks that apply before assignments exist: format,
-- references, structure, swaps, sources, undead and privacy, plus the
-- ledger comparison. Coverage and carrier checks arrive with the
-- assignment jobs and do not fail on unassigned content yet.
-- CLI (from the repo root): lune run games/extract/tools/tag_check.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local GAME = "games/extract"
local SHARED = GAME .. "/shared/src/shared/"
local SERVER = GAME .. "/shared/src/server/"

local function loadModule(path: string): any
	local src = fs.readFile(path)
	return luau.load(src, { debugName = path })()
end

local TagData = loadModule(SHARED .. "TagData.luau")
local TagRegistry = loadModule(SHARED .. "TagRegistry.luau")
local InternalTagData = loadModule(SERVER .. "InternalTagData.luau")

local problems: { string } = {}
for _, problem in TagRegistry.validate(TagData, nil, { internalData = InternalTagData }) do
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
print(`tag_check: ok ({publicCount} public tags, {internalCount} internal tags, {#ledgerLines} ledger lines)`)
print("tag_check: coverage and carrier checks are ready but not enforced until assignments land")
process.exit(0)

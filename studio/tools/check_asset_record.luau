--!strict
-- Offline provenance coverage; this does not query Roblox or need credentials.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")

local ROOT = "games/extract/"
local REGISTRY = ROOT .. "shared/src/shared/"
local path = process.args[1] or ROOT .. "art/asset-record.json"
local data: any = serde.decode("json", fs.readFile(path))
assert(type(data) == "table" and data.version == 1 and type(data.assets) == "table", "invalid asset record")

type Entry = { id: number, kind: string, file: string, registry: string, key: string }
local byKey: { [string]: Entry } = {}
local referenced: { [string]: boolean } = {}
local failures: { string } = {}
local active = 0
local sourceTypes = { ["made"] = true, ["generated"] = true, ["Roblox library"] = true }

local function positiveId(value: any): boolean
	return type(value) == "number" and value > 0 and value <= 9007199254740991 and value % 1 == 0
end

local function hasText(value: any): boolean
	return type(value) == "string" and string.find(value, "%S") ~= nil
end

for index, asset in data.assets do
	assert(
		type(asset) == "table"
			and positiveId(asset.id)
			and (asset.kind == "image" or asset.kind == "sound")
			and sourceTypes[asset.source] == true
			and hasText(asset.license)
			and hasText(asset.file)
			and hasText(asset.registry)
			and hasText(asset.key),
		"invalid asset record entry at " .. tostring(index)
	)
	local label = asset.registry .. "." .. asset.key
	assert(byKey[label] == nil, "duplicate asset record entry: " .. label)
	byKey[label] = asset
end

local function readRegistry(name: string): any
	local file = REGISTRY .. name .. ".luau"
	return luau.load(fs.readFile(file), { debugName = file })()
end

local function verify(registry: string, key: string, id: any, kind: string, file: string?)
	if id == nil then
		return
	end
	local label = registry .. "." .. key
	referenced[label] = true
	active += 1
	local entry = byKey[label]
	if not positiveId(id) then
		table.insert(failures, label .. " has an invalid asset id")
	elseif entry == nil or entry.id ~= id then
		table.insert(failures, string.format("%s (%.0f) is missing from the asset record", label, id))
	elseif entry.kind ~= kind or (file and entry.file ~= file) then
		table.insert(failures, label .. " has incorrect kind or source file in the asset record")
	end
end

local itemIcons = readRegistry("ItemIcons")
for key, id in itemIcons.icons do
	local file = itemIcons.files[key]
	if not hasText(file) then
		table.insert(failures, "ItemIcons." .. key .. " has no source filename")
	end
	verify("ItemIcons", key, id, "image", if file then "art/item-icons/" .. file else nil)
end
for name, folder in { UiIcons = "ui-icons/", TouchIcons = "touch-icons/" } do
	local icons = readRegistry(name)
	for key, icon in icons.icons do
		verify(name, key, icon.id, "image", "art/" .. folder .. icon.file)
	end
end
local sounds = readRegistry("Sounds")
for key, sound in sounds do
	verify("Sounds", key, sound.id, "sound", nil)
end

local SKY_FACES = {
	SkyboxBk = "bk",
	SkyboxDn = "dn",
	SkyboxFt = "ft",
	SkyboxLf = "lf",
	SkyboxRt = "rt",
	SkyboxUp = "up",
}
local function skyImageId(value: any): any
	if type(value) == "number" then
		return value
	end
	if type(value) == "string" then
		local digits = string.match(value, "^rbxassetid://(%d+)$")
		if digits then
			return tonumber(digits)
		end
	end
	return value
end
local visualPresets = readRegistry("VisualPresets")
for name, preset in visualPresets do
	local sky = preset.sky
	if type(sky) == "table" then
		for prop, face in SKY_FACES do
			verify(
				"VisualPresets",
				name .. "_" .. face,
				skyImageId(sky[prop]),
				"image",
				"art/skies/" .. name .. "/" .. face .. ".png"
			)
		end
	end
end

local stale: { string } = {}
for label in byKey do
	if not referenced[label] then
		table.insert(stale, label)
	end
end
table.sort(stale)
for _, label in stale do
	print("Warning: asset record entry is no longer referenced: " .. label)
end
table.sort(failures)
for _, failure in failures do
	print("ERROR: " .. failure)
end
if #failures > 0 then
	process.exit(1)
end
print(string.format("Asset record OK: %d active references, %d stale entries.", active, #stale))

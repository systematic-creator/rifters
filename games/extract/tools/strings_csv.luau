--!strict
-- Exports Shared/Strings.luau as a Roblox Localization Table CSV (OT-030). Run from the
-- repo root:
--   lune run games/extract/tools/strings_csv.luau
-- Writes games/extract/docs/localization-en.csv (columns: Key, Source, Context, Example,
-- then one column per locale). Deterministic: keys and locales are sorted, so re-running
-- gives no diff. Upload it in the Creator Hub (Localization > Localization Table) or the
-- Studio Localization Tools; see docs/localization.md.
--
-- The tests load this file as a module: `luau.load(src)("module")` returns `StringsCsv`.

local StringsCsv = {}

StringsCsv.OutPath = "games/extract/docs/localization-en.csv"

-- One CSV field: quoted when it holds a comma, a quote or a line break (quotes doubled).
function StringsCsv.field(v: string): string
	if string.find(v, '[,"\r\n]') then
		return '"' .. string.gsub(v, '"', '""') .. '"'
	end
	return v
end

function StringsCsv.build(Strings: any): string
	local locales = {}
	for id in Strings.locales do
		table.insert(locales, id)
	end
	table.sort(locales)
	local keys = {}
	for key in Strings.en do
		table.insert(keys, key)
	end
	table.sort(keys)
	local header = { "Key", "Source", "Context", "Example" }
	for _, id in locales do
		table.insert(header, id)
	end
	local lines = { table.concat(header, ",") }
	for _, key in keys do
		local source = Strings.en[key]
		local ex = Strings.examples and Strings.examples[key]
		local cells = {
			StringsCsv.field(key),
			StringsCsv.field(source),
			"",
			StringsCsv.field(if ex then Strings.format(source, ex) else ""),
		}
		for _, id in locales do
			table.insert(cells, StringsCsv.field(Strings.locales[id][key] or ""))
		end
		table.insert(lines, table.concat(cells, ","))
	end
	return table.concat(lines, "\n") .. "\n"
end

if (...) == "module" then
	return StringsCsv
end

-- Script mode -----------------------------------------------------------------------------
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local path = "games/extract/shared/src/shared/Strings.luau"
local Strings = luau.load(fs.readFile(path), { debugName = path })()
fs.writeFile(StringsCsv.OutPath, StringsCsv.build(Strings))
print(`wrote {StringsCsv.OutPath}`)
return nil

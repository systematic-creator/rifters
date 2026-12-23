-- Tests: OT-252 remaining player-facing renames (Credits, Ashfall Union, Rust Lands)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule

	local function ot252Tests()
		local test = _ExtractTestCtx.test
		local Strings = loadModule(SHARED .. "Strings.luau")
		local src = SHARED:gsub("shared/$", "")
		local root = src .. "../../"

		test("OT-252: no player-facing coins string remains; placeholder kept", function()
			for key, text in Strings.en do
				if type(text) == "string" then
					local stripped = string.gsub(text, "{coins%w*}", "")
					check(not string.find(stripped, "coins", 1, true), key .. " still says coins")
				end
			end
			check(string.find(Strings.en["hub.evolution.tribute_confirm"], "{coins}", 1, true) ~= nil, "{coins} kept")
		end)

		test("OT-252: both factions are Ashfall Union; ids unchanged", function()
			for _, id in { "western", "postapoc" } do
				local text = fs.readFile(src .. "shared/Factions/" .. id .. ".luau")
				check(string.find(text, 'id = "' .. id .. '"', 1, true) ~= nil, id .. " id kept")
				check(string.find(text, '\tname = "Ashfall Union"', 1, true) ~= nil, id .. " name")
			end
		end)

		test("OT-252: dust_creek is Rust Lands; Slasher Town and Forest Cabin unchanged", function()
			local list = fs.readFile(src .. "shared/MapList.luau")
			local tips = fs.readFile(src .. "shared/LoadingTips.luau")
			local manifest = fs.readFile(root .. "places/maps/dust_creek/src/map/Manifest.luau")
			check(string.find(list, 'id = "dust_creek",\n\t\tname = "Rust Lands"', 1, true) ~= nil, "MapList")
			check(string.find(tips, 'name = "Rust Lands"', 1, true) ~= nil, "LoadingTips")
			check(string.find(manifest, 'name = "Rust Lands"', 1, true) ~= nil, "Manifest")
			check(string.find(manifest, 'name = "Dust Creek"', 1, true) == nil, "Manifest old name")
			for _, name in { "Slasher Town", "Forest Cabin" } do
				check(string.find(list, 'name = "' .. name .. '"', 1, true) ~= nil, name .. " in MapList")
				check(string.find(tips, 'name = "' .. name .. '"', 1, true) ~= nil, name .. " in LoadingTips")
			end
			for _, id in { "slasher_town", "forest_cabin" } do
				check(string.find(list, 'id = "' .. id .. '"', 1, true) ~= nil, id .. " id kept")
			end
			eq(string.find(manifest, 'id = "dust_creek"', 1, true) ~= nil, true, "dust_creek id kept")
		end)
	end
	ot252Tests()
end

--!strict
-- A Homestead Isle pad's replicated state (OT-187; D179, base_plots.md section 13): what the Hub
-- shows of the owner's Personal Realm. One compact string attribute, `ex_plot_state`, on the
-- slot's Base part, 1 KB or less. The server writes it (OT-189); the client PlotRenderer draws the
-- Rift Anchor and its diorama from it, and the Personal Realm client (OT-188) reads the same
-- schema. Pure: no Instances. Decoding never errors: anything unknown, malformed or oversized
-- decodes to the default state.
--
-- Format (version 1), fields joined by "|":
--   "1|<theme>|<anchor tier>|<color RRGGBB>|<pocket tier>|<stations>|<pedestals>|<trophy>,<trophy>"
-- <stations> is a bitset in decimal (1 = Stash, 2 = Craft). Trophy ids are [A-Za-z0-9_], at most
-- 24 characters, at most 2 (the featured ones shown in the diorama).

local PlotState = {}

PlotState.Attribute = "ex_plot_state"
PlotState.Version = 1
PlotState.MaxBytes = 1024
PlotState.IdMax = 24
PlotState.MaxAnchorTier = 5
PlotState.MaxPocketTier = 3 -- Pocket Clearing tiers 1 to 3 (D179 Phase 1)
PlotState.MaxPedestals = 6
PlotState.MaxFeatured = 2 -- 1 or 2 featured trophies in the diorama

-- Realm themes reuse the existing internal genre ids; none is renamed. Each maps to its Realm.
PlotState.Themes = { "horror", "western", "postapoc", "fantasy", "cartoon", "scifi", "cyberpunk" }
PlotState.RealmOf = {
	horror = "hollow_lane",
	western = "rustline",
	postapoc = "rustline",
	fantasy = "lumenwild",
	cartoon = "toonfield",
	scifi = "neon_spire",
	cyberpunk = "neon_spire",
} :: { [string]: string }
-- Player-facing Realm names.
PlotState.RealmName = {
	hollow_lane = "Hollow Lane",
	rustline = "Rustline",
	lumenwild = "Lumenwild",
	toonfield = "Toonfield",
	neon_spire = "Neon Spire",
} :: { [string]: string }
-- The anchor color a theme starts with (the owner can restyle it).
PlotState.DefaultColor = {
	horror = "8F7BC8",
	western = "E0A045",
	postapoc = "C77A3A",
	fantasy = "6FD39B",
	cartoon = "FF7AC8",
	scifi = "38D6F5",
	cyberpunk = "FF3FA4",
} :: { [string]: string }
PlotState.DefaultTheme = "western"

PlotState.StationBits = { stash = 1, craft = 2 } :: { [string]: number }

export type State = {
	theme: string,
	anchorTier: number, -- 1..5
	color: string, -- "RRGGBB"
	pocketTier: number, -- 1..3
	stations: { [string]: boolean }, -- stash, craft
	pedestals: number, -- unlocked Trophy Pedestals, 0..6
	featured: { string }, -- 0..2 trophy ids shown in the diorama
}

local function isTheme(v: any): boolean
	return type(v) == "string" and PlotState.RealmOf[v] ~= nil
end

local function cleanId(v: any): string?
	if type(v) ~= "string" or #v == 0 or #v > PlotState.IdMax or string.find(v, "[^%w_]") then
		return nil
	end
	return v
end

local function cleanColor(v: any): string?
	if type(v) ~= "string" or #v ~= 6 or string.find(v, "[^%x]") then
		return nil
	end
	return string.upper(v)
end

local function clampInt(v: any, lo: number, hi: number, fallback: number): number
	local n = tonumber(v)
	if n == nil or n ~= n then
		return fallback
	end
	return math.clamp(math.floor(n), lo, hi)
end

-- The state a pad shows when there is none (and the fallback for anything unreadable).
function PlotState.default(theme: string?): State
	local t = if theme and isTheme(theme) then theme else PlotState.DefaultTheme
	return {
		theme = t,
		anchorTier = 1,
		color = PlotState.DefaultColor[t],
		pocketTier = 1,
		stations = { stash = true },
		pedestals = 0,
		featured = {},
	}
end

-- Until OT-189 writes live states, an owned pad with no attribute shows this: one Realm per slot
-- in turn, so a full isle reads as five different worlds.
PlotState.FixtureThemes = { "horror", "western", "fantasy", "cartoon", "scifi" }
function PlotState.fixture(slot: number): State
	local n = #PlotState.FixtureThemes
	local i = ((math.floor(slot) - 1) % n + n) % n + 1
	return PlotState.default(PlotState.FixtureThemes[i])
end

-- Cleans a state into its canonical form (what encode writes and decode returns).
function PlotState.clean(state: any): State
	if type(state) ~= "table" then
		return PlotState.default()
	end
	local theme = if isTheme(state.theme) then state.theme else PlotState.DefaultTheme
	local out = PlotState.default(theme)
	out.anchorTier = clampInt(state.anchorTier, 1, PlotState.MaxAnchorTier, 1)
	out.color = cleanColor(state.color) or PlotState.DefaultColor[theme]
	out.pocketTier = clampInt(state.pocketTier, 1, PlotState.MaxPocketTier, 1)
	out.stations = {}
	if type(state.stations) == "table" then
		for name in PlotState.StationBits do
			if state.stations[name] == true then
				out.stations[name] = true
			end
		end
	end
	out.pedestals = clampInt(state.pedestals, 0, PlotState.MaxPedestals, 0)
	out.featured = {}
	if type(state.featured) == "table" then
		for _, id in state.featured do
			local clean = cleanId(id)
			if clean and #out.featured < PlotState.MaxFeatured and not table.find(out.featured, clean) then
				table.insert(out.featured, clean)
			end
		end
	end
	return out
end

function PlotState.encode(state: any): string
	local s = PlotState.clean(state)
	local bits = 0
	for name, bit in PlotState.StationBits do
		if s.stations[name] then
			bits += bit
		end
	end
	return table.concat({
		tostring(PlotState.Version),
		s.theme,
		tostring(s.anchorTier),
		s.color,
		tostring(s.pocketTier),
		tostring(bits),
		tostring(s.pedestals),
		table.concat(s.featured, ","),
	}, "|")
end

-- Decodes an attribute value. Never errors. `fallback` is the state for unreadable input (the
-- default state when nil).
function PlotState.decode(text: any, fallback: State?): State
	local function bad(): State
		return if fallback then PlotState.clean(fallback) else PlotState.default()
	end
	if type(text) ~= "string" or #text == 0 or #text > PlotState.MaxBytes then
		return bad()
	end
	local f = string.split(text, "|")
	if #f ~= 8 or f[1] ~= tostring(PlotState.Version) or not isTheme(f[2]) then
		return bad()
	end
	local bits = clampInt(f[6], 0, 3, 0)
	local stations: { [string]: boolean } = {}
	for name, bit in PlotState.StationBits do
		if math.floor(bits / bit) % 2 == 1 then
			stations[name] = true
		end
	end
	local featured = if f[8] == "" then {} else string.split(f[8], ",")
	return PlotState.clean({
		theme = f[2],
		anchorTier = f[3],
		color = f[4],
		pocketTier = f[5],
		stations = stations,
		pedestals = f[7],
		featured = featured,
	})
end

-- The largest state the format allows (every field at its longest): the size test encodes it.
function PlotState.maximal(): State
	local function id(i: number): string
		local s = `trophy{i}_`
		return s .. string.rep("x", PlotState.IdMax - #s)
	end
	return {
		theme = "cyberpunk",
		anchorTier = PlotState.MaxAnchorTier,
		color = "FFFFFF",
		pocketTier = PlotState.MaxPocketTier,
		stations = { stash = true, craft = true },
		pedestals = PlotState.MaxPedestals,
		featured = { id(1), id(2) },
	}
end

return PlotState

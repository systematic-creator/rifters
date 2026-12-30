-- Tests: OT-383 raid quest tracker marks hunted contracts in the expanded card
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local MapList = _ExtractTestCtx.MapList or _ExtractTestCtx.loadModule(_ExtractTestCtx.SHARED .. "MapList.luau")
	local SHARED = _ExtractTestCtx.SHARED
	local UiTheme = _ExtractTestCtx.UiTheme or _ExtractTestCtx.loadModule(_ExtractTestCtx.SHARED .. "UiTheme.luau")
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	local function ot383Tests()
		local Quests = loadModule(SHARED .. "Quests/init.luau")
		local deps: { [string]: any } = {
			InputMode = loadModule(SHARED .. "InputMode.luau"),
			MapList = MapList,
			Quests = Quests,
			SafeArea = loadModule(SHARED .. "SafeArea.luau"),
			UiTheme = UiTheme,
		}
		local env = table.clone(buildEnv)
		local shared = {
			WaitForChild = function(_, name)
				return name
			end,
		}
		env.game = {
			GetService = function(_, _name)
				return {
					WaitForChild = function()
						return shared
					end,
				}
			end,
		}
		env.script = { Parent = {} }
		env.require = function(name)
			return deps[name] or error("unexpected require " .. tostring(name))
		end
		env.pcall = pcall
		env.os = os
		local Tracker = loadModule(GAME .. "/shared/src/client/QuestTracker.luau", env)

		local mapId = MapList[1] and MapList[1].id or "slasher_town"
		local other = "no_such_map_for_ot383"
		local now = 20430 * 86400 + 100
		local day = Quests.period("daily", now)
		local function contract(id: string, warn: any, maps: { string }?): any
			return {
				id = id,
				title = `Title {id}`,
				faction = "horror",
				scope = { maps = maps or { mapId } },
				warn = warn,
			}
		end
		local contracts: { [string]: any } = {
			a_hunt = contract("a_hunt", "hunted"),
			b_norm = contract("b_norm", nil),
			c_odd = contract("c_odd", "Hunted"),
			d_num = contract("d_num", 7),
			e_tbl = contract("e_tbl", { "hunted" }),
			f_empty = contract("f_empty", ""),
			g_far = contract("g_far", "hunted", { other }),
		}
		local function attr(ids: { string }, progress: number?, count: number?): string
			local parts = {}
			for _, id in ids do
				table.insert(parts, `{id}@d{day}={progress or 1}/{count or 3}`)
			end
			return table.concat(parts, ";")
		end
		local function model(a: string, extra: any?): any
			local o: any = { contracts = contracts, now = now, mapId = mapId, mapList = MapList }
			for k, v in extra or {} do
				o[k] = v
			end
			return Tracker.model(a, o)
		end
		local function detailOf(id: string, extra: any?, progress: number?): string
			local o = table.clone(extra or {})
			o.expanded = true
			local m = model(attr({ id }, progress), o)
			eq(#m.lines, 3, id .. ": header, title and detail")
			return m.lines[3].text
		end

		test("OT-383 tracker: an active hunted contract leads its expanded detail with Hunted", function()
			eq(detailOf("a_hunt"), "Hunted · 1/3 · counts on this map", "hunted mark first")
			local m = model(attr({ "a_hunt" }), { expanded = true })
			eq(m.lines[2].text, "Title a_hunt", "the title line is unchanged")
			eq(m.lines[3].status, "active", "still active")
			eq(m.lines[3].color, UiTheme.Palette.TextDim, "the detail colour is unchanged")
			local d = UiTheme.Palette.Danger
			for _, l in m.lines do
				check(not (l.color[1] == d[1] and l.color[2] == d[2] and l.color[3] == d[3]), "never red")
			end
		end)

		test("OT-383 tracker: a normal active contract is unchanged", function()
			eq(detailOf("b_norm"), "1/3 · counts on this map", "no mark")
		end)

		test("OT-383 tracker: a hunted contract that is done, lost, expired or off-map has no mark", function()
			eq(detailOf("a_hunt", nil, 3), "3/3 · done: extract to bank it", "done")
			eq(detailOf("a_hunt", { lost = true }), "1/3 · lost: you were downed", "lost")
			eq(detailOf("a_hunt", { now = now + 2 * 86400 }), "1/3 · expired", "expired")
			eq(detailOf("g_far"), "1/3 · not on this map", "off-map")
		end)

		test("OT-383 tracker: unknown or malformed warn values add no mark", function()
			for _, id in { "c_odd", "d_num", "e_tbl", "f_empty" } do
				eq(detailOf(id), "1/3 · counts on this map", id)
			end
		end)

		test("OT-383 tracker: collapsed lines, line count and paging are unchanged", function()
			local ids = { "a_hunt", "b_norm", "c_odd" }
			local collapsed = model(attr(ids))
			eq(#collapsed.lines, 3, "one collapsed line per contract")
			eq(collapsed.lines[1].text, "Title a_hunt  1/3", "the hunted collapsed line has no mark")
			eq(collapsed.lines[2].text, "Title b_norm  1/3", "normal collapsed line")
			local p1 = model(attr(ids), { expanded = true, page = 1 })
			local p2 = model(attr(ids), { expanded = true, page = 2 })
			eq(p1.pages, 2, "three contracts make two pages")
			eq(#p1.lines, 5, "header plus two contracts of two lines")
			eq(#p2.lines, 3, "the last page holds one contract")
			eq(p1.lines[1].text, "Contracts  1/2", "page header unchanged")
			check(#p1.lines <= Tracker.MaxLines, "fits MaxLines")
			-- with a level band the mark stays first and the band still follows
			local withRec = model(attr({ "a_hunt" }), {
				expanded = true,
				recOf = function()
					return "Rec. Lv 1 to 5", nil
				end,
			})
			eq(withRec.lines[3].text, "Hunted · 1/3 · counts on this map · Rec. Lv 1 to 5", "band after")
		end)
	end
	ot383Tests()
end

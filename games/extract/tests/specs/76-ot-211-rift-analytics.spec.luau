-- Tests: OT-211 rift analytics (rift_drop, raid_extract exit kind, deploy_cancelled left_select)
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	local function ot211Tests()
		local Events = loadModule(SHARED .. "AnalyticsEvents.luau")
		local calls: { any } = {}
		local function sink(): any
			local service = {
				LogCustomEvent = function(_, ...)
					table.insert(calls, table.pack(...))
				end,
			}
			return loadModule(GAME .. "/shared/src/server/Analytics.luau", {
				game = {
					GetService = function(_, name)
						if name == "AnalyticsService" then
							return service
						elseif name == "RunService" then
							return {
								IsStudio = function()
									return false
								end,
							}
						end
						return {
							WaitForChild = function()
								return {
									WaitForChild = function(_, key)
										return key
									end,
								}
							end,
						}
					end,
				},
				require = function()
					return Events
				end,
				Enum = roblox.Enum,
				os = os,
				task = {
					defer = function(fn)
						fn()
					end,
				},
			})
		end
		local Analytics = sink()

		test("OT-211 rift_drop: indices only; extra fields, ids, strings and out-of-range values rejected", function()
			local sample = Events.catalogue.rift_drop.sample
			check(Events.validate("rift_drop", sample) ~= nil, "the sample validates")
			check(
				Events.validate("rift_drop", { map = "dust_creek", region = 8, rift = 8, default = 0 }) ~= nil,
				"8 and 8"
			)
			local bad = {
				{ map = "dust_creek", region = 1, rift = 3, default = 1, riftId = "south_track" },
				{ map = "dust_creek", region = 1, rift = "south_track", default = 1 },
				{ map = "dust_creek", region = 0, rift = 1, default = 0 },
				{ map = "dust_creek", region = 1, rift = 9, default = 0 },
				{ map = "dust_creek", region = 1, rift = 1, default = 2 },
				{ map = "dust_creek", region = 1, rift = 1.5, default = 0 },
				{ map = "dust_creek", region = 1, rift = 1 },
				{ map = "dust_creek", region = 1, rift = 1, default = 0, x = -36 },
				{ map = "elsewhere", region = 1, rift = 1, default = 0 },
			}
			for i, fields in bad do
				eq(Events.validate("rift_drop", fields), nil, "bad rift_drop " .. i)
			end
		end)

		test(
			"OT-211 raid_extract: the ordinary payload is unchanged; the exit kind is a complete second contract",
			function()
				local base = Events.catalogue.raid_extract.sample
				check(Events.validate("raid_extract", base) ~= nil, "the existing sample still validates")
				local withExit = table.clone(base)
				withExit.exit, withExit.home = "rift", 1
				check(Events.validate("raid_extract", withExit) ~= nil, "a rift exit validates")
				withExit.exit, withExit.home = "field", 0
				check(Events.validate("raid_extract", withExit) ~= nil, "a field exit validates")
				local half = table.clone(base)
				half.exit = "rift"
				eq(Events.validate("raid_extract", half), nil, "exit without home is rejected")
				half.exit, half.home = nil, 1
				eq(Events.validate("raid_extract", half), nil, "home without exit is rejected")
				local wrong = table.clone(base)
				wrong.exit, wrong.home = "south_track", 0
				eq(Events.validate("raid_extract", wrong), nil, "a rift id as the exit is rejected")
				wrong.exit, wrong.riftId = "rift", "south_track"
				eq(Events.validate("raid_extract", wrong), nil, "extra fields are rejected")
				check(
					Events.validate("deploy_cancelled", { map = "dust_creek", reason = "left_select" }) ~= nil,
					"deploy_cancelled accepts left_select"
				)
				check(
					Events.validate("deploy_cancelled", { map = "dust_creek", reason = "left_squad" }) ~= nil,
					"the existing reasons stay"
				)
			end
		)

		test("OT-211 sink: rift_drop indices from the manifest, exit kind on the duration band", function()
			local manifest = {
				id = "dust_creek",
				regions = {
					{
						id = "dust_creek",
						rifts = {
							{ id = "west_ridge" },
							{ id = "sheriff_yard" },
							{ id = "south_track", default = true },
							{ id = "rail_siding" },
						},
					},
				},
			}
			local f = Analytics.riftDrop(manifest, "dust_creek", "south_track", "south_track")
			check(f ~= nil, "a known rift gives fields")
			if f then
				eq(`{f.region}/{f.rift}/{f.default}`, "1/3/1", "region 1, rift 3, the default")
				check(Events.validate("rift_drop", f) ~= nil, "the fields validate")
			end
			local g = Analytics.riftDrop(manifest, "dust_creek", "rail_siding", "south_track")
			eq(g and g.default, 0, "a picked rift is not the default")
			eq(
				Analytics.riftDrop(manifest, "dust_creek", "nowhere", "south_track"),
				nil,
				"an unknown rift logs nothing"
			)
			eq(Analytics.riftDrop(manifest, "mesa", "south_track", nil), nil, "an unknown region logs nothing")
			local plain = { map = "dust_creek", seconds = 100, value_bucket = "none" }
			eq(Analytics.withExit(plain, nil, nil), plain, "no exit kind: the ordinary event")
			local home = Analytics.withExit(plain, "rift", true)
			eq(`{home.exit}/{home.home}`, "rift/1", "home rift")
			local field = Analytics.withExit(plain, "field", true)
			eq(`{field.exit}/{field.home}`, "field/0", "a field exit is never home")
			eq(plain.exit, nil, "the input is not changed")
			eq(Analytics.exitDetail("60_179", "rift", true), "60_179_home", "home detail")
			eq(Analytics.exitDetail("60_179", "rift", false), "60_179_rift", "rift detail")
			eq(Analytics.exitDetail("60_179", "field", false), "60_179_field", "field detail")
			-- the dimensions that reach the native service
			table.clear(calls)
			local player = { Parent = true }
			Analytics.log(player, "rift_drop", f)
			Analytics.log(player, "raid_extract", home)
			eq(#calls, 2, "both events sent")
			local dropDims = calls[1][4]
			eq(dropDims.CustomField01, "dust_creek", "map dimension")
			eq(dropDims.CustomField02, "r1_p3", "index dimension")
			eq(dropDims.CustomField03, "default", "default dimension")
			local exitDims = calls[2][4]
			eq(exitDims.CustomField02, "60_179_home", "duration with the exit kind")
			eq(exitDims.CustomField03, "none", "value band unchanged")
		end)

		test(
			"OT-211 wiring: one rift_drop per raid after the hush, exit kind on extract, left_select in the hub",
			function()
				local raid = fs.readFile(GAME .. "/shared/src/server/RaidManager.luau")
				local hush = string.find(raid, "Rifts.startHush(", 1, true)
				local drop = string.find(raid, 'Analytics.log(player, "rift_drop", fields)', 1, true)
				check(hush ~= nil and drop ~= nil and drop > hush, "rift_drop is logged after the hush starts")
				check(string.find(raid, "r.dropLogged = true", 1, true) ~= nil, "once per raid")
				check(
					string.find(raid, "Analytics.withExit(extractFields, r.exitKind, r.exitHome)", 1, true) ~= nil,
					"exit kind"
				)
				local hub = fs.readFile(GAME .. "/shared/src/server/HubServer.luau")
				check(string.find(hub, 'reason = "left_select"', 1, true) ~= nil, "Drop Select leaves log left_select")
				local doc = fs.readFile(GAME .. "/docs/analytics.md")
				check(string.find(doc, "| `rift_drop` |", 1, true) ~= nil, "documented")
				check(string.find(doc, "Planned (rift points", 1, true) == nil, "the planned note is replaced")
			end
		)
	end
	ot211Tests()
end

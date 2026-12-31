-- Tests: OT-467 server-validated Personal Realm entry and return (spec 03 section 5, quick fix
-- 11). The server checks the requester, the slot owner, visit permission (Private), that the
-- character is alive and in the hub, and the distance to the anchor; it moves the character,
-- records who is inside, gives each occupied pocket one server floor inside the hub's 3,200
-- part budget, and puts a player who disconnected inside back in the hub on rejoin. Loaded
-- by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local check = ctx.check
	local eq = ctx.eq
	local test = ctx.test
	local fs = ctx.fs
	local SRC = ctx.GAME .. "/shared/src/"

	print("ot-467 realm entry")

	local Rules = ctx.loadModule(SRC .. "shared/PersonalRealmRules.luau")

	local OWNER, OTHER = 42, 7
	local function seen(over: { [string]: any }?): any
		local s: { [string]: any } = {
			userId = OWNER,
			slot = 3,
			slotOwner = OWNER,
			alive = true,
			inHub = true,
			distance = 6,
		}
		for k, v in over or {} do
			s[k] = v
		end
		return s
	end

	test("OT-467 the owner may enter their own Realm from beside the anchor", function()
		local book = Rules.newBook()
		local ok, why = Rules.checkEnter(book, seen())
		check(ok, "allowed (" .. tostring(why) .. ")")
		eq(Rules.Visit, "private", "Private until parties ship (D291)")
	end)

	test("OT-467 requests for other players' Realms, dead characters and far anchors are refused", function()
		local book = Rules.newBook()
		local function refused(over: any, reason: string)
			local ok, why = Rules.checkEnter(book, seen(over))
			check(not ok, reason .. ": refused")
			eq(why, reason, reason)
		end
		-- another Rifter's pad (the requester is not its owner), an unowned pad, no slot
		refused({ userId = OTHER }, "not_owner")
		refused({ slotOwner = OTHER }, "not_owner")
		refused({ slotOwner = false }, "not_owner")
		refused({ slot = false }, "not_owner")
		refused({ alive = false }, "dead")
		refused({ inHub = false }, "not_in_hub")
		refused({ distance = Rules.MaxAnchorDistance + 0.5 }, "too_far")
		refused({ distance = 0 / 0 }, "too_far")
		refused({ distance = math.huge }, "too_far")
		-- already inside: no second entry
		Rules.enter(book, OWNER, 3)
		local ok, why = Rules.checkEnter(book, seen())
		check(not ok and why == "inside", "already inside")
		-- return: only from inside, and only alive
		local fresh = Rules.newBook()
		check(not Rules.checkReturn(fresh, OWNER, true), "not inside: no return")
		Rules.enter(fresh, OWNER, 3)
		check(not Rules.checkReturn(fresh, OWNER, false), "dead: no return move (the respawn ends it)")
		check(Rules.checkReturn(fresh, OWNER, true), "inside and alive: return")
	end)

	test("OT-467 the server records who is inside; one floor per occupied pocket", function()
		local book = Rules.newBook()
		check(Rules.enter(book, OWNER, 3), "first visit makes a floor")
		eq(book.inside[OWNER], 3, "recorded inside slot 3")
		eq(Rules.floorCount(book), 1, "one floor")
		check(Rules.enter(book, OTHER, 5), "another pocket gets its own floor")
		eq(Rules.floorCount(book), 2, "two floors")
		eq(Rules.leave(book, OWNER), 3, "leaving removes the floor")
		eq(book.inside[OWNER], nil, "no longer inside")
		eq(Rules.floorCount(book), 1, "one left")
		eq(Rules.leave(book, OWNER), nil, "a second leave changes nothing")
		-- every slot occupied stays inside the hub's 3,200 server part budget
		local Config = ctx.Config
		local slots = Config.Hub.PlotSlots
		eq(Rules.floorBudget(slots), slots * Rules.FloorParts, "one part per pocket")
		local process = require("@lune/process")
		local run = process.exec("lune", { "run", ctx.GAME .. "/tools/hub_budget.luau" })
		check(run.ok, "hub_budget passes")
		local peak = tonumber(run.stdout:match("Hub peak steady total%s+(%d+)"))
		check(peak ~= nil, "hub peak total read")
		if peak then
			check(
				peak + Rules.floorBudget(slots) <= Rules.HubPartBudget,
				`hub {peak} + {Rules.floorBudget(slots)} floors within {Rules.HubPartBudget}`
			)
		end
	end)

	test("OT-467 a player who disconnects inside returns to the hub on rejoin", function()
		local book = Rules.newBook()
		Rules.enter(book, OWNER, 3)
		eq(Rules.disconnect(book, OWNER), 3, "their floor goes")
		eq(book.inside[OWNER], nil, "not inside any more")
		check(Rules.rejoin(book, OWNER), "on rejoin: back to the hub")
		check(not Rules.rejoin(book, OWNER), "only once")
		-- a player who left from the hub is not moved
		check(not Rules.rejoin(book, OTHER), "left from the hub: nothing to do")
		Rules.enter(book, OTHER, 5)
		Rules.leave(book, OTHER)
		Rules.disconnect(book, OTHER)
		check(not Rules.rejoin(book, OTHER), "returned before leaving: nothing to do")
		-- entering again clears a stale rejoin mark
		Rules.enter(book, OWNER, 3)
		Rules.disconnect(book, OWNER)
		Rules.enter(book, OWNER, 3)
		check(not Rules.rejoin(book, OWNER), "a fresh visit replaced it")
	end)

	test("OT-467 pocket geometry matches the client's clearing", function()
		local ps = ctx.loadModule(SRC .. "shared/PlotState.luau")
		local renderer = ctx.loadModule(SRC .. "client/PlotRenderer.luau")
		local templates = ctx.loadModule(SRC .. "shared/PersonalRealmTemplates.luau")
		for tier = 1, 3 do
			local state = ps.maximal()
			state.pocketTier = tier
			local plan = templates.layout(ps, renderer.Palettes, ps.encode(state))
			eq(Rules.pocketSize(tier), plan.size, "tier " .. tier .. " size")
			local _, sy, sz = Rules.spawnOffset(plan.size)
			eq(sz, plan.riftZ - 11, "spawn in front of the return rift")
			check(sy > 0, "above the floor")
		end
		eq(Rules.pocketSize(nil), 48, "missing tier: the starter clearing")
		local x1, y1 = Rules.origin(1)
		local x2 = Rules.origin(2)
		check(y1 > 1000 and math.abs(x2 - x1) > 500, "pockets are isolated, far above the hub")
		-- the same origins the client has always rendered at (OT-188)
		local cf = ctx.roblox.CFrame
		local client = ctx.loadModule(SRC .. "client/PersonalRealmClient.luau", { CFrame = cf })
		local route = client.route(4, OWNER, OWNER, cf.new(0, 4, 0))
		local ox, oy, oz = Rules.origin(4)
		check((route.origin.Position - ctx.roblox.Vector3.new(ox, oy, oz)).Magnitude < 0.001, "same origin")
	end)

	test("OT-467 HubSafety leaves a visitor inside their own pocket alone; everyone else is still void", function()
		local v = ctx.roblox.Vector3
		local layout = ctx.loadModule(SRC .. "shared/HubLayout.luau")
		local env = {
			game = {
				GetService = function()
					return {
						WaitForChild = function()
							return {
								WaitForChild = function(_, key: string)
									return key
								end,
							}
						end,
					}
				end,
			},
			require = function(n: any)
				return if n == "HubLayout" then layout elseif n == "PersonalRealmRules" then Rules else {}
			end,
			Vector3 = v,
		}
		local Safety = ctx.loadModule(ctx.GAME .. "/places/hub/src/server/HubSafety.luau", env)
		local function player(attrs: { [string]: any }): any
			return {
				GetAttribute = function(_, k: string)
					return attrs[k]
				end,
			}
		end
		local x, y, z = Rules.origin(3)
		local inPocket = v.new(x + 10, y + 4, z + 8)
		check(Safety.inVoid(inPocket), "a pocket is outside the hub's bounds")
		local visitor = player({ ex_realm_slot = 3, ex_plot_slot = 3 })
		check(Safety.inRealm(visitor, inPocket), "a recorded visitor in their own pocket is exempt")
		local edge = v.new(x + Rules.LeaveRadius - 1, y, z)
		check(Safety.inRealm(visitor, edge), "anywhere within the pocket's bounds")
		check(not Safety.inRealm(visitor, v.new(x + Rules.LeaveRadius + 1, y, z)), "outside the pocket: void")
		check(not Safety.inRealm(visitor, v.new(x, y - 200, z)), "fell far below the pocket: void")
		check(not Safety.inRealm(visitor, v.new(0, -160, 0)), "in the hub's void: still void")
		local other = Rules.origin(5)
		check(not Safety.inRealm(visitor, v.new(other, y + 4, z)), "another pocket: void")
		check(not Safety.inRealm(player({}), inPocket), "no visit recorded: void")
		check(not Safety.inRealm(player({ ex_realm_slot = 3, ex_plot_slot = 5 }), inPocket), "not their own Realm")
		check(not Safety.inRealm(player({ ex_realm_slot = "3", ex_plot_slot = "3" }), inPocket), "numbers only")
		-- the loop still corrects everyone inVoid catches; only the exemption skips a player
		local src = fs.readFile(ctx.GAME .. "/places/hub/src/server/HubSafety.luau")
		local voidAt = src:find("not HubSafety.inVoid(root.Position)", 1, true)
		local realmAt = src:find("or HubSafety.inRealm(player, root.Position)", 1, true)
		check(voidAt ~= nil and realmAt ~= nil and voidAt < realmAt, "exemption checked only for void positions")
		local service = fs.readFile(SRC .. "server/PersonalRealmService.luau")
		check(
			service:find('Service.InsideAttribute = "ex_realm_slot"', 1, true) ~= nil,
			"same attribute as the service"
		)
	end)

	test("OT-467 the server moves the character; the client only asks and renders", function()
		local server = fs.readFile(SRC .. "server/PersonalRealmService.luau")
		local client = fs.readFile(SRC .. "client/PersonalRealmClient.luau")
		-- requests: server prompts, so the server gets the real Player and picks the slot itself
		check(server:find("prompt.Triggered:Connect(enter)", 1, true) ~= nil, "enter is a server request")
		check(server:find("returnTo(player)", 1, true) ~= nil, "return is a server request")
		check(server:find('local slot = player:GetAttribute("ex_plot_slot")', 1, true) ~= nil, "own slot only")
		check(server:find('AntiCheat.cooldown(player, "realm_request"', 1, true) ~= nil, "rate limited")
		local checkAt = server:find("Rules.checkEnter(book, seen)", 1, true)
		local moveAt = server:find("place(player, spawnFor(s))", 1, true)
		check(checkAt ~= nil and moveAt ~= nil and checkAt < moveAt, "checked before the server moves it")
		check(server:find("character:PivotTo(target)", 1, true) ~= nil, "the server moves the character")
		-- every server move (enter, return, fall recovery, rejoin) goes through place(), which
		-- tells AntiCheat before the move, so the move is not flagged and undone
		local placeBody = server:match("local function place%(.-\nend\n")
		check(placeBody ~= nil, "place() found")
		if placeBody then
			local graceAt = placeBody:find("AntiCheat.allowTeleport(player)", 1, true)
			local pivotAt = placeBody:find("character:PivotTo(target)", 1, true)
			check(graceAt ~= nil and pivotAt ~= nil and graceAt < pivotAt, "teleport grace before the move")
		end
		local _, pivots = server:gsub("PivotTo%(", "")
		eq(pivots, 1, "no server move bypasses place()")
		check(server:find("player:SetAttribute(Service.InsideAttribute, s)", 1, true) ~= nil, "records inside")
		check(server:find("Rules.disconnect(book, player.UserId)", 1, true) ~= nil, "disconnects recorded")
		check(server:find("Rules.rejoin(book, player.UserId)", 1, true) ~= nil, "rejoin handled")
		check(server:find("part.Anchored = true", 1, true) ~= nil, "the floor is solid")
		check(server:find("part.CanCollide = true", 1, true) ~= nil, "and collides")
		-- the client no longer moves the character or builds its own way in
		check(not client:find("PivotTo", 1, true), "the client never moves the character")
		check(not client:find("setStepHandler", 1, true), "no client-side step-through")
		check(client:find('"ex_realm_slot"', 1, true) ~= nil, "it renders what the server recorded")
		-- the hub starts it once, guarded
		local main = fs.readFile(ctx.GAME .. "/places/hub/src/server/Main.server.luau")
		check(main:find('step("PersonalRealmService"', 1, true) ~= nil, "started by the hub")
	end)
end

-- Tests: OT-206 Drop Select screen
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local ManifestSchema = _ExtractTestCtx.ManifestSchema
	local SHARED = _ExtractTestCtx.SHARED
	local SafeArea = _ExtractTestCtx.SafeArea
	local Strings = _ExtractTestCtx.Strings
	local UiTheme = _ExtractTestCtx.UiTheme
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-206: the Drop Select screen (client/DropSelect.luau)
	local function ot206Tests()
		local deps206: { [string]: any } = {
			Controls = loadModule(SHARED .. "Controls.luau"),
			SafeArea = SafeArea,
			Strings = Strings,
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
			return deps206[name] or error("unexpected require " .. tostring(name))
		end
		env.os = os
		local Screen = loadModule(GAME .. "/shared/src/client/DropSelect.luau", env)
		local info = {
			id = "dust_creek",
			name = "Dust Creek",
			regions = { "dust_creek", "old_mesa", "quarry" },
			unlocks = { old_mesa = { kind = "open" }, quarry = { kind = "date", utc = "2027-01-15" } },
			rifts = {
				dust_creek = {
					{ id = "west_ridge", name = "West Ridge", blurb = "High ground over the trail" },
					{ id = "south_track", name = "South Track", default = true },
				},
				old_mesa = { { id = "mesa_top", name = "Mesa Top" } },
			},
		}
		local today = "2026-12-07"
		local function state(leaderId: number, extra: { [string]: any }?): any
			local st = {
				phase = "select",
				mapId = "dust_creek",
				leaderId = leaderId,
				regionId = "dust_creek",
				riftId = "south_track",
				secondsLeft = 14,
			}
			for k, v in extra or {} do
				st[k] = v
			end
			return st
		end

		test("OT-206 Drop Select view: cards, locks in words, rifts with tags, timer and waiting line", function()
			local v = Screen.view(state(1, { lastRiftId = "west_ridge" }), info, 1, "Alex", today, 20)
			check(v.leader, "the leader")
			eq(#v.cards, 3, "three region cards")
			eq(v.cards[1].name, "Dust Creek", "the default region is the map's name")
			eq(v.cards[2].name, "Old Mesa", "other regions read as words")
			check(v.cards[1].selected and v.cards[1].open, "the opening region is highlighted")
			check(not v.cards[3].open, "a date-locked region is closed")
			eq(v.cards[3].note, "Locked · Opens 2027-01-15", "the lock is said in words, with the date")
			eq(#v.rows, 2, "the region's rifts")
			eq(v.rows[2].tags[1], "Default", "the default tag")
			eq(v.rows[1].tags[1], "Last drop", "the last drop tag")
			eq(v.rows[1].blurb, "High ground over the trail", "the blurb")
			check(v.rows[2].selected, "the pick is highlighted")
			eq(v.timerText, "Dropping in 14s", "timer text")
			eq(v.fraction, 0.7, "timer bar")
			eq(v.waitingText, nil, "the leader has no waiting line")
			local member = Screen.view(state(1), info, 2, "Alex", today, 20)
			check(not member.leader, "a member")
			eq(member.waitingText, "Waiting for Alex to choose", "members wait for the leader by name")
			local live =
				Screen.view(state(1, { regionId = "old_mesa", riftId = "mesa_top" }), info, 2, "Alex", today, 20)
			check(live.cards[2].selected and live.rows[1].selected, "the leader's highlight shows live for members")
			local opened = Screen.view(state(1), info, 1, "Alex", "2027-01-15", 20)
			check(opened.cards[3].open, "open on its date")
			local nounlock = { id = "x", name = "X", regions = { "x", "y" } }
			local _, soon = Screen.regionStatus(nounlock, "y", today)
			eq(soon, "Locked · Opening soon", "no unlock data: opening soon (fail closed)")
		end)

		test("OT-206 Drop Select: one-region maps hide the region row; locked regions cannot be picked", function()
			local one = { id = "forest_cabin", name = "Forest Cabin", regions = { "forest_cabin" } }
			local v = Screen.view(
				{ phase = "select", mapId = "forest_cabin", leaderId = 1, regionId = "forest_cabin", secondsLeft = 20 },
				one,
				1,
				"Alex",
				today,
				20
			)
			eq(#v.cards, 0, "no region cards")
			eq(Screen.cardWidth(1, 500), 0, "no region row width")
			eq(#v.rows, 0, "no rifts listed (the map server's default)")
			local lead = Screen.view(state(1), info, 1, "Alex", today, 20)
			check(not Screen.canPick(lead, "region", "quarry"), "a locked region is not selectable")
			check(Screen.canPick(lead, "region", "old_mesa"), "an open region is")
			check(not Screen.canPick(lead, "rift", "mesa_top"), "another region's rift is not")
			check(Screen.canPick(lead, "confirm", nil), "the leader can drop in")
			local member = Screen.view(state(1), info, 2, "Alex", today, 20)
			check(not Screen.canPick(member, "confirm", nil), "a member picks nothing")
			local order = Screen.controls(lead)
			eq(order[1], "drop_in", "Drop in is first in the focus order")
			eq(order[#order], "leave", "Leave squad last")
			check(table.find(order, "region:quarry") == nil, "a locked card is not in the focus order")
			eq(table.concat(Screen.controls(member), ","), "leave", "a member's only control is Leave squad")
		end)

		test(
			"OT-206 Drop Select build: one selectable button per control, text floors, layout in the safe area",
			function()
				local clicks: { [any]: () -> () } = {}
				local function make(class: string, props: { [string]: any }): any
					local i = roblox.Instance.new(class)
					for k, val in props do
						if k ~= "Parent" then
							i[k] = val
						end
					end
					i.Parent = props.Parent
					return i
				end
				local fakeUi = {
					Colors = {
						Accent = roblox.Color3.fromRGB(120, 255, 140),
						Panel = roblox.Color3.fromRGB(16, 18, 24),
						Text = roblox.Color3.fromRGB(238, 240, 244),
						Button = roblox.Color3.fromRGB(30, 33, 42),
						Warn = roblox.Color3.fromRGB(255, 200, 90),
						Dim = roblox.Color3.fromRGB(150, 156, 170),
					},
					make = make,
					label = function(parent, text, size, props)
						local l =
							make("TextLabel", { Size = size, Text = text, BackgroundTransparency = 1, Parent = parent })
						for k, val in props or {} do
							if k ~= "Scale" then
								l[k] = val
							end
						end
						return l
					end,
					button = function(parent, text, size, onClick)
						local b = make("TextButton", { Size = size, Text = text, Parent = parent })
						clicks[b] = onClick
						return b
					end,
					list = function(parent, size)
						local sf = make("ScrollingFrame", { Size = size, Selectable = false, Parent = parent })
						make("UIListLayout", { Parent = sf })
						return sf
					end,
					clear = function(container)
						for _, c in container:GetChildren() do
							if not c:IsA("UIListLayout") then
								c:Destroy()
							end
						end
					end,
					minText = function(label, min)
						local c = make("UITextSizeConstraint", { Parent = label })
						c.MinTextSize, c.MaxTextSize = min, math.floor(min * 1.5)
					end,
				}
				local log: { string } = {}
				local handlers = {
					onPick = function(kind, id)
						table.insert(log, if id then `{kind}:{id}` else kind)
					end,
					onLeave = function()
						table.insert(log, "leave")
					end,
				}
				for _, who in { 1, 2 } do
					local v = Screen.view(state(1), info, who, "Alex", today, 20)
					local content = roblox.Instance.new("Frame")
					local built = Screen.build(content, fakeUi, v, handlers)
					local controls = Screen.controls(v)
					local selectable = 0
					for _, d in content:GetDescendants() do
						if d:IsA("GuiButton") and d.Selectable and d.Visible then
							selectable += 1
						end
						if d:IsA("TextLabel") or d:IsA("TextButton") then
							local c = d:FindFirstChildOfClass("UITextSizeConstraint")
							check(c ~= nil and c.MinTextSize >= 12, `{d.Name}: text at least 12 (UITextSizeConstraint)`)
						end
					end
					eq(selectable, #controls, `viewer {who}: one selectable button per control`)
					for _, id in controls do
						local b = built.buttons[id]
						check(b ~= nil and b:IsDescendantOf(content), `{id} is on the panel`)
						if b then
							local before = #log
							clicks[b]()
							local want = if id == "drop_in" then "confirm" else id
							eq(log[before + 1], want, `{id} does what it says`)
						end
					end
					check(built.waiting.Visible == (who ~= 1), "the waiting line shows for members only")
					check(built.dropIn.Visible == (who == 1), "Drop in shows for the leader only")
					check(built.list:IsA("ScrollingFrame"), "the rift rows scroll")
					-- a locked card's tap does nothing
					local locked = content:FindFirstChild("Region_quarry", true)
					check(locked ~= nil and not locked.Selectable, "the locked card cannot be selected")
					if locked then
						local before = #log
						clicks[locked]()
						eq(#log, before, "tapping a locked card sends nothing")
					end
				end
				for _, sc in { { 1024, 473, 1 }, { 1280, 720, 1 }, { 1920, 1080, 1.15 }, { 3840, 2160, 2 } } do
					local area = SafeArea.area(sc[1], sc[2], 0.05)
					for _, hints in { true, false } do
						local r = Screen.rect(sc[1], sc[2], sc[3], 0.05, hints)
						check(SafeArea.inside(r, area), `panel inside the safe area at {sc[1]}x{sc[2]}`)
						check(r.y >= area.y + SafeArea.TopReserve * sc[3] - 0.5, "below the top bar")
					end
				end
				local phone = Screen.rect(1024, 473, 1, 0.05, true)
				check(phone.w >= 3 * Screen.MinCardWidth + 2 * Screen.CardGap, "three cards fit across on a phone")
				check(Screen.cardWidth(3, phone.w) >= Screen.MinCardWidth, "cards fit at 1024x473")
				check(UiTheme.Touch >= 44, "targets are at least 44 px")
			end
		)

		test("OT-206 Drop Select: hints, focus trap, strings clean, HubHud opens it", function()
			local ctl = deps206.Controls
			eq(table.concat(ctl.DropSelectHints, ","), "dropIn,leave,region", "hint entries")
			for _, a in ctl.DropSelectHints do
				check(ctl.Actions[a] ~= nil, a .. " is an action")
			end
			local src = fs.readFile(GAME .. "/shared/src/client/DropSelect.luau")
			for _, needle in
				{
					"trap = true",
					"Enum.KeyCode.ButtonL1",
					"Enum.KeyCode.ButtonR1",
					"Nav.close(DropSelectScreen.Panel)",
					"hints = Controls.DropSelectHints",
					'Net.get("DropPick"):FireServer',
				}
			do
				check(string.find(src, needle, 1, true) ~= nil, "screen has " .. needle)
			end
			check(
				string.find(src, "ButtonX", 1, true) == nil and string.find(src, "DPad", 1, true) == nil,
				"Drop and Settings binds untouched"
			)
			local banned = { "blood", "gore", "corpse", "kill", "dead", "beer", "whiskey", "saloon" }
			for _, w in ManifestSchema.AlcoholWords do
				table.insert(banned, w)
			end
			for key, text in Strings.en do
				if string.sub(key, 1, 5) == "drop." then
					local lower = string.lower(text)
					for _, w in banned do
						check(string.find(lower, w, 1, true) == nil, `{key} has no "{w}"`)
					end
				end
			end
			local hud = fs.readFile(GAME .. "/shared/src/client/HubHud.luau")
			check(
				string.find(hud, "DropSelectScreen.update(s)", 1, true) ~= nil,
				"HubHud hands SquadState to the screen"
			)
			check(string.find(hud, "DropSelectScreen.mount(", 1, true) ~= nil, "HubHud mounts the screen")
			check(
				string.find(hud, "EX_DropIn", 1, true) == nil,
				"the OT-205 stand-in A bind is gone (A selects inside the modal)"
			)
		end)
	end
	ot206Tests()
end

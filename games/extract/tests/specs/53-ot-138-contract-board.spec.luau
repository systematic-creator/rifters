-- Tests: OT-138 contract board
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local MapList = _ExtractTestCtx.MapList
	local SHARED = _ExtractTestCtx.SHARED
	local SafeArea = _ExtractTestCtx.SafeArea
	local UiTheme = _ExtractTestCtx.UiTheme
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- OT-138: contract board (hub) and raid quest tracker ------------------------------------
	-- (a function, not a do block: the main chunk is out of local registers)
	local function ot138Tests()
		local Q138 = loadModule(SHARED .. "Quests/init.luau")
		local deps138: { [string]: any } = {
			Controls = loadModule(SHARED .. "Controls.luau"),
			InputMode = loadModule(SHARED .. "InputMode.luau"),
			MapList = MapList,
			Quests = Q138,
			SafeArea = SafeArea,
			UiTheme = UiTheme,
		}
		local function clientEnv(): { [string]: any }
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
				return deps138[name] or error("unexpected require " .. tostring(name))
			end
			env.pcall = pcall
			env.os = os
			return env
		end
		local Tracker = loadModule(GAME .. "/shared/src/client/QuestTracker.luau", clientEnv())
		local Board = loadModule(GAME .. "/shared/src/client/ContractBoard.luau", clientEnv())
		local horrorPool = loadModule(SHARED .. "Quests/contracts/horror.luau")
		local byId: { [string]: any } = {}
		for _, c in horrorPool.contracts do
			byId[c.id] = c
		end
		local horrorFaction = loadModule(SHARED .. "Factions/horror.luau")
		local accents = { horror = horrorFaction.booth.accent }
		local now = 20430 * 86400 + 100
		local day = Q138.period("daily", now)
		local ids = {}
		for _, c in horrorPool.contracts do
			if c.tier == "daily" then
				table.insert(ids, c.id)
			end
		end
		table.sort(ids)
		local function attrOf(n: number, progress: number?): string
			local parts = {}
			for i = 1, n do
				table.insert(parts, `{ids[i]}@d{day}={progress or i}/{byId[ids[i]].target.count}`)
			end
			return table.concat(parts, ";")
		end
		local function isDanger(rgb: { number }): boolean
			local d = UiTheme.Palette.Danger
			return rgb[1] == d[1] and rgb[2] == d[2] and rgb[3] == d[3]
		end

		test("OT-138 tracker: builds for 0, 1 and 3 contracts from a fake ex_quest attribute", function()
			check(#ids >= 3, "the horror pool has three daily contracts")
			for _, empty in { nil :: any, "", "garbage", "x=1/0" } do
				local m = Tracker.model(empty, { contracts = byId, accents = accents, now = now })
				eq(#m.lines, 0, "no contracts: the card is hidden")
			end
			local one =
				Tracker.model(attrOf(1), { contracts = byId, accents = accents, now = now, mapId = "slasher_town" })
			eq(#one.lines, 1, "one contract, one line")
			eq(one.count, 1, "one counted")
			local c1 = byId[ids[1]]
			eq(one.lines[1].text, `{c1.title}  1/{c1.target.count}`, "title and progress")
			check(one.lines[1].color == accents.horror, "faction accent colour")
			local three = Tracker.model(attrOf(3), { contracts = byId, accents = accents, now = now })
			eq(#three.lines, 3, "three contracts collapsed: one line each")
			for _, l in three.lines do
				check(not isDanger(l.color), "never the danger red")
			end
			for page = 1, 3 do
				local m = Tracker.model(
					attrOf(3),
					{ contracts = byId, accents = accents, now = now, expanded = true, page = page }
				)
				check(#m.lines <= Tracker.MaxLines, "expanded page fits five lines")
				eq(m.pages, 2, "three contracts make two pages")
				eq(m.page, math.min(page, 2), "the page is clamped")
			end
			local first = Tracker.model(attrOf(3), { contracts = byId, now = now, expanded = true, page = 1 })
			eq(#first.lines, 5, "header plus two contracts of two lines")
			eq(first.lines[1].text, "Contracts  1/2", "page header")
			local second = Tracker.model(attrOf(3), { contracts = byId, now = now, expanded = true, page = 2 })
			eq(#second.lines, 3, "the last page holds one contract")
			-- more contracts than lines: the last collapsed line counts the rest
			local many = {}
			for i = 1, 7 do
				table.insert(many, `c{i}_x@d{day}=0/5`)
			end
			local packed = Tracker.model(table.concat(many, ";"), { now = now })
			eq(#packed.lines, Tracker.MaxLines, "at most five lines")
			eq(packed.lines[5].text, "+3 more", "the rest are counted")
		end)

		test("OT-138 tracker: grey (never red) for lost, expired and off-map contracts", function()
			local grey = Tracker.Grey
			local function only(opts: any): any
				opts.contracts, opts.accents = byId, accents
				return Tracker.model(attrOf(1), opts).lines[1]
			end
			eq(only({ now = now }).status, "active", "counts")
			eq(only({ now = now, lost = true }).status, "lost", "downed")
			check(only({ now = now, lost = true }).color == grey, "lost is grey")
			eq(only({ now = now + 2 * 86400 }).status, "expired", "an old daily")
			check(only({ now = now + 2 * 86400 }).color == grey, "expired is grey")
			local scope = byId[ids[1]].scope
			local elsewhere = if scope.maps and scope.maps[1] == "dust_creek" then "slasher_town" else "dust_creek"
			eq(only({ now = now, mapId = elsewhere, mapList = MapList }).status, "offmap", "another map")
			check(only({ now = now, mapId = elsewhere, mapList = MapList }).color == grey, "off-map is grey")
			local done = Tracker.model(attrOf(1, 99), { contracts = byId, accents = accents, now = now, lost = true })
			eq(done.lines[1].status, "done", "a finished count stays done")
			check(not isDanger(grey), "grey is not the danger colour")
			local src = fs.readFile(GAME .. "/shared/src/client/QuestTracker.luau")
			check(
				string.find(src, "GetAttributeChangedSignal(QuestTracker.Attribute)", 1, true) ~= nil,
				"updates follow the attribute"
			)
			check(not string.find(src, "Palette.Danger", 1, true), "the tracker never uses the danger colour")
			check(not string.find(src, "FireServer", 1, true), "the tracker sends nothing")
		end)

		test("OT-138 tracker: the card stays inside the 5 % safe area, clear of the timer and status line", function()
			local screens =
				{ { 1024, 473, 1 }, { 1280, 720, 1 }, { 1920, 1080, 1.15 }, { 3840, 2160, 2 }, { 800, 360, 0.8 } }
			for _, sc in screens do
				local w, h, s = sc[1], sc[2], sc[3]
				local area = SafeArea.area(w, h, 0.05)
				local rects = deps138.InputMode.raidHudRects({}, w, h, "gamepad", 1, false, s, 0.05)
				for lines = 1, Tracker.MaxLines do
					for _, tv in { false, true } do
						local r = Tracker.cardRect(w, h, s, 0.05, lines, tv, { rects.timer, rects.status })
						check(SafeArea.inside(r, area), `card inside the safe area at {w}x{h}, {lines} lines`)
						check(r.w > 0 and r.h > 0, "the card has room")
						check(not deps138.InputMode.overlaps(r, rects.timer), `clear of the timer at {w}x{h}`)
						check(not deps138.InputMode.overlaps(r, rects.status), `clear of the status line at {w}x{h}`)
						check(r.x + r.w <= w * 0.5, "the card stays on the left half")
					end
				end
			end
			eq(Tracker.textSize(false), 12, "phone text floor")
			eq(Tracker.textSize(true), 18, "TV text floor")
			local ui = fs.readFile(GAME .. "/shared/src/client/Ui.luau")
			check(string.find(ui, 'WaitForChild("QuestTracker")', 1, true) ~= nil, "Ui hooks the tracker")
		end)

		-- a QuestState snapshot with every button kind
		local view = {
			active = {
				{
					key = "a_one@d1",
					id = "a_one",
					title = "Ready one",
					faction = "horror",
					tier = "daily",
					state = "ready",
					progress = 6,
					count = 6,
					coins = 50,
					cp = 20,
				},
				{
					key = "b_two@d1",
					id = "b_two",
					title = "Active",
					faction = "western",
					tier = "daily",
					state = "active",
					progress = 2,
					count = 6,
					coins = 50,
					cp = 0,
				},
				{
					key = "c_three@w1",
					id = "c_three",
					title = "Shared",
					faction = "horror",
					tier = "weekly",
					state = "active",
					shared = true,
					progress = 0,
					count = 3,
					coins = 200,
					cp = 0,
				},
				{
					key = "f_free@d1",
					id = "f_free",
					title = "Freelance held",
					tier = "daily",
					state = "active",
					progress = 0,
					count = 4,
					coins = 30,
					cp = 0,
				},
			},
			offers = {
				{
					key = "d_offer@d1",
					id = "d_offer",
					title = "Posted",
					faction = "western",
					tier = "daily",
					state = "offered",
					coins = 40,
					cp = 10,
				},
				{
					key = "e_locked@d1",
					id = "e_locked",
					title = "Locked",
					faction = "horror",
					tier = "daily",
					state = "offered",
					locked = true,
					coins = 40,
					cp = 10,
				},
				{
					key = "g_job@d1",
					id = "g_job",
					title = "Job",
					tier = "daily",
					state = "offered",
					coins = 20,
					cp = 0,
				},
			},
			caps = { payoutsLeft = 3, coinsLeft = 600, cpLeft = 120 },
		}

		test("OT-138 board: buttons per contract state, tabs and rows", function()
			eq(table.concat(Board.actions({ state = "offered" }), ","), "accept", "offer")
			eq(#Board.actions({ state = "offered", locked = true }), 0, "locked offer")
			eq(table.concat(Board.actions({ state = "ready" }), ","), "claim", "ready")
			eq(table.concat(Board.actions({ state = "active" }), ","), "share,abandon", "active")
			eq(table.concat(Board.actions({ state = "active", shared = true }), ","), "abandon", "already shared")
			local faction = Board.rows(view, "faction", "western")
			local keys = {}
			for _, r in faction do
				if r.kind == "contract" then
					table.insert(keys, r.key)
				end
			end
			eq(
				table.concat(keys, ","),
				"b_two@d1,a_one@d1,c_three@w1,d_offer@d1,e_locked@d1",
				"faction tab, opener first"
			)
			local free = Board.rows(view, "freelance")
			local freeKeys = {}
			for _, r in free do
				if r.kind == "contract" then
					table.insert(freeKeys, r.key)
				end
			end
			eq(table.concat(freeKeys, ","), "f_free@d1,g_job@d1", "freelance tab")
			eq(Board.rows(nil, "faction")[1].kind, "empty", "before the first QuestState")
			eq(#Board.Tabs, 2, "two tabs")
		end)

		test("OT-138 board: every panel control is reachable by gamepad focus, text at least 12", function()
			local clicks: { [any]: () -> () } = {}
			local function make(class: string, props: { [string]: any }): any
				local i = roblox.Instance.new(class)
				for k, v in props do
					if k ~= "Parent" then
						i[k] = v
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
					for k, v in props or {} do
						if k ~= "Scale" then
							l[k] = v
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
					local s = make("ScrollingFrame", { Size = size, Selectable = false, Parent = parent })
					make("UIListLayout", { Parent = s })
					return s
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
			local log = {}
			local handlers = {
				onAction = function(action, key)
					table.insert(log, action .. ":" .. key)
				end,
				onTab = function(t)
					table.insert(log, "tab:" .. t)
				end,
				onClose = function()
					table.insert(log, "close")
				end,
			}
			local content = roblox.Instance.new("Frame")
			local built = Board.build(content, fakeUi, view, "faction", nil, handlers)
			for _, tab in Board.Tabs do
				Board.fill(built, fakeUi, view, tab, nil, handlers)
				local controls = Board.controls(view, tab)
				local buttons = {}
				for _, d in content:GetDescendants() do
					if d:IsA("GuiButton") then
						table.insert(buttons, d)
						check(d.Selectable, d.Name .. " can be selected with a controller")
						local cur = d
						while cur and cur ~= content do
							check(cur.Visible ~= false, d.Name .. " is shown")
							cur = cur.Parent
						end
					end
					if d:IsA("TextLabel") or d:IsA("TextButton") then
						local c = d:FindFirstChildOfClass("UITextSizeConstraint")
						check(c ~= nil and c.MinTextSize >= 12, `{d.Name}: text at least 12`)
					end
				end
				eq(#buttons, #controls, tab .. ": one button per control")
				for _, id in controls do
					local b = built.buttons[id]
					check(b ~= nil and b:IsDescendantOf(content), `{tab}: {id} is on the panel`)
					if b then
						local before = #log
						clicks[b]()
						eq(log[before + 1], id, `{id} does what it says`)
					end
				end
			end
			local area = SafeArea.area(1920, 1080, 0.05)
			for _, sc in { { 1024, 473, 1 }, { 1280, 720, 1 }, { 1920, 1080, 1.15 }, { 3840, 2160, 2 } } do
				local r = Board.rect(sc[1], sc[2], sc[3], 0.05, true)
				check(
					SafeArea.inside(r, SafeArea.area(sc[1], sc[2], 0.05)),
					`board panel inside the safe area at {sc[1]}x{sc[2]}`
				)
			end
			check(SafeArea.inside(Board.rect(1920, 1080, 1, 0.05, false), area), "board inside without hints")
			local src = fs.readFile(GAME .. "/shared/src/client/ContractBoard.luau")
			for _, needle in
				{
					"trap = true",
					"Enum.KeyCode.ButtonL1",
					"Enum.KeyCode.ButtonR1",
					"Enum.KeyCode.ButtonY",
					"Controls.PanelHints",
				}
			do
				check(string.find(src, needle, 1, true) ~= nil, "ContractBoard has " .. needle)
			end
			local hud = fs.readFile(GAME .. "/shared/src/client/HubHud.luau")
			check(
				string.find(hud, "ContractBoard.mount(gui, panel, closePanel)", 1, true) ~= nil,
				"HubHud mounts the board"
			)
			local faction = fs.readFile(GAME .. "/shared/src/client/FactionPanel.luau")
			check(
				string.find(faction, "ContractBoard.link(list, f.id, order)", 1, true) ~= nil,
				"the Quests tab links to the board"
			)
		end)

		test("OT-138 board prop: budget, prompt and clearance from the plaza footprints", function()
			local env = table.clone(buildEnv)
			env.script = {}
			local Prop = loadModule(GAME .. "/places/hub/src/server/HubContractBoard.luau", env)
			local root = roblox.Instance.new("Folder")
			local face = Prop.build(root)
			local model = root:FindFirstChild("ContractBoard")
			check(model ~= nil, "the board model")
			local parts, minX, maxX, minZ, maxZ = 0, math.huge, -math.huge, math.huge, -math.huge
			for _, d in model:GetDescendants() do
				check(not d:IsA("Light"), "no lights")
				if d:IsA("BasePart") then
					parts += 1
					check(d.Anchored, d.Name .. " anchored")
					check(d.Material ~= roblox.Enum.Material.Neon and d.Transparency == 0, d.Name .. " opaque, no Neon")
					local half = d.Size / 2
					for _, sx in { -1, 1 } do
						for _, sz in { -1, 1 } do
							local p = d.CFrame * roblox.Vector3.new(sx * half.X, 0, sz * half.Z)
							minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
							minZ, maxZ = math.min(minZ, p.Z), math.max(maxZ, p.Z)
						end
					end
				end
			end
			check(parts <= 40, "40 parts or less: " .. parts)
			local prompt = face:FindFirstChildOfClass("ProximityPrompt")
			check(prompt ~= nil and prompt.GamepadKeyCode == roblox.Enum.KeyCode.ButtonX, "X opens it")
			local function boxGap(x0, x1, z0, z1): number
				local dx = math.max(x0 - maxX, minX - x1, 0)
				local dz = math.max(z0 - maxZ, minZ - z1, 0)
				return math.sqrt(dx * dx + dz * dz)
			end
			check(boxGap(-10, 10, 40.5, 48.5) >= 6, "6 studs from the vault")
			check(boxGap(-64, -52, -20, 8) >= 6, "6 studs from the bus")
			check(boxGap(52, 64, -19, 7) >= 6, "6 studs from the wagon")
			check(boxGap(-46, 46, -76, -46) >= 6, "6 studs from the gateways and their apron")
			local cx, cz = math.clamp(0, minX, maxX), math.clamp(-8, minZ, maxZ)
			check(math.sqrt(cx * cx + (cz + 8) ^ 2) >= 22 + 6, "6 studs outside the courtyard ring")
			local doc = fs.readFile(GAME .. "/docs/hub_redesign.md")
			check(
				string.find(doc, `BOARD ({Prop.Position.x},{Prop.Position.z})`, 1, true) ~= nil,
				"the layout map has the board"
			)
		end)
	end
	ot138Tests()
end

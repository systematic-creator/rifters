-- Tests: gateway map select
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local Cosmetics = _ExtractTestCtx.Cosmetics
	local Faction = _ExtractTestCtx.Faction
	local GAME = _ExtractTestCtx.GAME
	local HubLayout = _ExtractTestCtx.HubLayout
	local Inventory = _ExtractTestCtx.Inventory
	local ItemDb = _ExtractTestCtx.ItemDb
	local MapList = _ExtractTestCtx.MapList
	local PlaceIds = _ExtractTestCtx.PlaceIds
	local RemoteArgs = _ExtractTestCtx.RemoteArgs
	local SHARED = _ExtractTestCtx.SHARED
	local Shop = _ExtractTestCtx.Shop
	local Stash = _ExtractTestCtx.Stash
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local factions = _ExtractTestCtx.factions
	local loadModule = _ExtractTestCtx.loadModule
	local process = _ExtractTestCtx.process
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	-- pt65u: the gateway map select (docs/hub_redesign.md section 3.1) --------------------------
	do
		local HUB_SERVER = GAME .. "/places/hub/src/server/"
		-- Builds HubWorld.fill offline, the way tools/hub_clipping.luau does.
		local function buildHub(): (any, any, any)
			local source: { [string]: string } = {
				HubLayout = SHARED .. "HubLayout.luau",
				HubTerrainShape = SHARED .. "HubTerrainShape.luau",
				MapList = SHARED .. "MapList.luau",
				Strings = SHARED .. "Strings.luau",
				FactionBooths = HUB_SERVER .. "FactionBooths.luau",
				GeneralStore = HUB_SERVER .. "GeneralStore.luau",
				HubSocial = HUB_SERVER .. "HubSocial.luau",
			}
			local cache: { [string]: any } = {}
			local function token(name: string): any
				local t: any = { name = name }
				t.WaitForChild = function(_, child: string)
					return token(child)
				end
				t.FindFirstChild = t.WaitForChild
				t.Parent = t
				return t
			end
			local env: { [string]: any } = table.clone(buildEnv)
			env.game = {
				GetService = function(_, name: string)
					return token(name)
				end,
			}
			env.script = token("script")
			env.workspace = roblox.Instance.new("Folder")
			env.require = function(t: any): any
				if t.name == "FactionRegistry" then
					return {
						all = function()
							return factions
						end,
						get = function(id: string)
							for _, f in factions do
								if f.id == id then
									return f
								end
							end
							return nil
						end,
					}
				end
				if cache[t.name] == nil then
					cache[t.name] = loadModule(assert(source[t.name], "unmapped: " .. tostring(t.name)), env)
				end
				return cache[t.name]
			end
			local HubWorld = loadModule(HUB_SERVER .. "HubWorld.luau", env)
			local root = roblox.Instance.new("Folder")
			root.Name = "HubWorld"
			return HubWorld, HubWorld.fill(root), root
		end

		test(
			"hub gateways (pt65u): one walk-through gateway per map replaces the deploy boards, pads and consoles",
			function()
				local HubWorld, world, root = buildHub()
				local footprint
				for _, s in HubLayout.Structures do
					check(s.name ~= "DeployPads" and s.name ~= "DeployBoards", "old deploy footprint gone: " .. s.name)
					if s.name == "Gateways" then
						footprint = s
					end
				end
				check(footprint ~= nil, "HubLayout has the Gateways footprint")
				local parts, transparent, neon = 0, 0, 0
				for i, m in MapList do
					local model = root:FindFirstChild("Gateway_" .. m.id)
					check(model and model:IsA("Model"), "gateway model for " .. m.id)
					eq(model:GetAttribute("MapId"), m.id, "gateway map id")
					local x = HubWorld.gatewayX(i, #MapList)
					local zone = model:FindFirstChild("QueueZone")
					check(zone ~= nil, m.id .. " has a queue zone")
					eq(world.deployBoards[m.id], zone, m.id .. ": the zone carries the Join squad prompt")
					eq(world.deployTriggers[m.id], zone, m.id .. ": the zone is the walk-in trigger")
					check(
						not zone.CanCollide and zone.CanTouch and zone.Transparency == 1,
						m.id .. ": invisible touch zone"
					)
					check(math.abs(zone.CFrame.Position.X - x) < 0.01, m.id .. ": zone centred in its opening")
					check(
						zone.Size.X <= HubWorld.GatewayOpening.width,
						m.id .. ": zone fits inside the opening, so only walking in counts"
					)
					check(
						math.abs(zone.CFrame.Position.Y - zone.Size.Y / 2 - HubLayout.Plaza.top) < 0.01,
						m.id .. ": zone stands on the plaza"
					)
					local shimmer = model:FindFirstChild("Shimmer")
					check(
						shimmer and shimmer:GetAttribute("EX_GatewayView") == m.id,
						m.id .. " shimmer is tagged for the sight check"
					)
					local plaque = model:FindFirstChild("Plaque")
					check(
						plaque and plaque:GetAttribute("EX_SightFrom") == "approach",
						m.id .. " plaque is read from the approach"
					)
					local gui = world.deployIndicators[m.id]
					check(
						gui and gui:IsA("BillboardGui") and gui.AlwaysOnTop,
						m.id .. ": always-on-top squad billboard"
					)
					eq(gui:FindFirstChild("Title").Text, m.name, m.id .. " billboard title")
					eq(gui:FindFirstChild("Status").Text, "Walk in to join", m.id .. " billboard idle text")
					eq(
						#gui:FindFirstChild("Pips"):GetChildren() - 1,
						m.playerCap,
						m.id .. ": one pip per seat (plus the layout)"
					)
					check(HubWorld.GatewayThemes[m.id] ~= nil, m.id .. " has a themed gateway and view")
					for _, part in model:GetDescendants() do
						if part:IsA("BasePart") then
							parts += 1
							check(part.Anchored, part.Name .. " anchored")
							if part.Material == roblox.Enum.Material.Neon then
								neon += 1
							end
							if part.Transparency > 0 and part.Transparency < 1 then
								transparent += 1
							end
							local lower = string.lower(part.Name)
							for _, banned in { "bottle", "keg", "barrel", "whiskey", "beer", "tap" } do
								check(
									not string.find(lower, banned, 1, true),
									part.Name .. ": no alcohol props (13+ Moderate)"
								)
							end
							local p = part.CFrame.Position
							check(
								math.abs(p.X - footprint.x) <= footprint.hx + 3
									and math.abs(p.Z - footprint.z) <= footprint.hz + 3,
								part.Name .. " inside the gateway footprint"
							)
						end
						check(
							not part:IsA("Light") and not part:IsA("ParticleEmitter"),
							part.Name .. ": no lights or emitters"
						)
					end
				end
				local limits = HubWorld.GatewayLimits
				check(parts <= limits.parts, `gateways use {parts} parts (cap {limits.parts})`)
				check(
					transparent <= limits.transparent,
					`gateways use {transparent} transparent parts (cap {limits.transparent})`
				)
				check(neon <= limits.neon, `gateways use {neon} Neon parts (cap {limits.neon})`)
				for _, child in root:GetChildren() do
					for _, old in { "^Pad_", "^Console_", "^DeployGate_", "^Deploy_" } do
						check(not string.match(child.Name, old), child.Name .. ": the PR #140 deploy boards are gone")
					end
				end
			end
		)

		test("hub gateways (pt65u): insideZone and the billboard status line", function()
			local stub = setmetatable({}, {
				__index = function()
					return function() end
				end,
			})
			local hub = loadModule(GAME .. "/shared/src/server/HubServer.luau", {
				game = {
					GetService = function()
						return {
							WaitForChild = function()
								return {
									WaitForChild = function(_, n)
										return n
									end,
								}
							end,
						}
					end,
				},
				script = { Parent = stub },
				require = function()
					return stub
				end,
				CFrame = roblox.CFrame,
				Vector3 = roblox.Vector3,
				math = math,
				string = string,
				table = table,
			})
			local cf, size = roblox.CFrame.new(-26, 3.55, -61.2), roblox.Vector3.new(5.6, 7, 3.2)
			check(hub.insideZone(cf, size, roblox.Vector3.new(-26, 3, -61), 0), "root in the opening counts")
			check(hub.insideZone(cf, size, roblox.Vector3.new(-23.5, 3, -61), 2), "within the slack counts")
			check(not hub.insideZone(cf, size, roblox.Vector3.new(-26, 3, -50), 2), "11 studs out does not count")
			check(not hub.insideZone(cf, size, roblox.Vector3.new(0, 3, -61), 2), "the next gateway does not count")
			eq(hub.gatewayStatus(0, 4, nil), "Walk in to join", "idle")
			eq(hub.gatewayStatus(2, 4, 12), "2/4 in squad, launching in 12s", "countdown")
			eq(hub.gatewayStatus(4, 4, 5), "4/4 in squad, full", "full")
			eq(hub.gatewayStatus(1, 4, 0), "1/4 in squad, launching", "launching")
		end)

		test(
			"hub gateways (pt65u): walking in joins once, the controller prompt toggles, the billboard counts",
			function()
				local _, built = buildHub()
				local noop = function() end
				local event = { Connect = noop }
				local messages = {}
				local available = true
				local profile = Stash.defaultProfile(Config)
				local promptFor: { [any]: (any) -> () } = {}
				local touchFor: { [any]: (any) -> () } = {}
				local modules = {
					Config = Config,
					Cosmetics = Cosmetics,
					Faction = Faction,
					Inventory = Inventory,
					ItemDb = ItemDb,
					MapList = MapList,
					PlaceIds = PlaceIds,
					Shop = Shop,
					Stash = Stash,
					RemoteArgs = RemoteArgs,
					FactionRegistry = {
						all = function()
							return {}
						end,
						get = function()
							return nil
						end,
					},
					AntiCheat = {
						start = noop,
						flag = noop,
						cooldown = function()
							return true
						end,
					},
					Analytics = { log = noop, sale = noop, tutorial = noop },
					Atmosphere = { apply = noop },
					Onboarding = { start = noop, event = noop },
					ProfileStore = {
						onLoaded = noop,
						beforeRelease = noop,
						start = noop,
						get = function()
							return profile
						end,
					},
					Remotes = {
						init = noop,
						on = noop,
						fire = function(name, _, payload)
							if name == "Message" then
								table.insert(messages, payload)
							end
						end,
					},
					Teleport = {
						available = function()
							return available
						end,
					},
				}
				local player = { Name = "Tester" }
				local root = {
					Position = roblox.Vector3.new(0, 0, 0),
					IsA = function(_, c)
						return c == "BasePart"
					end,
				}
				local character = {
					FindFirstChildOfClass = function()
						return { Health = 100 }
					end,
					FindFirstChild = function(_, name)
						return if name == "HumanoidRootPart" then root else nil
					end,
				}
				local services = {
					Players = {
						PlayerRemoving = event,
						GetPlayerFromCharacter = function(_, c)
							return if c == character then player else nil
						end,
					},
					ReplicatedStorage = {
						WaitForChild = function()
							return {
								WaitForChild = function(_, name)
									return name
								end,
							}
						end,
					},
					ServerScriptService = {
						FindFirstChild = function()
							return nil
						end,
					},
					TeleportService = { TeleportInitFailed = event },
					HttpService = {},
				}
				-- the real zones' geometry, with a recorded Touched; prompts record their Triggered by parent
				local zones, boards = {}, {}
				for _, m in MapList do
					local real = built.deployTriggers[m.id]
					local zone = {
						CFrame = real.CFrame,
						Size = real.Size,
						Position = real.CFrame.Position,
						Touched = {
							Connect = function(_, fn)
								touchFor[m.id] = fn
							end,
						},
					}
					zones[m.id], boards[m.id] = zone, zone
				end
				local hub = loadModule(GAME .. "/shared/src/server/HubServer.luau", {
					game = {
						GetService = function(_, name)
							return assert(services[name], name)
						end,
					},
					script = {
						Parent = setmetatable({}, {
							__index = function(_, name)
								return name
							end,
						}),
					},
					require = function(name)
						return assert(modules[name], name)
					end,
					task = { spawn = noop },
					os = os,
					Instance = {
						new = function()
							local prompt: any = {}
							prompt.Triggered = {
								Connect = function(_, fn)
									promptFor[prompt.Parent] = fn
								end,
							}
							return prompt
						end,
					},
					Enum = { KeyCode = { ButtonX = "ButtonX" } },
				})
				hub.start({
					deployBoards = boards,
					deployTriggers = zones,
					deployIndicators = built.deployIndicators,
					trader = {},
					shop = {},
					stash = {},
				})
				local first, second = MapList[1], MapList[2]
				local function status(m: any): string
					return built.deployIndicators[m.id]:FindFirstChild("Status").Text
				end
				local function pipsLit(m: any): number
					local n = 0
					for _, pip in built.deployIndicators[m.id]:FindFirstChild("Pips"):GetChildren() do
						if pip:IsA("Frame") and pip.BackgroundTransparency == 0 then
							n += 1
						end
					end
					return n
				end
				local function walkInto(m: any, at: any?)
					root.Position = at or zones[m.id].Position
					touchFor[m.id]({ Parent = character })
				end
				eq(status(first), "Walk in to join", "idle billboard after start")
				check(
					touchFor[first.id] ~= nil and promptFor[boards[first.id]] ~= nil,
					"zone touch and prompt are wired"
				)
				walkInto(first, zones[first.id].Position + roblox.Vector3.new(0, 0, 12))
				eq(status(first), "Walk in to join", "a touch with the root 12 studs away does not queue")
				walkInto(first)
				check(string.find(status(first), "^1/4 in squad") ~= nil, "walking in joins: " .. status(first))
				eq(pipsLit(first), 1, "one pip lit")
				walkInto(first)
				check(string.find(status(first), "^1/4 in squad") ~= nil, "walking in again keeps you in the squad")
				walkInto(second)
				eq(status(first), "Walk in to join", "walking into another gateway leaves the first squad")
				check(string.find(status(second), "^1/4 in squad") ~= nil, "... and joins the second")
				promptFor[boards[second.id]](player)
				eq(
					status(second),
					"Walk in to join",
					"the controller prompt toggles: a press while in the squad leaves"
				)
				promptFor[boards[first.id]](player)
				check(string.find(status(first), "^1/4 in squad") ~= nil, "the prompt still joins")
				promptFor[boards[first.id]](player)
				available = false
				walkInto(second)
				eq(status(second), "Walk in to join", "an unpublished map does not queue")
				check(string.find(messages[#messages], "not published yet", 1, true) ~= nil, "and says so")
				walkInto(second, roblox.Vector3.new(0, 0, 0))
			end
		)

		test(
			"hub clipping (pt65u): every gateway opening is seen from its approach and its walk-in corridor is clear",
			function()
				local clean = process.exec("lune", { "run", GAME .. "/tools/hub_clipping.luau" })
				check(clean.ok, "tool is clean:\n" .. clean.stdout .. clean.stderr)
				check(string.find(clean.stdout, "0 gateway", 1, true) ~= nil, "no gateway findings:\n" .. clean.stdout)
				local r = process.exec("lune", { "run", GAME .. "/tools/hub_clipping.luau", "--selftest" })
				for _, needle in
					{
						"FAIL gateway [main island] Gateway slasher_town: SelftestGateCrate blocks the 4-stud walk-in corridor",
						"of the opening is visible from",
						"FAIL hidden [main island] Gateway_",
					}
				do
					check(string.find(r.stdout, needle, 1, true) ~= nil, `selftest reports "{needle}":\n{r.stdout}`)
				end
			end
		)
	end
end

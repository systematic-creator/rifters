--!strict
return function(ctx: any)
	local src = ctx.GAME .. "/shared/src/"
	local rules = ctx.loadModule(src .. "shared/FlashlightRules.luau")
	local server = ctx.fs.readFile(src .. "server/Flashlight.luau")
	local function contains(source: string, needle: string)
		ctx.check(string.find(source, needle, 1, true) ~= nil, needle)
	end

	ctx.test("OT-279 chest mount wins over Head on both rigs and follows root facing", function()
		local function part(kind: string)
			return {
				IsA = function(_, name)
					return name == kind
				end,
			}
		end
		local parts: any = { Head = part("BasePart") }
		local character = {
			FindFirstChild = function(_, name)
				return parts[name]
			end,
		}
		ctx.eq(rules.mount(character), parts.Head, "custom rig fallback")
		for _, name in { "UpperTorso", "Torso" } do
			contains(server, 'FindFirstChild("' .. name .. '")')
			parts[name] = part("BasePart")
			ctx.eq(rules.mount(character), parts[name], "chest before root arrives")
			local socket = part("Attachment")
			parts.HumanoidRootPart = {
				FindFirstChild = function(_, key)
					return if key == "EX_FlashMount" then socket else nil
				end,
			}
			ctx.eq(rules.mount(character), socket, "replicated socket")
			parts[name], parts.HumanoidRootPart = nil, nil
		end
		contains(server, 'FindFirstChild("HumanoidRootPart")')
		contains(server, "socket.Parent = root")
		contains(server, "light.Parent = mount")
		ctx.check(assert(server:find("return socket")) < assert(server:find('"Head"')), "Head only after chest")
	end)

	ctx.test("OT-279 one forward spotlight and matching fallback origins", function()
		for _, setting in
			{
				'Name = "EX_Flashlight"',
				"Angle = 55",
				"Range = 60",
				"Brightness = 3",
				"Shadows = true",
				"Face = Enum.NormalId.Front",
			}
		do
			contains(server, "light." .. setting)
		end
		local _, count = server:gsub('Instance.new%("SpotLight"%)', "")
		ctx.eq(count, 1, "one spotlight constructor")
		for _, file in { "FlashlightFx", "FlashlightPatch" } do
			local client = ctx.fs.readFile(src .. "client/" .. file .. ".luau")
			contains(client, "FlashlightRules.mount(character)")
			contains(client, "from.Parent = mount")
			contains(client, "to.Parent = mount")
			ctx.check(not client:find('FindFirstChild("Head")', 1, true), "shared origin")
			if file == "FlashlightPatch" then
				contains(client, "mount.WorldCFrame")
				contains(client, "frame.LookVector")
			end
		end
	end)
	ctx.test("OT-279 early press survives setup and moves one light from fallback to chest", function()
		local r = ctx.roblox
		local folder = {
			WaitForChild = function(_, name)
				return name
			end,
		}
		local flashlight = ctx.loadModule(src .. "server/Flashlight.luau", {
			game = {
				GetService = function()
					return {
						WaitForChild = function()
							return folder
						end,
					}
				end,
			},
			require = function(name)
				return ctx[name]
			end,
			Instance = r.Instance,
			Vector3 = r.Vector3,
			Enum = r.Enum,
			Color3 = r.Color3,
		})
		local model = r.Instance.new("Model")
		local added: any
		local character = {
			FindFirstChild = function(_, name, recursive)
				return model:FindFirstChild(name, recursive == true)
			end,
			ChildAdded = {
				Connect = function(_, callback)
					added = callback
				end,
			},
		}
		local attrs: any = {}
		local player = {
			Character = character,
			GetAttribute = function(_, key)
				return attrs[key]
			end,
			SetAttribute = function(_, key, value)
				attrs[key] = value
			end,
		}
		local function addPart(name: string)
			local part = r.Instance.new("Part")
			part.Name = name
			part.Size = r.Vector3.new(2, 2, 1)
			part.Parent = model
			added(part)
			return part
		end
		flashlight.set(player, true)
		flashlight.setup(player, character)
		ctx.eq(attrs.FlashlightOn, false, "no drain before mount")
		local head = addPart("Head")
		local spot = head:FindFirstChild("EX_Flashlight")
		ctx.check(spot and spot.Enabled, "early press applied")
		local root = addPart("HumanoidRootPart")
		addPart("UpperTorso")
		local socket = root:FindFirstChild("EX_FlashMount")
		ctx.check(socket and socket.Position.Z < -0.5, "socket in front of chest")
		ctx.eq(spot.Parent, socket, "same light migrated")
		ctx.check(spot.Enabled and attrs.FlashlightOn, "still on")
		flashlight.set(player, false)
		ctx.eq(spot.Enabled, false, "toggle finds migrated light")
		model:Destroy()
	end)
end

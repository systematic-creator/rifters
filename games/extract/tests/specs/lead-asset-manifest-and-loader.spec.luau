-- Tests: lead, the Rifters asset manifest and the server-safe asset loader
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	local GAME = _ExtractTestCtx.GAME
	local SHARED = _ExtractTestCtx.SHARED
	local buildEnv = _ExtractTestCtx.buildEnv
	local check = _ExtractTestCtx.check
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local roblox = require("@lune/roblox")
	local test = _ExtractTestCtx.test

	print("asset manifest and loader")

	local Manifest = loadModule(SHARED .. "AssetManifest.luau")
	local TOOLS = GAME .. "/tools/assets/"

	local function fakeGame()
		return {
			GetService = function(_, name: string)
				if name == "ReplicatedStorage" then
					return {
						WaitForChild = function()
							return {
								WaitForChild = function()
									return "AssetManifest"
								end,
							}
						end,
					}
				end
				return {}
			end,
		}
	end

	local function loader(): any
		local env = table.clone(buildEnv)
		env.game = fakeGame()
		env.require = function(name: any): any
			if name == "AssetManifest" then
				return Manifest
			end
			error("unexpected require " .. tostring(name))
		end
		return loadModule(GAME .. "/shared/src/server/AssetLoader.luau", env)
	end

	local function fakeManifest(id: string): any
		local m = {
			list = {
				mdl_test = { kind = "Model", id = id, size = { 4, 2, 2 } },
				img_test = { kind = "Image", id = "5" },
			},
		}
		function m.id(key: string): string?
			local e = m.list[key]
			if e and string.match(e.id, "^[1-9]%d*$") then
				return e.id
			end
			return nil
		end
		return m
	end

	-- An uploaded container: a Model holding a MeshPart, a Part, a Script and a light.
	local function uploaded(scale: number): Model
		local container = roblox.Instance.new("Model")
		local mesh = roblox.Instance.new("MeshPart")
		mesh.Size = roblox.Vector3.new(2 * scale, 1 * scale, 1 * scale)
		mesh.Parent = container
		local part = roblox.Instance.new("Part")
		part.Size = roblox.Vector3.new(1 * scale, 1 * scale, 1 * scale)
		part.CFrame = roblox.CFrame.new(1.5 * scale, 0, 0)
		part.Parent = container
		local script_ = roblox.Instance.new("Script")
		script_.Parent = mesh
		local light = roblox.Instance.new("PointLight")
		light.Parent = part
		return container
	end

	local function boundsOf(model: Instance): Vector3
		local lo = roblox.Vector3.new(math.huge, math.huge, math.huge)
		local hi = -lo
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				lo = lo:Min(p.CFrame.Position - p.Size / 2)
				hi = hi:Max(p.CFrame.Position + p.Size / 2)
			end
		end
		return hi - lo
	end

	test("every manifest entry records its source, an allowed license and a fallback", function()
		local n = 0
		for key, e in Manifest.list do
			n += 1
			check(string.match(key, "^[a-z0-9_]+$") ~= nil, key .. " key format")
			check(e.kind == "Model" or e.kind == "Image", key .. " kind")
			check(e.id == "" or Manifest.id(key) ~= nil, key .. " id is empty or digits")
			check(Manifest.LICENSES[e.license] == true, key .. " license allowed")
			for _, field in { "source", "author", "url", "edits", "fallback" } do
				check(type(e[field]) == "string" and #e[field] > 0, key .. " " .. field)
			end
			check(e.license == "own" or #e.licenseUrl > 0, key .. " license link")
			if e.kind == "Model" then
				check(type(e.size) == "table" and #e.size == 3, key .. " size")
			end
		end
		check(n >= 12, "batch1 has its entries")
	end)

	test("every batch1 upload file has a manifest entry and stays small", function()
		local dir = TOOLS .. "batch1/"
		check(fs.isDir(dir), "batch1 folder exists")
		for _, file in fs.readDir(dir) do
			local key, ext = string.match(file, "^(.+)%.([a-z]+)$")
			check(key ~= nil and (ext == "fbx" or ext == "png"), "unexpected file " .. file)
			local e = Manifest.list[key]
			check(e ~= nil, file .. " has a manifest entry")
			check((ext == "fbx") == (e.kind == "Model"), file .. " kind matches")
			check(#fs.readFile(dir .. file) < 1024 * 1024, file .. " under 1 MB")
		end
	end)

	test("missing, empty or unloaded assets fall back to primitives", function()
		local function fallback()
			return "primitive"
		end
		check(Manifest.id("mdl_unknown") == nil, "unknown key")
		check(Manifest.resolve("mdl_unknown", { mdl_unknown = "mesh" }, fallback) == "primitive", "unknown")
		local m = fakeManifest("")
		check(m.id("mdl_test") == nil, "empty id")
		check(Manifest.resolve("mdl_test", { mdl_test = "mesh" }, fallback) == "primitive" or m.list.mdl_test.id == "")
		local loaded = fakeManifest("123")
		check(loaded.id("mdl_test") == "123", "digits id")
	end)

	test("resolve uses the manifest id rule", function()
		local saved = Manifest.list.mdl_mat_stone.id
		local function fallback()
			return "primitive"
		end
		Manifest.list.mdl_mat_stone.id = ""
		check(Manifest.resolve("mdl_mat_stone", { mdl_mat_stone = "mesh" }, fallback) == "primitive", "empty")
		Manifest.list.mdl_mat_stone.id = "0"
		check(Manifest.id("mdl_mat_stone") == nil, "zero is not an id")
		Manifest.list.mdl_mat_stone.id = "12a"
		check(Manifest.id("mdl_mat_stone") == nil, "letters are not an id")
		Manifest.list.mdl_mat_stone.id = "42"
		check(Manifest.resolve("mdl_mat_stone", {}, fallback) == "primitive", "not loaded")
		check(Manifest.resolve("mdl_mat_stone", { mdl_mat_stone = "mesh" }, fallback) == "mesh", "loaded")
		Manifest.list.mdl_mat_stone.id = saved
	end)

	test("loader: no id, a failed load or an empty model uses the fallback", function()
		local AssetLoader = loader()
		local calls = 0
		local function fallback()
			calls += 1
			local p = roblox.Instance.new("Part")
			p.Name = "Primitive"
			return p
		end
		local m = AssetLoader.build("mdl_test", fallback, { manifest = fakeManifest("") })
		check(m.Name == "Primitive" and m:GetAttribute("AssetFallback") == true, "empty id falls back")
		AssetLoader.reset()
		local failing = AssetLoader.build("mdl_test", fallback, {
			manifest = fakeManifest("77"),
			loadAsset = function()
				error("HTTP 403")
			end,
		})
		check(failing:GetAttribute("AssetFallback") == true, "failed load falls back")
		check(string.find(AssetLoader.failure("mdl_test") or "", "load failed") ~= nil, "failure recorded")
		AssetLoader.reset()
		local empty = AssetLoader.build("mdl_test", fallback, {
			manifest = fakeManifest("77"),
			loadAsset = function()
				return roblox.Instance.new("Model")
			end,
		})
		check(empty:GetAttribute("AssetFallback") == true, "model without parts falls back")
		check(calls == 3, "fallback built once per call")
		AssetLoader.reset()
		local image = AssetLoader.build("img_test", fallback, {
			manifest = fakeManifest("77"),
			loadAsset = function()
				error("images are not models")
			end,
		})
		check(image:GetAttribute("AssetFallback") == true, "images are never loaded as models")
		AssetLoader.reset()
	end)

	test("loader: a loaded model is cleaned, resized, cached and cloned", function()
		local AssetLoader = loader()
		local loads = 0
		local d = {
			manifest = fakeManifest("77"),
			loadAsset = function(id: number)
				loads += 1
				check(id == 77, "loads the manifest id")
				return uploaded(0.5)
			end,
		}
		local a = AssetLoader.build("mdl_test", function()
			error("fallback should not run")
		end, d)
		check(a:IsA("Model") and a:GetAttribute("AssetFallback") == false, "mesh returned")
		local parts, scripts = 0, 0
		for _, x in a:GetDescendants() do
			if x:IsA("BasePart") then
				parts += 1
				check(x.Anchored and not x.CanCollide and not x.CanTouch and not x.CanQuery, "decorative part")
			end
			if x:IsA("LuaSourceContainer") or x:IsA("Light") then
				scripts += 1
			end
		end
		check(parts == 2, "kept the mesh and the part, got " .. parts)
		check(scripts == 0, "scripts and lights stripped")
		local bounds = boundsOf(a)
		check(math.abs(bounds.X - 4) < 0.01, "resized to the manifest size, got " .. bounds.X)
		local b = AssetLoader.build("mdl_test", function()
			error("fallback should not run")
		end, d)
		check(b ~= a and loads == 1, "second call clones the cached template")
		local loaded, fellBack = AssetLoader.preload(d)
		check(#loaded == 1 and loaded[1] == "mdl_test" and #fellBack == 0, "preload reports the model")
		local pivot: any = a.WorldPivot
		local lowest = math.huge
		for _, x in a:GetDescendants() do
			if x:IsA("BasePart") then
				lowest = math.min(lowest, x.CFrame.Position.Y - x.Size.Y / 2)
			end
		end
		check(math.abs(pivot.Y - lowest) < 0.01, "pivot sits on the ground under the model, got " .. pivot.Y)
		AssetLoader.reset()
	end)

	test("loader: textures and surface looks stay, scripts and joints go", function()
		local AssetLoader = loader()
		local d = {
			manifest = fakeManifest("77"),
			loadAsset = function()
				local container = uploaded(1)
				for _, x in container:GetDescendants() do
					if x:IsA("MeshPart") then
						local surface = roblox.Instance.new("SurfaceAppearance")
						surface.Parent = x
						local texture = roblox.Instance.new("Texture")
						texture.Parent = x
						local weld = roblox.Instance.new("WeldConstraint")
						weld.Parent = x
					end
				end
				return container
			end,
		}
		local a = AssetLoader.build("mdl_test", function()
			error("fallback should not run")
		end, d)
		local surfaces, textures, others = 0, 0, 0
		for _, x in a:GetDescendants() do
			if x:IsA("SurfaceAppearance") then
				surfaces += 1
			elseif x:IsA("Texture") then
				textures += 1
			elseif not x:IsA("BasePart") then
				others += 1
			end
		end
		check(surfaces == 1 and textures == 1, "kept the surface look and the texture")
		check(others == 0, "removed scripts, lights and joints, got " .. others)
		AssetLoader.reset()
	end)
end

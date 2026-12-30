--!strict
-- Server-safe loader for uploaded Rifters models (see shared/AssetManifest and
-- games/extract/docs/asset-pipeline.md). Follows the System Lands fallback rule:
--
--   * If the manifest id is empty or invalid, or the model fails to load, the caller's
--     primitive fallback is used. Loading never blocks a place from starting.
--   * A Model id is not a mesh id. Each Model is loaded once with InsertService:LoadAsset,
--     stripped to plain MeshParts and Parts, resized to the manifest size, pivoted on the
--     ground under its centre, and kept as a
--     template. Callers get clones.
--   * Returned models are decorative: anchored, no collision, touch, query or shadows.
--     Gameplay keeps its own hitbox or prompt part, so swapping mesh and fallback changes
--     looks only.
--
-- Server only: InsertService:LoadAsset is not available to clients. Clients see the
-- clones the server parents into Workspace.
--
-- Usage (server):
--   local AssetLoader = require(Framework.AssetLoader)
--   AssetLoader.preload()                       -- optional, yields; failures are recorded
--   local model = AssetLoader.build("mdl_prop_stash_chest", function()
--       return myPrimitiveStash()                -- returns a Model or BasePart
--   end)
--   model:PivotTo(cf)
--   model.Parent = folder

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")

local AssetManifest = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AssetManifest"))

local AssetLoader = {}

-- Classes kept from an uploaded model. Scripts, sounds, lights and anything else go.
local KEEP: { [string]: boolean } = { MeshPart = true, Part = true }

local templates: { [string]: Model } = {}
local failed: { [string]: string } = {}

export type Deps = {
	manifest: any?,
	loadAsset: ((id: number) -> Instance)?,
}

local function deps(d: Deps?): (any, (number) -> Instance)
	local manifest = if d and d.manifest then d.manifest else AssetManifest
	local loadAsset = if d and d.loadAsset
		then d.loadAsset
		else function(id: number): Instance
			return InsertService:LoadAsset(id)
		end
	return manifest, loadAsset
end

-- World-space axis-aligned bounds of the parts, as centre and size.
-- Computed from the parts so it also works in offline tests.
local function boundsOf(parts: { BasePart }): (Vector3, Vector3)
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	for _, p in parts do
		local h = p.Size / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local c = p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
					lo = Vector3.new(math.min(lo.X, c.X), math.min(lo.Y, c.Y), math.min(lo.Z, c.Z))
					hi = Vector3.new(math.max(hi.X, c.X), math.max(hi.Y, c.Y), math.max(hi.Z, c.Z))
				end
			end
		end
	end
	return (lo + hi) / 2, hi - lo
end

-- Uniform scale about a centre: part sizes, mesh scales and offsets from the centre.
local function scaleAbout(parts: { BasePart }, centre: Vector3, factor: number)
	for _, p in parts do
		p.Size = p.Size * factor
		local offset = p.CFrame.Position - centre
		p.CFrame = (p.CFrame - p.CFrame.Position) + (centre + offset * factor)
		for _, child in p:GetChildren() do
			if child:IsA("SpecialMesh") then
				child.Scale = child.Scale * factor
			end
		end
	end
end

local function decorate(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	for _, child in p:GetChildren() do
		-- Keep what gives the part its look: textures, decals and the PBR surface.
		if not (child:IsA("Texture") or child:IsA("Decal") or child:IsA("SurfaceAppearance")) then
			child:Destroy()
		end
	end
end

-- Turns a loaded container into a clean template Model, or nil with a reason.
local function sanitize(container: Instance, key: string, size: { number }?): (Model?, string?)
	local kept: { BasePart } = {}
	for _, d in container:GetDescendants() do
		if d:IsA("BasePart") and KEEP[d.ClassName] then
			table.insert(kept, d :: BasePart)
		end
	end
	if #kept == 0 then
		container:Destroy()
		return nil, "no parts in the uploaded model"
	end
	local model = Instance.new("Model")
	model.Name = key
	for _, p in kept do
		decorate(p)
		p.Parent = model
	end
	container:Destroy()
	local centre, bounds = boundsOf(kept)
	if size and bounds.X > 0 and bounds.Y > 0 and bounds.Z > 0 then
		-- Uniform scale from the smallest axis ratio, so the model fits its intended box, so proportions stay intact.
		local factor = math.min(size[1] / bounds.X, size[2] / bounds.Y, size[3] / bounds.Z)
		scaleAbout(kept, centre, factor)
	end
	centre, bounds = boundsOf(kept)
	local low = centre.Y - bounds.Y / 2
	-- Pivot on the ground under the centre, like the primitive props and loot models, so a
	-- mesh and its fallback sit the same way when placed with the same CFrame.
	model.WorldPivot = CFrame.new(centre.X, low, centre.Z)
	model:SetAttribute("AssetKey", key)
	model:SetAttribute("AssetFallback", false)
	return model, nil
end

-- Loads and caches one template. Returns nil when the fallback should be used.
function AssetLoader.template(key: string, d: Deps?): Model?
	if templates[key] then
		return templates[key]
	end
	if failed[key] then
		return nil
	end
	local manifest, loadAsset = deps(d)
	local id = manifest.id(key)
	local entry = manifest.list[key]
	if not id or not entry or entry.kind ~= "Model" then
		return nil
	end
	local ok, container = pcall(loadAsset, tonumber(id) :: number)
	if not ok or typeof(container) ~= "Instance" then
		failed[key] = "load failed: " .. tostring(container)
		return nil
	end
	local model, why = sanitize(container, key, entry.size)
	if not model then
		failed[key] = why or "unusable model"
		return nil
	end
	templates[key] = model
	return model
end

-- A fresh clone of the uploaded model, or the fallback marked with AssetFallback = true.
function AssetLoader.build(key: string, fallback: () -> Instance, d: Deps?): Instance
	local t = AssetLoader.template(key, d)
	if t then
		return t:Clone()
	end
	local made = fallback()
	made:SetAttribute("AssetKey", key)
	made:SetAttribute("AssetFallback", true)
	return made
end

-- Loads every uploaded Model in the manifest. Yields; call it from a spawned thread.
-- Returns the keys that loaded and the keys that fell back.
function AssetLoader.preload(d: Deps?): ({ string }, { string })
	local manifest = deps(d)
	local loaded, fellBack = {}, {}
	local keys = {}
	for key in manifest.list do
		table.insert(keys, key)
	end
	table.sort(keys)
	for _, key in keys do
		if manifest.id(key) and manifest.list[key].kind == "Model" then
			if AssetLoader.template(key, d) then
				table.insert(loaded, key)
			else
				table.insert(fellBack, key)
			end
		end
	end
	return loaded, fellBack
end

-- Why a key fell back after a load attempt, or nil.
function AssetLoader.failure(key: string): string?
	return failed[key]
end

-- Forgets cached templates and failures (tests only).
function AssetLoader.reset()
	for _, t in templates do
		t:Destroy()
	end
	table.clear(templates)
	table.clear(failed)
end

return AssetLoader

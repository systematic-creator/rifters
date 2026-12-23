--!strict
-- Builds a map from its Build module, then checks and prepares the markers that make up
-- the map contract (Shared.Markers). Fails loudly if the map breaks the contract.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Markers = require(Shared:WaitForChild("Markers"))

local MapLoader = {}

export type MapMarkers = {
	root: Folder,
	spawns: { BasePart },
	loot: { BasePart },
	extracts: { BasePart },
	killers: { BasePart },
	mobs: { BasePart },
	doors: { BasePart },
	patrol: { BasePart },
	hazards: { BasePart },
	rifts: { BasePart }, -- OT-202: EX_RiftPoint zones that match a manifest rift
	riftsByRegion: { [string]: { BasePart } }, -- the same, per manifest region id
}

local function hide(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
end

function MapLoader.load(manifest: any, build: (Folder, any) -> ()): MapMarkers
	local root = Instance.new("Folder")
	root.Name = "Map"
	local ok, err = pcall(function()
		build(root, manifest)
	end)
	if not ok then
		error(`[MapLoader] {manifest.id}: Build failed: {err}`)
	end
	root.Parent = workspace

	local t: { [string]: string } = Markers.Tags
	local minCounts: { [string]: number } = Markers.MinCounts
	local found: { [string]: { BasePart } } = {}
	for _, tag in t do
		found[tag] = {}
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			for _, tag in t do
				if d:HasTag(tag) then
					table.insert(found[tag], d)
				end
			end
		end
	end

	local problems = {}
	for tag, min in minCounts do
		if #found[tag] < min then
			table.insert(problems, `needs at least {min} {tag} (has {#found[tag]})`)
		end
	end
	for _, k in manifest.killers do
		if k.count > 0 then
			local has = false
			for _, s in found[t.KillerSpawn] do
				local a = s:GetAttribute("Killer")
				has = has or a == nil or a == k.archetype
			end
			if not has then
				table.insert(problems, `killer {k.archetype} is configured but no {t.KillerSpawn} allows it`)
			end
		end
	end
	-- OT-202 (docs/rift_points.md section 3.2): every manifest rift has exactly one marker
	local riftRegion: { [string]: string } = {}
	if type(manifest.regions) == "table" then
		for _, r in manifest.regions do
			if type(r.rifts) == "table" then
				for _, e in r.rifts do
					riftRegion[e.id] = r.id
				end
			end
		end
	end
	local riftsByRegion: { [string]: { BasePart } } = {}
	local rifts: { BasePart } = {}
	local riftSeen: { [string]: boolean } = {}
	for _, p in found[t.RiftPoint] do
		local raw = p:GetAttribute(Markers.RiftAttributes.RiftId)
		local id: string = if type(raw) == "string" then raw else ""
		local regionId = riftRegion[id]
		if not regionId then
			table.insert(problems, `{t.RiftPoint} {p.Name} has no manifest rift ({tostring(raw)})`)
		elseif riftSeen[id] then
			table.insert(problems, `{t.RiftPoint} {id} has more than one marker`)
		else
			riftSeen[id] = true
			table.insert(rifts, p)
			riftsByRegion[regionId] = riftsByRegion[regionId] or {}
			table.insert(riftsByRegion[regionId], p)
		end
	end
	for id in riftRegion do
		if not riftSeen[id] then
			table.insert(problems, `manifest rift {id} has no {t.RiftPoint} marker`)
		end
	end
	if #problems > 0 then
		error(`[MapLoader] {manifest.id} breaks the map contract: ` .. table.concat(problems, "; "))
	end

	for _, tag in { t.RaidSpawn, t.LootSpawn, t.KillerSpawn, t.MobSpawn, t.PatrolPoint } do
		for _, p in found[tag] do
			hide(p)
		end
	end
	for _, tag in { t.Extract, t.Hazard, t.RiftPoint } do
		for _, p in found[tag] do
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
		end
	end
	for _, p in found[t.Extract] do
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(200, 40)
		gui.StudsOffset = Vector3.new(0, p.Size.Y / 2 + 3, 0)
		gui.AlwaysOnTop = true
		gui.MaxDistance = 120
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.fromRGB(120, 255, 140)
		label.TextStrokeTransparency = 0.4
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Text = "EXTRACT: " .. tostring(p:GetAttribute("ExtractName") or p.Name)
		label.Parent = gui
		gui.Parent = p
	end

	-- rift zones: non-colliding, with a floating name (the shimmer and states are OT-207's)
	for _, p in rifts do
		p.CanTouch = false
		local gui = Instance.new("BillboardGui")
		gui.Name = "RiftLabel"
		gui.Size = UDim2.fromOffset(200, 40)
		gui.StudsOffset = Vector3.new(0, p.Size.Y / 2 + 3, 0)
		gui.AlwaysOnTop = true
		gui.MaxDistance = 120
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.fromRGB(150, 235, 225)
		label.TextStrokeTransparency = 0.4
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Text = "RIFT: " .. tostring(p:GetAttribute(Markers.RiftAttributes.RiftName) or p.Name)
		label.Parent = gui
		gui.Parent = p
	end

	return {
		root = root,
		spawns = found[t.RaidSpawn],
		loot = found[t.LootSpawn],
		extracts = found[t.Extract],
		killers = found[t.KillerSpawn],
		mobs = found[t.MobSpawn],
		doors = found[t.Door],
		patrol = found[t.PatrolPoint],
		hazards = found[t.Hazard],
		rifts = rifts,
		riftsByRegion = riftsByRegion,
	}
end

return MapLoader

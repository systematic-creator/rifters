--!strict
-- Lootable containers (owner playtest t57u). Server-authoritative:
--   * the manifest places containers on loot spots (ContainerRules); each wraps one spot,
--     so the spot's loot is rolled here when a search finishes instead of lying in the open;
--   * a search is a hold on the container's "Search" ProximityPrompt (keyboard E, gamepad X,
--     touch hold). The server times the hold itself (PromptButtonHoldBegan / Ended), checks
--     the distance and a per-player cooldown, and allows one search per container per raid;
--   * the found loot becomes normal pickups in front of the container, reserved for the
--     searcher for Mobs.OwnerReserveSeconds, so taking it goes through RaidManager's pickup
--     checks, the backpack and the stash like any other loot;
--   * personal loot (OT-492, spec 05 section 7, D247, D330): each raider searches every
--     container once and gets their own roll; one search never empties it for the others;
--   * the opened look (doors swung, drawer pulled, lid up) is set on the server and
--     replicates; the model's Opened attribute is true once every raider still in the
--     server has searched it (until then it stays searchable for the rest).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ContainerRules = require(Shared:WaitForChild("ContainerRules"))
local ContainerTypes = require(Shared:WaitForChild("ContainerTypes"))
local LootLayers = require(Shared:WaitForChild("LootLayers"))
local PropBuilder = require(Shared:WaitForChild("PropBuilder"))

local AntiCheat = require(script.Parent.AntiCheat)
local LootSpawner = require(script.Parent.LootSpawner)
local Noise = require(script.Parent.Noise)
local SoundFx = require(script.Parent.SoundFx)

local Containers = {}

-- OT-196: the reward taper (RewardTaper), looked up by name; nil where there is none (the
-- offline test harnesses give this module no such sibling), and then nothing is tapered.
local requireByName: (any) -> any = require :: any

-- OT-296: SkillXp (the skill XP hook), looked up on first use and started once; nil where a
-- harness gives this module no such sibling, and then no skill XP is awarded.
local skillXpModule: any = nil
local function skillXp(): any?
	if skillXpModule == nil then
		local ok, module = pcall(function()
			local m = requireByName((script.Parent :: any).SkillXp)
			m.start()
			return m
		end)
		skillXpModule = if ok and type(module) == "table" then module else false
	end
	return skillXpModule or nil
end

-- OT-266: TimeStageRules (Shared), loaded on first use: only a raid with a bonus cache needs it.
local function timeStageRules(): any?
	local ok, module = pcall(function()
		return require(Shared:WaitForChild("TimeStageRules")) :: any
	end)
	return if ok then module else nil
end
local function rewardTaper(): any?
	local ok, module = pcall(function()
		return (script.Parent :: any).RewardTaper
	end)
	return if ok and module then requireByName(module) else nil
end

export type Context = {
	-- the player's root part when they may search now (alive raider, raid not over), else nil
	rootOf: (Player) -> BasePart?,
	onPickup: (Player, BasePart) -> (),
	-- a finished search: the container type and how many pickups it made (analytics)
	onSearched: (Player, string, number) -> (),
	message: (Player, string) -> (),
	-- OT-266: the raid's current time stage, and the bonus cache rolled for this raid
	-- (TimeStageRules.planCache); both optional
	timeStage: (() -> string?)?,
	bonusCache: { containerType: string, lootTable: string, spotUnit: number }?,
}

type Box = {
	typeId: string,
	def: ContainerTypes.ContainerType,
	model: Model,
	parts: { [string]: BasePart },
	origin: CFrame,
	prompt: ProximityPrompt,
	lootTable: string,
	searched: boolean, -- every raider in the server has searched it: the opened look
	searchedBy: ContainerRules.SearchState, -- OT-492: who has searched it (user ids)
	timeWindow: boolean?, -- OT-266: the bonus cache, searchable only in its time window
}

local holds: { [Player]: ContainerRules.HoldRecord } = {}
local boxes: { Box } = {}

local AUTO_FACE_RANGE = 10

-- Faces a container away from the closest wall around `floor` (8 horizontal rays) and nudges
-- it off that wall so its back does not sink in. Returns (yaw radians, shift along front).
local function autoFace(floor: Vector3, depth: number, ignore: { Instance }): (number, number)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local from = floor + Vector3.new(0, 1.2, 0)
	local nearest, nearestDir = math.huge, nil :: Vector3?
	for i = 0, 7 do
		local a = i * math.pi / 4
		local dir = Vector3.new(math.sin(a), 0, math.cos(a))
		local hit = workspace:Raycast(from, dir * AUTO_FACE_RANGE, params)
		if hit and hit.Instance.CanCollide and hit.Distance < nearest then
			nearest, nearestDir = hit.Distance, dir
		end
	end
	if not nearestDir then
		return 0, 0
	end
	local front = -nearestDir
	-- CFrame.Angles(0, yaw, 0).LookVector is (-sin yaw, 0, -cos yaw): the -Z front
	local yaw = math.atan2(-front.X, -front.Z)
	local shift = math.clamp(depth / 2 + 0.15 - nearest, 0, 2)
	return yaw, shift
end

local function openLook(box: Box)
	for _, entry in box.def.open do
		for _, name in entry.parts do
			local part = box.parts[name]
			if part then
				part.CFrame = PropBuilder.swing(box.origin, entry, part.CFrame)
				part.CanCollide = false
			end
		end
	end
	box.model:SetAttribute("Opened", true)
	box.prompt.Enabled = false
end

local function raiderIds(): { number }
	local ids = {}
	for _, p in Players:GetPlayers() do
		table.insert(ids, p.UserId)
	end
	return ids
end

-- OT-492: opens the container once everyone still here has had their own search.
local function openIfAllSearched(box: Box, ids: { number })
	if not box.searched and ContainerRules.allSearched(box.searchedBy, ids) then
		box.searched = true
		openLook(box)
	end
end

local function search(player: Player, box: Box, manifest: any, tables: { [string]: any }, ctx: Context)
	local cfg = Config.Containers
	local root = ctx.rootOf(player)
	if not root then
		return
	end
	if not AntiCheat.cooldown(player, "container_search", cfg.SearchCooldown) then
		return
	end
	if box.timeWindow then
		-- OT-266: the bonus cache opens only in its time window (dusk and night)
		local rules = timeStageRules()
		local stage = if ctx.timeStage then ctx.timeStage() else nil
		if not rules or not rules.inWindow(stage) then
			ctx.message(player, "Locked tight. It opens after dusk.")
			return
		end
	end
	local body = box.parts.Body
	local distance = (root.Position - body.Position).Magnitude
	local mine = ContainerRules.searchedBy(box.searchedBy, player.UserId)
	local ok, reason = ContainerRules.mayFinish(
		mine or box.searched,
		holds[player],
		box,
		os.clock(),
		box.def.searchSeconds,
		distance,
		cfg
	)
	if not ok then
		if reason == "searched" then
			ctx.message(player, "Already searched.")
		elseif reason == "too_far" and distance > cfg.SearchRange + cfg.FlagSlack then
			AntiCheat.flag(player, "interaction", string.format("search at %.0f studs", distance))
		elseif reason == "too_fast" then
			AntiCheat.flag(player, "interaction", "search hold too short")
		end
		return
	end
	holds[player] = nil
	-- OT-492: this player's own search; the others keep theirs
	ContainerRules.markSearched(box.searchedBy, player.UserId)
	box.model:SetAttribute("SearchCount", ContainerRules.searchCount(box.searchedBy))
	openIfAllSearched(box, raiderIds())
	SoundFx.play(box.def.sound or "door_creak", body)
	Noise.emit(body.Position, cfg.SearchNoise, "search")

	-- OT-179: composed layers plus this container's affinity; the roll count is unchanged
	local regionId = LootLayers.regionAt(manifest, body.Position.X, body.Position.Z)
	local lootTable =
		LootLayers.compose(manifest.id, regionId, box.lootTable, { tables = tables, container = box.typeId })
	local taper = rewardTaper()
	if lootTable and taper then
		-- OT-196: the searcher's own taper (enemy_levels.md 6.2): only the empty weight rises
		lootTable = taper.lootTable(lootTable, taper.forPlayer(player, body.Position))
	end
	local made: { BasePart } = {}
	if lootTable then
		local size = body.Size
		local slots = ContainerRules.dropSlots(8, size.X, size.Z)
		made = LootSpawner.spawnRoll(lootTable, manifest, ctx.onPickup, function(slot: number): Vector3
			local s = slots[(slot % #slots) + 1]
			return (box.origin * CFrame.new(s[1], 1.2, s[2])).Position
		end, if cfg.ReserveSearcher then { ownerUserId = player.UserId } else nil)
	end
	if #made == 0 then
		ctx.message(player, `Nothing useful in the {string.lower(box.def.name)}.`)
	end
	ctx.onSearched(player, box.typeId, #made)
	-- OT-296: a finished search raises Salvaging (or Foraging for food and plants)
	local xp = skillXp()
	if xp then
		xp.award(player, xp.searchSkill(box.typeId), xp.awards().search, "search")
	end
end

local function makePrompt(box: Box): ProximityPrompt
	local body = box.parts.Body
	local def = box.def
	local anchor = Instance.new("Attachment")
	anchor.Name = "SearchPrompt"
	-- the body's front face, at the type's prompt height above the floor
	local rel = body.CFrame:PointToObjectSpace((box.origin * CFrame.new(0, def.promptHeight, 0)).Position)
	anchor.Position = Vector3.new(0, rel.Y, -(body.Size.Z / 2 + 0.1))
	anchor.Parent = body
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Search"
	prompt.ActionText = "Search"
	prompt.ObjectText = def.name
	prompt.HoldDuration = def.searchSeconds
	prompt.MaxActivationDistance = Config.Containers.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX -- Controls.PromptGamepadKey
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.ClickablePrompt = true -- touch: tap and hold the prompt
	prompt.Parent = anchor
	return prompt
end

-- Builds one container of `typeId` on a loot marker and wires its prompt.
local function place(
	marker: BasePart,
	typeId: string,
	lootTable: string,
	yawDegrees: number?,
	folder: Instance,
	ignore: { Instance },
	manifest: any,
	tables: { [string]: any },
	ctx: Context
): Box
	local def = ContainerTypes.Types[typeId]
	local floor = LootSpawner.groundAt(marker.Position)
	local _, bodySize = PropBuilder.bounds(def.parts)
	local yaw, shift
	if yawDegrees then
		yaw, shift = math.rad(yawDegrees), 0
	else
		yaw, shift = autoFace(floor, bodySize[3], ignore)
	end
	local origin = CFrame.new(floor) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, -shift)
	local model = Instance.new("Model")
	model.Name = "Container_" .. typeId
	local parts = PropBuilder.build(model, def.parts, origin, def.colors, {
		collide = true,
		query = true,
		shadows = true,
	})
	model.PrimaryPart = parts.Body
	model:SetAttribute("ContainerType", typeId)
	model:SetAttribute("SearchSeconds", def.searchSeconds)
	model:SetAttribute("Opened", false)
	model.Parent = folder
	local box: Box = {
		typeId = typeId,
		def = def,
		model = model,
		parts = parts,
		origin = origin,
		prompt = nil :: any,
		lootTable = lootTable,
		searched = false,
		searchedBy = ContainerRules.newSearchState(),
	}
	box.prompt = makePrompt(box)
	box.prompt.PromptButtonHoldBegan:Connect(function(player: Player)
		holds[player] = { container = box, began = os.clock(), ended = nil }
	end)
	box.prompt.PromptButtonHoldEnded:Connect(function(player: Player)
		local hold = holds[player]
		if hold and hold.container == box and not hold.ended then
			hold.ended = os.clock()
		end
	end)
	box.prompt.Triggered:Connect(function(player: Player)
		search(player, box, manifest, tables, ctx)
	end)
	table.insert(boxes, box)
	return box
end

-- Builds the manifest's containers on their loot spots. Returns the loot markers that are
-- still open loot (every marker no container wrapped), for LootSpawner.spawnAll. OT-266: a
-- raid's bonus cache (ctx.bonusCache) takes one more open spot, picked by the plan.
function Containers.start(lootMarkers: { BasePart }, manifest: any, parent: Instance, ctx: Context): { BasePart }
	local placements = manifest.containers
	local tables = LootSpawner.tablesFor(manifest)
	local hasPlacements = type(placements) == "table" and #placements > 0
	if not hasPlacements and not ctx.bonusCache then
		return lootMarkers
	end
	local spots: { ContainerRules.Spot } = {}
	for _, marker in lootMarkers do
		local t = marker:GetAttribute("LootTable")
		local p = marker.Position
		table.insert(spots, { x = p.X, y = p.Y, z = p.Z, lootTable = if type(t) == "string" then t else nil })
	end
	local matched: { [number]: number } = {}
	if hasPlacements then
		local problems = ContainerRules.validate(placements, ContainerTypes.Types, tables)
		if #problems > 0 then
			warn(`[Containers] {manifest.id}: no containers: ` .. table.concat(problems, "; "))
			placements = {}
		else
			local matchProblems
			matched, matchProblems = ContainerRules.match(placements, spots)
			if #matchProblems > 0 then
				warn(`[Containers] {manifest.id}: ` .. table.concat(matchProblems, "; "))
			end
		end
	else
		placements = {}
	end

	local folder = Instance.new("Folder")
	folder.Name = "Containers"
	folder.Parent = parent
	local wrapped: { [BasePart]: boolean } = {}
	local ignore: { Instance } = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	for i, placement in placements do
		local spotIndex = matched[i]
		if not spotIndex then
			continue
		end
		local marker = lootMarkers[spotIndex]
		local lootTable = ContainerRules.lootTableFor(placement, spots[spotIndex], manifest)
		place(marker, placement.type, lootTable, placement.yaw, folder, ignore, manifest, tables, ctx)
		wrapped[marker] = true
	end
	Players.PlayerRemoving:Connect(function(player)
		holds[player] = nil
		-- OT-492: a raider leaving may leave only searchers behind
		local ids = {}
		for _, id in raiderIds() do
			if id ~= player.UserId then
				table.insert(ids, id)
			end
		end
		for _, box in boxes do
			openIfAllSearched(box, ids)
		end
	end)

	local open: { BasePart } = {}
	for _, marker in lootMarkers do
		if not wrapped[marker] then
			table.insert(open, marker)
		end
	end
	local plan = ctx.bonusCache
	if plan and #open > 0 and ContainerTypes.Types[plan.containerType] and tables[plan.lootTable] then
		-- OT-266: the time-window bonus cache replaces one open spot's loot roll
		local index = math.clamp(math.floor(plan.spotUnit * #open) + 1, 1, #open)
		local marker = table.remove(open, index) :: BasePart
		local box = place(marker, plan.containerType, plan.lootTable, nil, folder, ignore, manifest, tables, ctx)
		box.timeWindow = true
		box.model:SetAttribute("BonusCache", true)
		box.prompt.ObjectText = "Night Cache"
	end
	return open
end

-- How many containers this server built (tests and debugging).
function Containers.count(): number
	return #boxes
end

return Containers

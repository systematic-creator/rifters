--!strict
-- Hub celestial bodies (Game Bible rev 12, docs/hub_redesign.md section 11, owner t103u).
-- Builds Shared.HubCelestialSpec locally: the Crown of Fallen Reach on the moon's direction
-- (the key light), the Shattered Moon opposite it (rim), the Candy Aurora (fill) and two
-- small moons (fixed over their districts in V2, orbiting in legacy). Client only: the server builds and updates nothing.
-- Cost: 48 parts (all opaque or fully invisible), 2 Beams, 1 emitter, no lights, no
-- per-frame code. Motion is chained 120-degree CFrame tweens (one per moving body, at
-- most once per 10 minutes per turn), re-placed only when Lighting's clock changes.
-- Quality gate (as HubSkyFx and HubEvolvedFx): the bodies always show; motion and the
-- debris dust need graphics level 4+ (or Automatic).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Settings = UserSettings():GetService("UserGameSettings")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Spec = require(Shared:WaitForChild("HubCelestialSpec"))
local Config = require(Shared:WaitForChild("Config"))

local HubCelestialFx = {}
local started = false

local STEP = 120 -- degrees per tween; three tweens make a turn

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function v3(p: { number }): Vector3
	return Vector3.new(p[1], p[2], p[3])
end

local function allowsMotion(): boolean
	local quality = Settings.SavedQualityLevel
	return quality == Enum.SavedQualitySetting.Automatic or quality.Value > 3
end

local function localCFrame(d: Spec.Descriptor): CFrame
	return CFrame.new(d.pos[1], d.pos[2], d.pos[3])
		* CFrame.Angles(0, math.rad(d.ry or 0), 0)
		* CFrame.Angles(math.rad(d.rx or 0), 0, math.rad(d.rz or 0))
end

local function makePart(d: Spec.Descriptor, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Name = d.name
	if d.shape == "Ball" then
		p.Shape = Enum.PartType.Ball
	elseif d.shape == "Cylinder" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Size = v3(d.size)
	p.Color = rgb(d.color)
	p.Material = (Enum.Material :: any)[d.material]
	p.Transparency = d.transparency or 0
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Locked = true
	p.Parent = parent
	return p
end

function HubCelestialFx.start()
	local player = Players.LocalPlayer
	if started or not player then
		return
	end
	local wedges: { Spec.Wedge }? = nil
	if Config.Hub.LayoutV2 then
		local districts = require(Shared:WaitForChild("HubDistricts"))
		local layout: { Spec.Wedge } = {}
		for i, w in districts.wedges do
			layout[i] = { axis = w.axis, genreIds = w.genreIds }
		end
		wedges = layout
	end
	started = true
	local alive = true
	local folder = Instance.new("Folder")
	folder.Name = "LocalHubCelestial"
	folder.Parent = workspace

	-- One model per body; parts sit at their body-local CFrame relative to the root part
	-- (the first descriptor), welded so a single CFrame write moves the whole body.
	type Built = { root: BasePart, parts: { BasePart }, offsets: { CFrame }, dust: ParticleEmitter? }
	local built: { [string]: Built } = {}
	local function buildBody(body: Spec.Body): Built
		local model = Instance.new("Model")
		model.Name = body.id
		model.Parent = folder
		local b: Built = { root = nil :: any, parts = {}, offsets = {} }
		for i, d in body.parts do
			local p = makePart(d, model)
			table.insert(b.parts, p)
			table.insert(b.offsets, localCFrame(d))
			if i == 1 then
				b.root = p
				model.PrimaryPart = p
			end
			if d.emitter then
				local dust = Instance.new("ParticleEmitter")
				-- the default sprite: no uploaded assets
				dust.Name = "DebrisDust"
				dust.Rate = Spec.DebrisDust.rate -- the hub budget allows at most 15
				dust.Lifetime = NumberRange.new(Spec.DebrisDust.lifetime)
				dust.Speed = NumberRange.new(Spec.DebrisDust.speed)
				dust.Size = NumberSequence.new(Spec.DebrisDust.size)
				dust.Color = ColorSequence.new(rgb(Spec.DebrisDust.color))
				dust.LightEmission = 0.6
				dust.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.3, 0.5),
					NumberSequenceKeypoint.new(1, 1),
				})
				dust.Enabled = false
				dust.Parent = p
				b.dust = dust
			end
		end
		built[body.id] = b
		return b
	end

	-- Place a whole body: the root at `cf`, every other part at root * its offset.
	local function placeBody(b: Built, cf: CFrame)
		local rootOffset = b.offsets[1]
		for i, p in b.parts do
			p.CFrame = cf * rootOffset:Inverse() * b.offsets[i]
		end
	end

	-- Weld the non-root parts to the root (unanchored) so a tween on the root carries them.
	-- Lay the body out first: a WeldConstraint keeps the offset the parts have when it is made.
	local function weldToRoot(b: Built)
		placeBody(b, b.root.CFrame)
		for i, p in b.parts do
			if i > 1 then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = b.root, p
				w.Parent = p
				p.Anchored = false
				p.Massless = true
			end
		end
	end

	local tweens: { [BasePart]: Tween } = {}
	local spinners: { { part: BasePart, base: CFrame, seconds: number, angle: number } } = {}

	local function spinStep(s: { part: BasePart, base: CFrame, seconds: number, angle: number })
		if not alive or not allowsMotion() then
			return
		end
		local nextAngle = s.angle + STEP
		local goal = s.base * CFrame.Angles(0, math.rad(nextAngle), 0)
		local t = TweenService:Create(
			s.part,
			TweenInfo.new(s.seconds * STEP / 360, Enum.EasingStyle.Linear),
			{ CFrame = goal }
		)
		tweens[s.part] = t
		t.Completed:Connect(function(state)
			t:Destroy()
			if tweens[s.part] == t then
				tweens[s.part] = nil
			end
			if state == Enum.PlaybackState.Completed then
				s.angle = nextAngle % 360
				spinStep(s)
			end
		end)
		t:Play()
	end

	local function setSpinBase(s: { part: BasePart, base: CFrame, seconds: number, angle: number }, base: CFrame)
		local running = tweens[s.part]
		if running then
			running:Cancel()
		end
		s.base = base
		s.part.CFrame = base * CFrame.Angles(0, math.rad(s.angle), 0)
		spinStep(s)
	end

	local centre = v3(Spec.Centre)
	local anchorsByBody: { [string]: { BasePart } } = {}

	for _, body in Spec.bodies do
		if body.placement == "band" then
			local list: { BasePart } = {}
			for _, d in body.parts do
				local p = makePart(d, folder)
				local a = Instance.new("Attachment")
				a.Name = "Band"
				a.Parent = p
				table.insert(list, p)
			end
			anchorsByBody[body.id] = list
			for _, spec in Spec.AuroraBeams do
				local beam = Instance.new("Beam")
				beam.Name = "AuroraBeam"
				beam.Attachment0 = list[spec.from]:FindFirstChildOfClass("Attachment")
				beam.Attachment1 = list[spec.to]:FindFirstChildOfClass("Attachment")
				beam.Width0, beam.Width1 = spec.width0, spec.width1
				beam.Color = ColorSequence.new(rgb(spec.colors[1]), rgb(spec.colors[2]))
				beam.LightEmission = 1
				beam.LightInfluence = 0
				beam.FaceCamera = true
				beam.Segments = 12
				beam.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.75),
					NumberSequenceKeypoint.new(0.5, 0.45),
					NumberSequenceKeypoint.new(1, 0.75),
				})
				beam.Parent = list[spec.from]
			end
		elseif body.placement == "orbit" and not wedges then
			local o = assert(body.orbit, "orbit")
			local b = buildBody(body)
			local pivotIndex = if body.id == "dust_moon" then 1 else 2
			local pivot = makePart(Spec.pivots[pivotIndex], folder)
			local base = CFrame.new(centre) * CFrame.Angles(math.rad(o.tilt), 0, 0)
			pivot.CFrame = base * CFrame.Angles(0, math.rad(o.phase), 0)
			placeBody(b, pivot.CFrame * CFrame.new(o.radius, o.height, 0))
			weldToRoot(b)
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = pivot, b.root
			w.Parent = b.root
			b.root.Anchored = false
			b.root.Massless = true
			table.insert(spinners, { part = pivot, base = base, seconds = o.seconds, angle = o.phase })
		else
			local b = buildBody(body)
			if body.spinSeconds then
				weldToRoot(b)
				table.insert(spinners, { part = b.root, base = CFrame.new(), seconds = body.spinSeconds, angle = 0 })
			end
		end
	end

	-- Static bodies follow the key (moon) direction; their spin base moves with them.
	local function place()
		local moon = Lighting:GetMoonDirection()
		local key = Spec.keyDirection({ moon.X, moon.Y, moon.Z })
		local spots = Spec.place(key, wedges)
		for _, body in Spec.bodies do
			local points = spots[body.id]
			if not points then
				continue
			end
			if body.placement == "band" then
				for i, p in anchorsByBody[body.id] do
					p.CFrame = CFrame.new(v3(points[i]))
				end
				continue
			end
			local b = built[body.id]
			local pos = v3(points[1])
			-- face the hub, then tilt (the Crown's rings open toward the island)
			local cf = CFrame.lookAt(pos, centre)
				* CFrame.Angles(math.rad(body.tiltX or 0), 0, math.rad(body.tiltZ or 0))
			local spinning = false
			for _, s in spinners do
				if s.part == b.root then
					spinning = true
					setSpinBase(s, cf)
				end
			end
			if not spinning then
				placeBody(b, cf)
			end
		end
	end

	local function qualityChanged()
		local motion = allowsMotion()
		for _, b in built do
			if b.dust then
				b.dust.Enabled = motion
			end
		end
		for _, s in spinners do
			local running = tweens[s.part]
			if motion and not running then
				spinStep(s)
			elseif not motion and running then
				running:Cancel()
			end
		end
	end

	place()
	qualityChanged()

	local stopZones = if wedges then require(script.Parent:WaitForChild("HubLightingZones")).start(centre) else nil
	local conns: { RBXScriptConnection } = {
		Lighting:GetPropertyChangedSignal("ClockTime"):Connect(place),
		Lighting:GetPropertyChangedSignal("GeographicLatitude"):Connect(place),
		Settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(qualityChanged),
	}
	table.insert(
		conns,
		player.AncestryChanged:Connect(function(_, parent)
			if parent ~= nil or not alive then
				return
			end
			alive = false
			started = false
			for _, c in conns do
				c:Disconnect()
			end
			for _, t in tweens do
				t:Cancel()
			end
			if stopZones then
				stopZones()
			end
			folder:Destroy()
		end)
	)
end

return HubCelestialFx

--!strict
-- Extraction zones: stand inside an Extract marker for its countdown to leave the raid.
-- Leaving the zone resets the countdown. Extracting is noisy.
-- OT-203 (docs/rift_points.md section 6): rift points are exit zones too. An optional `gate`
-- says whether a new countdown may start in a zone (sealed or closing rifts, the 60 s settle
-- for every exit); a blocked player gets { active = false, sealed = true, remaining = n } on
-- ExtractProgress. A countdown already running is never stopped by the gate (closing lets
-- players inside finish). `noiseRadius` sets each zone's countdown noise (field exits 35).
-- `step` is one tick of the loop, so the rules are testable without the task scheduler.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Noise = require(script.Parent.Noise)
local Zones = require(script.Parent.Zones)

local Extraction = {}

Extraction.FieldNoiseRadius = 35

export type Options = {
	zones: { BasePart },
	defaultSeconds: number?,
	isActive: () -> boolean,
	raiders: () -> { Player }, -- players alive in the raid
	onProgress: (Player, any) -> (),
	onExtract: (Player, string, BasePart) -> (),
	gate: ((zone: BasePart) -> (boolean, number?))?, -- may a new countdown start here? (seconds left)
	noiseRadius: ((zone: BasePart) -> number)?,
}

type Progress = { zone: BasePart, t: number, lastNoise: number }
type Blocked = { zone: BasePart, remaining: number? }
export type State = {
	opts: Options,
	progress: { [Player]: Progress },
	blocked: { [Player]: Blocked },
}

function Extraction.new(opts: Options): State
	return { opts = opts, progress = {}, blocked = {} }
end

function Extraction.step(state: State, step: number)
	local opts = state.opts
	local progress = state.progress
	local blocked = state.blocked
	if not opts.isActive() then
		return
	end
	local seen: { [Player]: boolean } = {}
	for _, player in opts.raiders() do
		seen[player] = true
		local root = Zones.rootOf(player)
		local inside: BasePart? = nil
		if root then
			for _, z in opts.zones do
				if Zones.contains(z, root.Position) then
					inside = z
					break
				end
			end
		end
		local cur: Progress? = progress[player]
		if inside then
			local zone: BasePart = inside
			local name = tostring(zone:GetAttribute("ExtractName") or zone:GetAttribute("RiftName") or zone.Name)
			if not (cur and cur.zone == zone) and opts.gate then
				local ok, remaining = opts.gate(zone)
				if not ok then
					progress[player] = nil
					local was = blocked[player]
					local rounded = if remaining then math.ceil(remaining) else nil
					if not was or was.zone ~= zone or was.remaining ~= rounded then
						blocked[player] = { zone = zone, remaining = rounded }
						opts.onProgress(player, { active = false, sealed = true, name = name, remaining = rounded })
					end
					continue
				end
			end
			blocked[player] = nil
			local c: Progress = if cur and cur.zone == zone then cur else { zone = zone, t = 0, lastNoise = 0 }
			progress[player] = c
			c.t += step
			local zoneSeconds = zone:GetAttribute("ExtractSeconds")
			local needed = if type(zoneSeconds) == "number"
				then zoneSeconds
				else (opts.defaultSeconds or Config.DefaultExtractSeconds)
			if c.t - c.lastNoise >= 1 and root then
				c.lastNoise = c.t
				local radius = if opts.noiseRadius then opts.noiseRadius(zone) else Extraction.FieldNoiseRadius
				Noise.emit(root.Position, radius, "extract")
			end
			if c.t >= needed then
				progress[player] = nil
				opts.onProgress(player, { active = false })
				opts.onExtract(player, name, zone)
			else
				opts.onProgress(player, {
					active = true,
					name = name,
					progress = c.t / needed,
					remaining = math.ceil(needed - c.t),
				})
			end
		else
			if cur or blocked[player] then
				opts.onProgress(player, { active = false })
			end
			progress[player] = nil
			blocked[player] = nil
		end
	end
	for player in progress do
		if not seen[player] then
			progress[player] = nil
		end
	end
	for player in blocked do
		if not seen[player] then
			blocked[player] = nil
		end
	end
end

function Extraction.start(opts: Options): State
	local state = Extraction.new(opts)
	local step = 0.2
	task.spawn(function()
		while true do
			task.wait(step)
			Extraction.step(state, step)
		end
	end)
	return state
end

return Extraction

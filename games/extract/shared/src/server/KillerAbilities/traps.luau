--!strict
-- KILLER ABILITY: traps. While WANDERING, the killer sets a bear trap at its feet every
-- `interval` ({min, max}) seconds: at most `maxTraps` at once (the oldest is removed
-- first) and never within `minSpacing` of another trap. A trap is a dim metal part that
-- arms after `armSeconds` with a click (`trap_arm` at the killer, who is standing on it).
-- A survivor who steps on an armed trap takes `damage` (capped at 20: traps never kill on
-- their own) and is slowed (`slowFactor` x speed for `slowSeconds`); the trap snaps with a
-- noise ping (the killer hears it) and is spent. Traps rust away after `lifetime` and are
-- removed when the killer is.
-- Params: interval, firstDelay, maxTraps, minSpacing, armSeconds, triggerRadius, damage,
-- slowFactor, slowSeconds, noiseRadius, lifetime, groundOffset.
-- Uses only the ctx API (see games/extract/docs/killers.md), so Lune can test it.

local MAX_DAMAGE = 20 -- per trap, whatever the params say
local TRAP_SIZE = Vector3.new(2.6, 0.3, 2.6)
local TRAP_COLOR = { 84, 82, 78 } -- dim metal: readable in a flashlight beam

type Trap = { pos: Vector3, part: any, armed: boolean, spent: boolean }

-- Roblox API calls stay in these small functions.
local function makePart(parent: Instance, pos: Vector3): BasePart
	local p = Instance.new("Part")
	p.Name = "BearTrap"
	p.Size = TRAP_SIZE
	p.CFrame = CFrame.new(pos + Vector3.new(0, TRAP_SIZE.Y / 2, 0))
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Metal
	p.Color = Color3.fromRGB(TRAP_COLOR[1], TRAP_COLOR[2], TRAP_COLOR[3])
	p.Reflectance = 0.15
	p.Transparency = 0.4 -- not armed yet
	p:SetAttribute("Armed", false)
	p.Parent = parent
	return p
end

local function showArmed(part: BasePart)
	part.Transparency = 0
	part:SetAttribute("Armed", true)
end

local function removePart(part: Instance)
	part:Destroy()
end

local function onKillerRemoved(model: any, fn: () -> ())
	if typeof(model) == "Instance" then
		model.Destroying:Connect(fn)
	end
end

return {
	id = "traps",
	new = function(ctx: any, params: any)
		local traps: { Trap } = {}
		local nextAt = ctx.now() + (params.firstDelay or 0)

		local function remove(t: Trap)
			local i = table.find(traps, t)
			if i then
				table.remove(traps, i)
			end
			if t.part then
				removePart(t.part)
				t.part = nil
			end
		end

		local function place(pos: Vector3)
			if #traps >= params.maxTraps then
				remove(traps[1]) -- oldest first
			end
			local t: Trap = { pos = pos, part = makePart(ctx.worldFolder, pos), armed = false, spent = false }
			table.insert(traps, t)
			ctx.after(params.armSeconds, function()
				if t.part and not t.spent then
					t.armed = true
					showArmed(t.part)
					ctx.playSound("trap_arm") -- the click: a telegraph
				end
			end)
			ctx.after(params.lifetime, function()
				remove(t)
			end)
		end

		local function spacedFrom(pos: Vector3): boolean
			for _, t in traps do
				if (t.pos - pos).Magnitude < params.minSpacing then
					return false
				end
			end
			return true
		end

		local function checkTriggers()
			for i = #traps, 1, -1 do
				local t = traps[i]
				if t.armed and not t.spent then
					for _, p in ctx.players() do
						local pos = ctx.positionOf(p)
						if pos then
							local flat = Vector3.new(pos.X - t.pos.X, 0, pos.Z - t.pos.Z).Magnitude
							local up = pos.Y - t.pos.Y
							if flat <= params.triggerRadius and up >= -1 and up <= 6 then
								t.spent = true
								ctx.damagePlayer(p, math.min(params.damage, MAX_DAMAGE))
								ctx.slowPlayer(p, params.slowFactor, params.slowSeconds)
								ctx.noise(t.pos, params.noiseRadius)
								if ctx.playSoundAt then
									ctx.playSoundAt("trap_snap", t.pos)
								end
								remove(t)
								break -- one survivor per trap
							end
						end
					end
				end
			end
		end

		onKillerRemoved(ctx.model, function()
			for i = #traps, 1, -1 do
				remove(traps[i])
			end
		end)

		return {
			tick = function(_dt: number, intent: any)
				checkTriggers() -- traps work whatever the killer is doing
				local now = ctx.now()
				if intent.state ~= "wander" or now < nextAt then
					return
				end
				local feet = ctx.position() - Vector3.new(0, params.groundOffset, 0)
				if spacedFrom(feet) then
					nextAt = now + params.interval[1] + math.random() * (params.interval[2] - params.interval[1])
					place(feet)
				end
			end,
			traps = function(): { Trap } -- read-only view for tests
				return traps
			end,
		}
	end,
}

--!strict
-- Plays sounds from Shared/Sounds by name. Server-side sounds replicate to every client.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))

local SoundFx = {}

local function make(name: string, parent: Instance, looped: boolean?): Sound?
	local def = Sounds[name]
	if not def or not def.id then
		return nil -- unknown or not yet sourced: stay silent
	end
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. tostring(def.id)
	s.Volume = def.volume
	s.Looped = if looped == nil then def.looped else looped
	s.RollOffMaxDistance = 120
	s.Parent = parent
	return s
end

-- One-shot sound at a part (3D) or in SoundService (2D). Cleans itself up.
function SoundFx.play(name: string, at: Instance?)
	local s = make(name, at or SoundService, false)
	if s then
		s:Play()
		Debris:AddItem(s, 30)
	end
end

-- A looping sound attached to a part (e.g. footsteps). Returns it so the caller can
-- start/stop it.
function SoundFx.loop(name: string, at: Instance): Sound?
	return make(name, at, true)
end

-- Ambient beds (2D, looped) for a map.
function SoundFx.ambience(names: { string }?)
	if not names then
		return
	end
	for _, name in names do
		local s = make(name, SoundService, true)
		if s then
			s:Play()
		end
	end
end

return SoundFx

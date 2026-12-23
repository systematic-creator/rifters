--!strict
-- Environmental hazards: Hazard marker zones damage players inside them (attribute
-- Damage = health per second). Theme-neutral: fire, gas, cold, radiation, deep water...
local Zones = require(script.Parent.Zones)

local Hazards = {}

function Hazards.start(zones: { BasePart }, players: () -> { Player }, isActive: () -> boolean)
	if #zones == 0 then
		return
	end
	local step = 0.5
	task.spawn(function()
		while true do
			task.wait(step)
			if isActive() then
				for _, player in players() do
					local root = Zones.rootOf(player)
					local humanoid = Zones.humanoidOf(player)
					if root and humanoid then
						for _, z in zones do
							if Zones.contains(z, root.Position) then
								local dps = z:GetAttribute("Damage")
								humanoid:TakeDamage((if type(dps) == "number" then dps else 5) * step)
								break
							end
						end
					end
				end
			end
		end
	end)
end

return Hazards

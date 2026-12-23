--!strict
local Ui = require(script.Parent.Ui)

local LevelBanner = {}

function LevelBanner.start(parent: Instance, top: number)
	local banner = Ui.chip(parent, "", UDim2.fromOffset(200, 32), {
		Name = "LevelBanner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, top),
		TextColor3 = Ui.Colors.Info,
		BackgroundTransparency = 0.1,
		Visible = false,
		ZIndex = 10,
	})
	local previous: number? = nil
	local generation = 0
	return function(level: number)
		local last = previous
		previous = level
		if last == nil or level == last then
			return
		end
		generation += 1
		banner.Visible = level > last
		if banner.Visible then
			banner.Text = `Level up!  LV {level}`
			local current = generation
			task.delay(1.2, function()
				if generation == current and banner.Parent then
					banner.Visible = false
				end
			end)
		end
	end
end

return LevelBanner

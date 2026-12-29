--!strict
local luau = require("@lune/luau")

return function(ctx: any)
	-- Run the heartbeat's timer block without mounting the Roblox GUI.
	local source = ctx.fs.readFile(ctx.GAME .. "/shared/src/client/RaidHud.luau")
	local block = assert(source:match("local left = math%.max%([^\n]+\n(.-)\n%s*local battery ="))
	local render = luau.load("local phase, left, timerLabel, Ui = ...\n" .. block .. "\nreturn timerLabel")
	local ui = { Colors = { Danger = "red", Text = "normal" } }

	ctx.test("raid timer uses readable phase labels and hides unknown phases", function()
		ctx.eq(render("waiting", 0, {}, ui).Text, "Waiting")
		ctx.eq(render("ended", 0, {}, ui).Text, "Raid ended")
		ctx.eq(render("unknown", 0, {}, ui).Text, "--:--")
	end)

	ctx.test("only the raid countdown changes colour below one minute", function()
		local raid = render("raid", 60, {}, ui)
		ctx.eq(raid.Text, "01:00")
		ctx.eq(raid.TextColor3, "normal")
		local late = render("raid", 59, {}, ui)
		ctx.eq(late.Text, "00:59")
		ctx.eq(late.TextColor3, "red")
		local deploying = render("deploying", 5, {}, ui)
		ctx.eq(deploying.Text, "In 00:05")
		ctx.eq(deploying.TextColor3, "normal")
	end)
end

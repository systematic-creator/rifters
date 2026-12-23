--!strict
return function(ctx: any)
	local path = ctx.GAME .. "/shared/src/client/"
	local hub = ctx.fs.readFile(path .. "HubHud.luau")
	local grid = ctx.fs.readFile(path .. "InventoryGrid.luau")
	local function contains(source: string, fragment: string)
		ctx.check(string.find(source, fragment, 1, true) ~= nil, fragment)
	end
	-- Exercise the actual nested client functions without loading Roblox services.
	local function extract(source: string, name: string, prelude: string)
		local body = assert(source:match("local function " .. name .. "%(.-\n\tend"))
		return ctx.luau.load(prelude .. "\n" .. body .. "\nreturn " .. name)()
	end
	ctx.test("OT-300 phone and TV grids reserve whole rows above the footer", function()
		local heights = extract(hub, "gridHeights", "")
		for _, sample in { { 368, 70 }, { 368, 94 }, { 274, 94 } } do
			local h, p = sample[1], sample[2]
			for _, show in { true, false } do
				local strip, stash, compact = heights(h, p, 4, show)
				ctx.check(stash >= p and stash % p == 0, "whole stash rows")
				ctx.check(if show then strip >= p and strip % p == 0 else strip == 0, "loadout")
				local used = if compact then math.max(strip, stash) else stash + strip + (if show then 18 else 0)
				ctx.check(used + 18 + 56 <= h, "clear of detail bar")
			end
		end
		contains(hub, "stashHolder.Size = UDim2.new(width, 0, 0, stashHeight)")
	end)
	ctx.test("OT-300 empty slots link across and down the scrolling grid", function()
		contains(grid, 'local empty = Ui.make("TextButton"')
		contains(grid, "ScrollBarThickness = 8")
		contains(grid, "cue.Visible = frame.Visible")
		local link = extract(grid, "linkSlots", "local connections = {}")
		local slots: { any } = {}
		for i = 1, 6 do
			slots[i] = {
				Name = if i > 2 then "Empty" else "Item",
				SelectionGained = {
					Connect = function()
						return {}
					end,
				},
			}
		end
		link(slots, 3)
		ctx.check(
			slots[3].Selectable and slots[2].NextSelectionRight == slots[3] and slots[3].NextSelectionLeft == slots[2],
			"horizontal"
		)
		ctx.check(slots[3].NextSelectionDown == slots[6] and slots[6].NextSelectionUp == slots[3], "empty column")
	end)
	ctx.test("OT-300 Settings caption and live device hints", function()
		contains(hub, 'end, "settings")')
		contains(hub, "caption.TextWrapped = false")
		local hint =
			extract(hub, "inspectHint", 'local Device = {glyph=function(key) assert(key=="ButtonA") return "A" end}')
		ctx.eq(hint("gamepad"), "A Inspect", "controller")
		ctx.eq(hint("touch"), "Tap to inspect", "touch")
		ctx.eq(hint("keyboard"), "Click to inspect", "mouse")
		contains(hub, "inspectHint(Device.mode)")
		ctx.check(
			hub:match("Device%.onChange%(function%(%)%s+updateSquadLabel%(lastSquad%).-renderDetail%(%)") ~= nil,
			"refresh hint"
		)
	end)
end

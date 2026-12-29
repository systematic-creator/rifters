--!strict
-- Tests: OT-341, the full map Close button is a 44 px touch target (Bible 09-ui:
-- 44 px minimum touch targets). The button uses UiTheme.Touch, the map layer starts
-- below the whole button in the header, and the button stays the first controller
-- selection when the full map opens.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local check, eq, test = ctx.check, ctx.eq, ctx.test
	local fs = ctx.fs
	local luau = ctx.luau
	local GAME = ctx.GAME
	local SHARED = ctx.SHARED
	local loadModule = ctx.loadModule

	print("ot-341 full map close touch target")

	local UiTheme = loadModule(SHARED .. "UiTheme.luau")
	local CLIENT = GAME .. "/shared/src/client/"
	local src = fs.readFile(CLIENT .. "MapClient.luau")
	local code = (src:gsub("%-%-[^\n]*", ""))

	local function evalOffset(expr: string): number
		local replaced = expr:gsub("UiTheme%.Touch", tostring(UiTheme.Touch))
		check(replaced:match("^[%d%s%+%-%*%(%)%.]+$") ~= nil, `offset expression is plain arithmetic: {expr}`)
		local chunk = luau.load(`return ({replaced})`, { debugName = "ot-341 offset" })
		local value = chunk()
		check(type(value) == "number", `offset expression gives a number: {expr}`)
		return value :: number
	end

	local function splitArgs(text: string): { string }
		local out: { string } = {}
		for part in (text .. ","):gmatch("(.-),") do
			local trimmed = part:match("^%s*(.-)%s*$") :: string
			table.insert(out, trimmed)
		end
		return out
	end

	test("ot-341: UiTheme.Touch is the 44 px minimum and MapClient requires it from Shared", function()
		eq(UiTheme.Touch, 44, "UiTheme.Touch is 44")
		check(UiTheme.Touch >= 44, "the touch minimum is at least 44 px")
		check(
			code:find('require(Shared:WaitForChild("UiTheme"))', 1, true) ~= nil,
			"MapClient requires UiTheme from Shared"
		)
		check(code:find("UiTheme.Touch", 1, true) ~= nil, "MapClient sizes the Close button from UiTheme.Touch")
	end)

	test("ot-341: the Close button is at least 44 by 44 px", function()
		local args = code:match('Ui%.button%(full,%s*"Close",%s*UDim2%.fromOffset%(([^)]+)%)')
		check(args ~= nil, "the full map has a Close button made with Ui.button")
		local parts = splitArgs(args :: string)
		eq(#parts, 2, "the Close button size has a width and a height")
		local width = evalOffset(parts[1])
		local height = evalOffset(parts[2])
		check(width >= UiTheme.Touch, `Close width is at least {UiTheme.Touch} px (got {width})`)
		check(height >= UiTheme.Touch, `Close height is at least {UiTheme.Touch} px (got {height})`)
		check(height >= 44 and width >= 44, "the Close button is at least 44 by 44 px")
	end)

	test("ot-341: the map layer starts below the whole Close button and the title stays in the header", function()
		local closeArgs = code:match('Ui%.button%(full,%s*"Close",%s*UDim2%.fromOffset%(([^)]+)%)')
		check(closeArgs ~= nil, "the Close button size is readable")
		local closeHeight = evalOffset(splitArgs(closeArgs :: string)[2])
		local closeTopText = code:match("closeBtn%.Position%s*=%s*UDim2%.new%(1,%s*%-8,%s*0,%s*([^,%)]+)")
		check(closeTopText ~= nil, "the Close button position is readable")
		local closeTop = evalOffset(closeTopText :: string)
		local closeBottom = closeTop + closeHeight

		local layerAt = code:find("local fullLayer", 1, true)
		check(layerAt ~= nil, "the full map layer exists")
		local layerCode = code:sub(layerAt :: number, (layerAt :: number) + 400)
		local layerTopText = layerCode:match("Position%s*=%s*UDim2%.fromOffset%(0,%s*([^)]+)%)")
		check(layerTopText ~= nil, "the map layer top is readable")
		local layerTop = evalOffset(layerTopText :: string)
		check(layerTop >= closeBottom, `the map layer starts below the Close button ({layerTop} >= {closeBottom})`)

		local layerHeightText = layerCode:match("Size%s*=%s*UDim2%.new%(1,%s*0,%s*1,%s*([^)]+)%)")
		check(layerHeightText ~= nil, "the map layer height is readable")
		eq(evalOffset(layerHeightText :: string), -layerTop, "the map layer height keeps the map inside the panel")

		local titleArgs = code:match('Ui%.label%(full,%s*"Map",%s*UDim2%.new%(1,%s*%-120,%s*0,%s*([^)]+)%)')
		check(titleArgs ~= nil, "the full map title is readable")
		local titleHeight = evalOffset(titleArgs :: string)
		local titleTopText = code:match('Ui%.label%(full,%s*"Map".-Position%s*=%s*UDim2%.fromOffset%(12,%s*([^)]+)%)')
		check(titleTopText ~= nil, "the title position is readable")
		local titleTop = evalOffset(titleTopText :: string)
		check(titleHeight > 0, "the title has height")
		check(titleTop + titleHeight <= layerTop, "the whole title sits in the header above the map")
	end)

	test("ot-341: the Close button remains the first controller selection", function()
		local openAt = code:find("Nav.open(MapClient.Panel", 1, true)
		check(openAt ~= nil, "opening the full map registers the panel with Nav")
		local openCode = code:sub(openAt :: number, (openAt :: number) + 300)
		check(openCode:find("first = closeBtn", 1, true) ~= nil, "Nav.open keeps first = closeBtn")
		check(openCode:find("root = full", 1, true) ~= nil, "controller focus stays trapped in the full map")
		check(code:find("local function closeFull()", 1, true) ~= nil, "the Close path still exists")
		check(code:find('Ui.button(full, "Close"', 1, true) ~= nil, "Close still closes through closeFull")
		check(code:find("mini.Activated:Connect(toggleFull)", 1, true) ~= nil, "tapping the minimap still toggles")
		check(code:find("MapClient.Key", 1, true) ~= nil, "the M key binding is kept")
		check(code:find("MapClient.PadAction", 1, true) ~= nil, "the controller shortcut binding is kept")
		check(code:find("Nav.close(MapClient.Panel)", 1, true) ~= nil, "B still closes through Nav")
	end)
end

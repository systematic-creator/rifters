--!strict
return function(ctx: any)
	local env = table.clone(ctx.buildEnv)
	local deps =
		{ Controls = ctx.loadModule(ctx.SHARED .. "Controls.luau"), SafeArea = ctx.SafeArea, UiTheme = ctx.UiTheme }
	local shared = {
		WaitForChild = function(_, name)
			return name
		end,
	}
	env.game = {
		GetService = function()
			return {
				WaitForChild = function()
					return shared
				end,
			}
		end,
	}
	env.require = function(name)
		return deps[name]
	end
	local board = ctx.loadModule(ctx.GAME .. "/shared/src/client/ContractBoard.luau", env)
	local maps = ctx.loadModule(ctx.SHARED .. "MapList.luau")
	local function scopeText(scope: any)
		return board.scopeText({ scope = scope }, maps)
	end
	ctx.test("Contract scope uses unique map names in contract order", function()
		ctx.eq(scopeText({ maps = { "dust_creek" } }), "On Rust Lands")
		ctx.eq(scopeText({ maps = { "forest_cabin" } }), "On Lantern's Rest")
		ctx.eq(
			scopeText({ maps = { "dust_creek", "forest_cabin", "slasher_town", "dust_creek" } }),
			"On Rust Lands or Lantern's Rest"
		)
	end)
	ctx.test("Contract scope omits unknown and missing destinations", function()
		ctx.eq(scopeText(nil), nil)
		ctx.eq(scopeText({ maps = { "unknown_map" } }), nil)
		ctx.eq(scopeText({ genre = "unknown_genre" }), nil)
	end)
	for genre, realm in
		{
			horror = "Horror",
			western = "Rust Lands",
			postapoc = "Rust Lands",
			cartoon = "Wacky World",
			fantasy = "Sundered Realm",
			scifi = "Neon Spire",
			cyberpunk = "Neon Spire",
		}
	do
		ctx.test(`Contract Realm for {genre}`, function()
			ctx.eq(scopeText({ genre = genre }), `Any {realm} map`)
		end)
	end
	ctx.test("Held and posted details show scope before level and preserve story and warning", function()
		local ui = {
			Colors = { Warn = "amber", Dim = "dim" },
			clear = function() end,
			make = function(_, props)
				props.Parent[props.Name] = props
				return props
			end,
			label = function(parent, text, size, props)
				props.Text, props.Size = text, size
				parent[props.Name] = props
				return props
			end,
			button = function(parent, _, size)
				return { Parent = parent, Size = size }
			end,
			minText = function() end,
		}
		local function card(state: string)
			return {
				key = state,
				state = state,
				coins = 40,
				progress = 1,
				count = 2,
				story = "Follow the trail.",
				warn = "hunted",
			}
		end
		local view = { active = { card("active") }, offers = { card("offered") } }
		local built: any = { tabs = {}, list = {}, buttons = {} }
		board.fill(built, ui, view, "freelance", nil, {}, function()
			return "Rec. Lv 1 to 8", nil, nil, scopeText({ maps = { "slasher_town" } })
		end)
		for key, prefix in { active = "Daily · 1/2 · 40 Credits", offered = "Daily · 40 Credits" } do
			local frame = built.list["Contract_" .. key]
			ctx.eq(frame.Detail.Text, `{prefix} · On Lantern's Rest · Rec. Lv 1 to 8`)
			ctx.eq(frame.Story.Text, "Follow the trail.")
			ctx.eq(frame.Warning.Text, "You will be hunted")
		end
	end)
end

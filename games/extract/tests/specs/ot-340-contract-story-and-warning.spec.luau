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
	local long = string.rep("Follow the lanterns. ", 6) .. "Stay together."
	local cases: { any } = {
		{ story = long, warn = "hunted", hunted = true, expected = long },
		{ story = "Find the trail.", expected = "Find the trail." },
		{},
		{ story = 42, warn = "hunted", hunted = true },
		{ story = "", warn = "unknown" },
		{ story = "Return home.", warn = "other", expected = "Return home." },
	}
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
		minText = function(label, min)
			label.minimum = min
		end,
	}
	for index, case in cases do
		ctx.test(`Contract board held and posted story case {index}`, function()
			local view = {
				active = { { key = "held", state = "active", story = case.story, warn = case.warn } },
				offers = { { key = "posted", state = "offered", story = case.story, warn = case.warn } },
			}
			local built: any = { tabs = {}, list = {}, buttons = {} }
			board.fill(built, ui, view, "freelance", nil, {})
			ctx.eq(
				table.concat(board.controls(view, "freelance"), ","),
				"close,tab:faction,tab:freelance,share:held,abandon:held,accept:posted"
			)
			for _, row in board.rows(view, "freelance") do
				if row.kind ~= "contract" then
					continue
				end
				local frame = built.list["Contract_" .. row.key]
				local bottom = frame.Detail.Position.Y.Offset + frame.Detail.Size.Y.Offset
				local function verify(label: any, expected: string?, color: string)
					if not expected then
						ctx.eq(label, nil)
						return
					end
					ctx.eq(label.Text, expected)
					ctx.eq(label.TextColor3, color)
					ctx.eq(label.TextWrapped, true)
					ctx.eq(label.minimum, board.MinText)
					ctx.check(label.Position.Y.Offset >= bottom, "label overlaps previous line")
					bottom = label.Position.Y.Offset + label.Size.Y.Offset
				end
				ctx.eq(row.story, case.expected)
				ctx.eq(row.warning, if case.hunted then "You will be hunted" else nil)
				verify(frame.Warning, row.warning, ui.Colors.Warn)
				verify(frame.Story, row.story, ui.Colors.Dim)
				if row.story == long then
					ctx.check(frame.Story.Size.Y.Offset >= 5 * 18, "full story fits")
				end
				for _, action in row.actions do
					local button = built.buttons[`{action}:{row.key}`]
					ctx.eq(button.Parent, frame)
					local y = button.Position.Y.Offset
					ctx.check(y >= bottom and button.Size.Y.Offset >= 44, "clear touch target")
					ctx.eq(frame.Size.Y.Offset, y + button.Size.Y.Offset)
					if not row.story and not row.warning then
						ctx.eq(y, 52)
					end
				end
			end
		end)
	end
end

--!strict
-- Gamepad (console) control map and button hints (pure, no Roblox APIs; tested offline).
-- One table says which controller button does what, so the client bindings, the on-screen
-- hints and the docs cannot drift apart. Follows the Roblox console guidelines:
--   * A = select (GuiService selection) and jump, B = back / close, both left to Roblox
--     for the world (no raid action uses A or B).
--   * Start and Select belong to the Roblox menu and are never bound (Reserved).
--   * Every interact prompt uses X (PromptGamepadKey) so the prompt UI and the hints agree.
export type Style = string -- "xbox" | "playstation"
export type Item = { keys: { string }, label: string } -- `keys` are Enum.KeyCode names

local Controls = {}

Controls.Reserved = { ButtonStart = true, ButtonSelect = true }
Controls.PromptGamepadKey = "ButtonX"

-- id -> label, keyboard key (shown only in docs/tutorial), controller keys (first = main).
Controls.Actions = {
	hit = { label = "Hit", key = "E", pad = { "ButtonR2" } },
	run = { label = "Run", key = "LeftShift", pad = { "ButtonL2" } },
	-- L3, not the D-pad or LB: Roblox console UI navigation and the core Avatar Context Menu
	-- both take D-pad Up, so a D-pad flashlight stayed unreliable on Xbox (PR "Xbox panels"),
	-- and LB is now the hold layer for skills (D45), so the flashlight moves to L3 (D58).
	light = { label = "Light", key = "F", pad = { "ButtonL3" } },
	use = { label = "Use", key = "E", pad = { "ButtonX" } }, -- ProximityPrompt (native)
	-- RS click, not the D-pad (OT-151): the owner's Xbox playtest showed D-pad Down and Right
	-- clashing with console UI navigation, the same bug that moved the flashlight to LB.
	drop = { label = "Drop", key = "G", pad = { "ButtonR3" } },
	-- CameraMode owns the binding. The hint only describes it.
	view = { label = "View", key = nil, pad = {}, hintPad = { "DPadDown" } },
	bag = { label = "Bag", key = "B", pad = { "ButtonY" } },
	-- Not a world bind (OT-151): Settings opens from a button in the hub menu (Y) and the raid
	-- bag (Y), and from the gear button. No controller key of its own.
	settings = { label = "Settings", key = nil, pad = {} },
	menu = { label = "Menu", key = nil, pad = { "ButtonY" } }, -- hub only (Y is Bag in raids)
	select = { label = "Select", key = nil, pad = { "ButtonA" } },
	back = { label = "Back", key = nil, pad = { "ButtonB" } },
	tabs = { label = "Tabs", key = nil, pad = { "ButtonL1", "ButtonR1" } },
	-- Drop Select (OT-205, docs/rift_points.md section 4): inside its modal only
	dropIn = { label = "Drop in", key = nil, pad = { "ButtonA" } },
	leave = { label = "Leave squad", key = nil, pad = { "ButtonB" } },
	region = { label = "Region", key = nil, pad = { "ButtonL1", "ButtonR1" } },
	-- Class combat kit (OT-286, D169). Dodge is B in the world: B has no raid world action
	-- (Nav takes it first only while a panel is open). Skills are a hold layer: hold LB, then
	-- A / X / B cast slots 1 to 3 (they go back to normal on release) (D45; the flashlight
	-- moved to L3, D58). Hold RB stays the utility layer (crouch, Vanish, map, Quick Search).
	dodge = { label = "Dodge", key = "C", pad = { "ButtonB" } },
	skills = { label = "Skills", key = nil, pad = { "ButtonL1" } },
}

-- The class kit binds, kept out of RaidActions: they are a layer over the world binds (B is
-- back inside panels; A, X and B only cast while RB is held).
Controls.CombatActions = { "dodge", "skills" }
Controls.CombatHints = { "dodge", "skills" }
-- Skill slots: keyboard keys (D62, controls.md section 2.4) and the face buttons of the
-- hold-LB layer, slot 1 first.
Controls.SkillKeys = { "Q", "R", "Z", "X" }
Controls.SkillPad = { "ButtonA", "ButtonX", "ButtonB", "ButtonY" }

-- Gameplay actions that exist at the same time (must not share a button). None of them is on
-- the D-pad: inside a panel it moves the selection. CameraMode handles View separately.
Controls.RaidActions = { "hit", "run", "light", "use", "drop", "bag" }
Controls.HubActions = { "use", "menu" }

-- Hint stacks (what is drawn on screen while a controller is the input).
Controls.RaidHints = { "hit", "run", "light", "use", "drop", "bag", "view" }
Controls.HubHints = { "use", "menu" }
-- One scheme in every menu: A select, B back / close, LB / RB tabs (only where the panel
-- has tabs), Y opens the hub menu. A menu without tabs never shows the tabs hint.
Controls.ModalHints = { "select", "back" }
Controls.PanelHints = { "select", "back", "tabs" }
-- Drop Select: A drops in (the leader), B leaves the squad, LB / RB switch region.
Controls.DropSelectHints = { "dropIn", "leave", "region" }

local XBOX: { [string]: string } = {
	ButtonA = "A",
	ButtonB = "B",
	ButtonX = "X",
	ButtonY = "Y",
	ButtonL1 = "LB",
	ButtonR1 = "RB",
	ButtonL2 = "LT",
	ButtonR2 = "RT",
	ButtonL3 = "LS",
	ButtonR3 = "RS",
	DPadUp = "D-Pad Up",
	DPadDown = "D-Pad Down",
	DPadLeft = "D-Pad Left",
	DPadRight = "D-Pad Right",
}
local PLAYSTATION: { [string]: string } = {
	ButtonA = "Cross",
	ButtonB = "Circle",
	ButtonX = "Square",
	ButtonY = "Triangle",
	ButtonL1 = "L1",
	ButtonR1 = "R1",
	ButtonL2 = "L2",
	ButtonR2 = "R2",
	ButtonL3 = "L3",
	ButtonR3 = "R3",
	DPadUp = "D-Pad Up",
	DPadDown = "D-Pad Down",
	DPadLeft = "D-Pad Left",
	DPadRight = "D-Pad Right",
}

-- Glyph style from UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonA): a PlayStation
-- pad reports "ButtonCross" (Xbox style for everything else, and for nil). Game scripts can
-- not call UserInputService:GetPlatform() (RobloxScript only), so this is the platform test.
function Controls.styleFromButtonA(name: string?): Style
	if name == "ButtonCross" then
		return "playstation"
	end
	return "xbox"
end

-- Text label for a controller button; the text fallback when no glyph image exists.
function Controls.glyph(keyName: string, style: Style): string
	local map = if style == "playstation" then PLAYSTATION else XBOX
	return map[keyName] or (string.gsub(keyName, "^Button", ""))
end

function Controls.padKeys(id: string): { string }
	local a = Controls.Actions[id]
	return if a then a.pad else {}
end

-- The Enum.KeyCode names to bind for an action (controller buttons only).
function Controls.bindKeys(id: string): { string }
	return table.clone(Controls.padKeys(id))
end

function Controls.hintItems(ids: { string }): { Item }
	local out: { Item } = {}
	for _, id in ids do
		local a = Controls.Actions[id]
		if a then
			table.insert(out, { keys = table.clone(a.hintPad or a.pad), label = a.label })
		end
	end
	return out
end

-- "RT Hit" style text for places that cannot draw images.
function Controls.hintText(item: Item, style: Style): string
	local names = {}
	for _, k in item.keys do
		table.insert(names, Controls.glyph(k, style))
	end
	return table.concat(names, "/") .. " " .. item.label
end

return Controls

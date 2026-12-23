--!strict
-- Input-specific how-to lines for the tutorial and the first-raid tips (pure; tested).
-- Tutorial.Copy and Tutorial.RaidTips (shared/Tutorial.luau) stay input-neutral so they
-- can be polished by copy writers (OT-019); this module only adds ONE extra line under
-- them that says which button to use ("Press X near Vesper."). Gamepad lines use tokens
-- like {use}; the client fills them with the controller's button names or glyph text.
local TutorialHints = {}

-- token -> Enum.KeyCode name
TutorialHints.Tokens = {
	use = "ButtonX",
	select = "ButtonA",
	skip = "ButtonB",
	menu = "ButtonY",
	run = "ButtonL3",
	light = "ButtonL1",
	hit = "ButtonR2",
}

TutorialHints.Steps = {
	welcome = {
		touch = "Tap Next to continue.",
		keyboard = "Click Next to continue.",
		gamepad = "Press {select} to continue.",
	},
	stash = {
		touch = "Tap the prompt on the stash, or the Stash tab.",
		keyboard = "Press E at the stash, or click the Stash tab.",
		gamepad = "Press {use} at the stash, or {menu} for the menu.",
	},
	vesper = {
		touch = "Tap Talk when you are next to Vesper.",
		keyboard = "Press E when you are next to Vesper.",
		gamepad = "Press {use} when you are next to Vesper.",
	},
	deploy_board = {
		touch = "Walk up to any gateway.",
		keyboard = "Walk up to any gateway.",
		gamepad = "Walk up to any gateway.",
	},
	extract_or_lose = {
		touch = "Tap Next to continue.",
		keyboard = "Click Next to continue.",
		gamepad = "Press {select} to continue.",
	},
	deploy = {
		touch = "Walk into a gateway, or tap Join squad.",
		keyboard = "Walk into a gateway, or press E to join.",
		gamepad = "Walk into a gateway, or press {use} to join.",
	},
}

-- Same order as Tutorial.RaidTips.
TutorialHints.RaidTips = {
	{
		touch = "Hold Take on the item's prompt.",
		keyboard = "Hold E on the item's prompt.",
		gamepad = "Hold {use} on the item's prompt.",
	},
	{
		touch = "Hold Run to sprint away.",
		keyboard = "Hold Shift to sprint away.",
		gamepad = "Hold {run} to sprint away.",
	},
	{
		touch = "Stand still in the zone until the number hits 0.",
		keyboard = "Stand still in the zone until the number hits 0.",
		gamepad = "Stand still in the zone until the number hits 0.",
	},
	{
		touch = "Tap Light to switch your flashlight.",
		keyboard = "Press F to switch your flashlight.",
		gamepad = "Press {light} to switch your flashlight.",
	},
}

local function fill(text: string, glyphOf: (string) -> string): string
	local out: string = string.gsub(text, "{(%w+)}", function(token: string)
		local key = TutorialHints.Tokens[token]
		return if key then glyphOf(key) else "{" .. token .. "}"
	end)
	return out
end

-- mode: "touch" | "keyboard" | "gamepad"; glyphOf(KeyCode name) -> text for a button.
function TutorialHints.line(step: string, mode: string, glyphOf: (string) -> string): string?
	local s = TutorialHints.Steps[step]
	local text = s and s[mode]
	return if text then fill(text, glyphOf) else nil
end

function TutorialHints.tipLine(index: number, mode: string, glyphOf: (string) -> string): string?
	local s = TutorialHints.RaidTips[index]
	local text = s and s[mode]
	return if text then fill(text, glyphOf) else nil
end

-- Base copy plus the input line.
function TutorialHints.compose(base: string, line: string?): string
	return if line then base .. "\n" .. line else base
end

-- Button captions for the tutorial card.
function TutorialHints.nextLabel(mode: string, glyphOf: (string) -> string): string
	return if mode == "gamepad" then glyphOf(TutorialHints.Tokens.select) .. "  Next" else "Next"
end

function TutorialHints.skipLabel(mode: string, glyphOf: (string) -> string): string
	return if mode == "gamepad" then glyphOf(TutorialHints.Tokens.skip) .. "  Skip" else "Skip tutorial"
end

return TutorialHints

--!strict
-- Server side of onboarding and settings, used by the hub and every map:
--   * sends the tutorial state (with the world part to point at) and saved settings
--   * TutorialAction: the harmless client events (next, open_stash, skip, restart,
--     raid_tips_seen); kit-granting steps are only fired by server triggers
--   * SaveSettings: sanitized into profile.settings
--   * hub: notices when a player reaches a map gateway during that step
-- The rules (steps, starter kit, defaults) are pure: shared/Tutorial.luau, Settings.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local RemoteArgs = require(Shared:WaitForChild("RemoteArgs"))
local Settings = require(Shared:WaitForChild("Settings"))
local Tutorial = require(Shared:WaitForChild("Tutorial"))

local AntiCheat = require(script.Parent.AntiCheat)
local Analytics = require(script.Parent.Analytics)
local ProfileStore = require(script.Parent.ProfileStore)
local Remotes = require(script.Parent.Remotes)

local SETTINGS_FIELDS: { [string]: RemoteArgs.FieldType } = {
	popups = "string",
	buttonScale = "number",
	hudScale = "number",
	leftHanded = "boolean",
	haptics = "boolean",
	showHints = "boolean",
	brightness = "number",
	subtitles = "boolean", -- OT-158
	colorblindMarkers = "boolean", -- OT-158
}

local Onboarding = {}

-- The tutorial sends new players to this faction's booth (Old Vesper) for the kit.
Onboarding.KitFaction = "horror"
local NEAR_BOARD = 16 -- studs

export type Options = {
	place: string, -- "hub" | "map"
	targets: ((step: string) -> Instance?)?, -- hub: what the guide beam points at
	boards: { BasePart }?, -- hub: the gateways' queue zones (for the deploy_board step)
	onStashChanged: ((Player) -> ())?, -- hub: resend the hub state after the kit
}

local opts: Options = { place = "map" }

function Onboarding.send(player: Player)
	local profile = ProfileStore.get(player)
	if not profile or not profile.tutorial then
		return
	end
	local t = profile.tutorial
	local target = if opts.targets and opts.place == "hub" then opts.targets(t.step) else nil
	Remotes.fire("TutorialState", player, {
		step = t.step,
		skipped = t.skipped,
		raidTips = t.raidTips,
		place = opts.place,
		target = target,
	})
end

-- Applies one tutorial event (server triggers call this directly). Returns true if the
-- tutorial changed.
function Onboarding.event(player: Player, event: string): boolean
	local profile = ProfileStore.get(player)
	if not profile or not profile.tutorial then
		return false
	end
	local changed, granted = Tutorial.handle(profile, event, Config.StashItemCap)
	if granted then
		Remotes.fire("Message", player, "Starter kit added to your stash: crowbar, 2 bandages, battery.")
		ProfileStore.save(player)
		if opts.onStashChanged then
			opts.onStashChanged(player)
		end
	end
	if changed then
		Onboarding.send(player)
		Analytics.log(player, "tutorial_step", Analytics.tutorial(profile, event))
	end
	return changed
end

-- Deploying ends the tour. Called by the hub before the deploy save (same record).
function Onboarding.onDeploy(profile: any)
	if profile.tutorial then
		Tutorial.handle(profile, "deployed", Config.StashItemCap)
	end
end

function Onboarding.start(options: Options)
	opts = options
	ProfileStore.onLoaded(function(player: Player, profile: any)
		Remotes.fire("Settings", player, profile.settings or Settings.default())
		Analytics.log(player, "tutorial_step", Analytics.tutorial(profile, "loaded"))
		Onboarding.send(player)
	end)

	-- Requests from clients validate their arguments first with RemoteArgs
	-- (docs/anticheat.md): a malformed call is dropped and counted as "bad_args".
	local function badArgs(player: Player, remote: string)
		AntiCheat.flag(player, "bad_args", remote)
	end

	Remotes.on("TutorialAction", 0.3, function(player: Player, rawEvent: any)
		local event = RemoteArgs.enum(rawEvent, Tutorial.ClientEvents)
		if not event then
			return badArgs(player, "TutorialAction")
		end
		if opts.place ~= "hub" and event ~= "raid_tips_seen" then
			return -- the tour itself runs in the hub
		end
		Onboarding.event(player, event)
	end)

	Remotes.on("SaveSettings", 0.5, function(player: Player, raw: any)
		local cleaned = RemoteArgs.shallowTable(raw, SETTINGS_FIELDS)
		if not cleaned then
			return badArgs(player, "SaveSettings")
		end
		local profile = ProfileStore.get(player)
		if not profile then
			return
		end
		profile.settings = Settings.sanitize(cleaned) -- only known fields, clamped
		Remotes.fire("Settings", player, profile.settings)
	end)

	local boards = opts.boards
	if opts.place == "hub" and boards then
		task.spawn(function()
			while true do
				task.wait(1)
				for _, player in Players:GetPlayers() do
					local profile = ProfileStore.get(player)
					local character = player.Character
					local root = character and character:FindFirstChild("HumanoidRootPart")
					if profile and profile.tutorial and profile.tutorial.step == "deploy_board" and root then
						local pos = (root :: BasePart).Position
						for _, board in boards do
							if (board.Position - pos).Magnitude <= NEAR_BOARD then
								Onboarding.event(player, "near_deploy")
								break
							end
						end
					end
				end
			end
		end)
	end
end

return Onboarding

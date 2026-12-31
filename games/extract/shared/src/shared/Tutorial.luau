--!strict
-- New-player onboarding (pure, no Roblox APIs; tested offline).
-- The hub tutorial is a short step machine saved in the profile as `tutorial`:
--   welcome -> stash -> vesper -> deploy_board -> extract_or_lose -> deploy -> done
-- Each step finishes on one event. Events that change the profile (the starter kit) are
-- only accepted from the server; a client can only send the harmless ones (ClientEvents).
-- Skippable at any time, resumable (the step is saved), and restartable from settings.
-- The starter kit is granted once per profile: the flag and the items live in the same
-- record, so any save holds both or neither (no dupes from rejoining or repeating).

-- OT-525 (spec 08 section 11, D268, D269, D357, D117): `completed` is set by the first
-- completed tutorial run; `replayDay` is the last UTC day a replay reward was given (-1 none).
export type State = {
	step: string,
	skipped: boolean,
	starterKit: boolean,
	raidTips: boolean,
	completed: boolean,
	replayDay: number,
}

local Tutorial = {}

Tutorial.Steps = { "welcome", "stash", "vesper", "deploy_board", "extract_or_lose", "deploy", "done" }

-- The event that finishes each step.
Tutorial.Completes = {
	welcome = "next",
	stash = "open_stash",
	vesper = "talk_vesper",
	deploy_board = "near_deploy",
	extract_or_lose = "next",
	deploy = "deployed",
}

-- Events a client may send. Everything else (talk_vesper, near_deploy, deployed) comes
-- from server-side triggers only.
Tutorial.ClientEvents = { next = true, open_stash = true, skip = true, restart = true, raid_tips_seen = true }

-- Given by Old Vesper (or on skip). Item ids must exist in ItemDb (tested).
Tutorial.StarterKit = { crowbar = 1, bandage = 2, battery = 1 }

-- Short 13+ friendly copy. `button` = the step has a Next button (info-only steps).
Tutorial.Copy = {
	welcome = {
		title = "First raid? Start here",
		body = "Loot the dark and make it back. This quick tour gets you ready.",
		button = true,
	},
	stash = {
		title = "Open your stash",
		body = "Follow the light to your stash. Open it to choose what to carry into a raid.",
	},
	vesper = {
		title = "Talk to Old Vesper",
		body = "Talk to Old Vesper at the horror booth for a crowbar, 2 bandages, and a battery.",
	},
	deploy_board = {
		title = "Find the gateways",
		body = "Walk up to the gateways. Each one shows the map your squad will enter.",
	},
	extract_or_lose = {
		title = "Make it out with loot",
		body = "Loot only counts if you extract. If the boss takes you down, you lose what you carried.",
		button = true,
	},
	deploy = {
		title = "Join a squad",
		body = "Walk into a gateway, or select Join squad there, when you're ready to raid.",
	},
}

-- Shown once on the first raid (any map).
Tutorial.RaidTips = {
	{ title = "Search for loot", body = "Hold the prompt to pick up loot. Rare items take longer to grab." },
	{ title = "Break line of sight", body = "Red text means the boss is chasing you. Run out of sight and hide." },
	{ title = "Stay in the zone", body = "Stay in the extract zone until the countdown ends to keep your loot." },
	{ title = "Light and noise", body = "Your flashlight drains its battery. Running makes noise." },
}

-- OT-525: a completed replay gives this small fixed bundle of common materials from the
-- tutorial's genre corners (western, and two that drop in every genre), once per UTC day
-- (D357, proposed 3 units; the amount is a lead default for the economy simulation).
-- Item ids must exist in ItemDb as common items (tested). Never Credits, XP, FP, rare or
-- legendary items.
Tutorial.ReplayReward = table.freeze({ scrap_metal = 1, cloth = 1, lumber = 1 })
Tutorial.DaySeconds = 86400

function Tutorial.default(): State
	return {
		step = "welcome",
		skipped = false,
		starterKit = false,
		raidTips = false,
		completed = false,
		replayDay = -1,
	}
end

function Tutorial.index(step: string): number?
	return table.find(Tutorial.Steps, step)
end

-- `raw` is the stored `tutorial` table (nil on new or pre-v3 profiles). `record` is the
-- whole stored profile: a pre-v3 player who already raided is not sent through the tour.
function Tutorial.sanitize(raw: any, record: any): State
	local s = Tutorial.default()
	if type(raw) == "table" then
		if type(raw.step) == "string" and Tutorial.index(raw.step) then
			s.step = raw.step
		end
		s.skipped = raw.skipped == true
		s.starterKit = raw.starterKit == true
		s.raidTips = raw.raidTips == true
		s.completed = raw.completed == true
		local day = raw.replayDay
		if type(day) == "number" and day == day and day >= 0 and day < math.huge and day == math.floor(day) then
			s.replayDay = day
		end
		return s
	end
	local stats = if type(record) == "table" and type(record.stats) == "table" then record.stats else nil
	if stats and type(stats.raids) == "number" and stats.raids > 0 then
		s.step = "done"
		s.raidTips = true
	end
	return s
end

-- Adds the starter kit to profile.stash once. Returns true when it was granted now.
function Tutorial.grantStarterKit(profile: any, cap: number): boolean
	local t: State = profile.tutorial
	if t.starterKit then
		return false
	end
	t.starterKit = true
	for id, n in Tutorial.StarterKit do
		profile.stash[id] = math.min(cap, (profile.stash[id] or 0) + n)
	end
	return true
end

-- Applies one event to profile.tutorial. Returns (changed, kitGranted).
function Tutorial.handle(profile: any, event: string, cap: number): (boolean, boolean)
	local t: State = profile.tutorial
	if event == "raid_tips_seen" then
		local changed = not t.raidTips
		t.raidTips = true
		return changed, false
	elseif event == "restart" then
		local changed = t.step ~= "welcome"
		t.step = "welcome"
		t.skipped = false
		return changed, false
	elseif t.step == "done" then
		return false, false
	elseif event == "skip" then
		t.step = "done"
		t.skipped = true
		-- nobody misses the free kit by skipping
		return true, Tutorial.grantStarterKit(profile, cap)
	elseif event == "deployed" then
		-- deploying ends the tour wherever it was
		t.step = "done"
		return true, false
	elseif Tutorial.Completes[t.step] == event then
		local granted = t.step == "vesper" and Tutorial.grantStarterKit(profile, cap)
		t.step = Tutorial.Steps[(Tutorial.index(t.step) :: number) + 1]
		return true, granted
	end
	return false, false
end

-- The UTC day number for a time in seconds (day 0 is 1970-01-01).
function Tutorial.utcDay(now: number): number
	return math.floor(now / Tutorial.DaySeconds)
end

export type Finish = { kind: string, items: { [string]: number } }

-- What finishing a tutorial run gives, without changing anything (OT-525):
--   "unfinished"     the run was not completed: nothing.
--   "first"          the first completed run: its current rewards stay as they are (found
--                    loot and the Camp Kit, D117, granted by the raid); nothing extra here.
--   "replay"         a completed replay on a UTC day with no replay reward yet: the bundle.
--   "already_today"  a second completed replay on the same UTC day: nothing.
-- A skip is not a run: skipping gives the starter kit only, once (handle "skip"), and no
-- tutorial loot (D269).
function Tutorial.finishReward(t: State, finished: boolean, now: number): Finish
	if not finished then
		return { kind = "unfinished", items = {} }
	end
	if not t.completed then
		return { kind = "first", items = {} }
	end
	if t.replayDay == Tutorial.utcDay(now) then
		return { kind = "already_today", items = {} }
	end
	return { kind = "replay", items = table.clone(Tutorial.ReplayReward) }
end

-- Applies a finished run to profile.tutorial and profile.stash (like grantStarterKit: the
-- flag and the items change in the same record, so one save holds both or neither).
-- Returns the Finish that was applied.
function Tutorial.finish(profile: any, finished: boolean, now: number, cap: number): Finish
	local t: State = profile.tutorial
	local result = Tutorial.finishReward(t, finished, now)
	if result.kind == "first" then
		t.completed = true
	elseif result.kind == "replay" then
		t.replayDay = Tutorial.utcDay(now)
		for id, n in result.items do
			profile.stash[id] = math.min(cap, (profile.stash[id] or 0) + n)
		end
	end
	return result
end

return Tutorial

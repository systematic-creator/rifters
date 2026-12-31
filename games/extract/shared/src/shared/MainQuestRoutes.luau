--!strict
-- Multi-route main questline rules for Rifters (spec 08 section 5, D216, D217, D353).
-- Pure: no Roblox services, no requires and no side effects, so offline tests drive it.
-- Nothing requires it yet; a later caller wires it to the board and the profile save.
--
-- Each new main line has a shared opening capture step, a choice of three routes
-- (fight, stealth, scavenge) of two steps each, and a shared carry-out finale.
-- The player chooses a route after the opening step. The choice can be changed
-- until the first route step is done; progress on an abandoned route is dropped.
-- Any route opens the same next region when its finale is claimed (D217), and
-- the finale reward varies by route. Finale rewards are tunable [sim]: they
-- stay inside the contract caps in Config.Quests (600 Credits, 120 FP and
-- 3 item stacks per contract) and are checked by finaleRewardWithinCaps.
local MainQuestRoutes = {}

MainQuestRoutes.Routes = table.freeze({ "fight", "stealth", "scavenge" })

-- Contract caps mirrored from Config.Quests (a later caller checks the live config too).
MainQuestRoutes.Caps = table.freeze({ coins = 600, cp = 120, items = 3, itemCount = 20 })

export type Line = {
	id: string,
	name: string,
	map: string,
	fromRegion: string,
	opensRegion: string,
	mainMaterial: string,
	keepsake: string,
}

export type Reward = { coins: number?, cp: number?, items: { { id: string, count: number } }? }

export type FinaleReward = {
	coins: number,
	items: { { id: string, count: number } },
	keepsake: string,
	tunable: boolean,
}

export type Progress = {
	line: string,
	openingDone: boolean,
	route: string?,
	routeStepsDone: { number },
	routeProgress: number,
	finaleDone: boolean,
}

-- The two new main lines. Existing line ids stay unchanged; these are new.
MainQuestRoutes.Lines = table.freeze({
	lanterns_rest_main = table.freeze({
		id = "lanterns_rest_main",
		name = "Lantern's Rest",
		map = "slasher_town",
		fromRegion = "slasher_town",
		opensRegion = "forest_cabin",
		mainMaterial = "lumber",
		keepsake = "music_box",
	}),
	rust_lands_main = table.freeze({
		id = "rust_lands_main",
		name = "Rust Lands",
		map = "dust_creek",
		fromRegion = "dust_creek",
		opensRegion = "rust_junction",
		mainMaterial = "scrap_metal",
		keepsake = "coyote_charm",
	}),
}) :: { [string]: Line }

-- Route finale rewards (spec 08 section 5 proposals, tunable [sim], before the
-- genre multiplier). Fight pays the most Credits, stealth pays the region's
-- main material with a Rare item, and scavenge pays the most main material
-- with two Common to Uncommon items. The keepsake is the line's existing
-- once-per-profile keepsake, the same on every route.
local function finaleItems(line: Line, route: string): { { id: string, count: number } }
	if route == "fight" then
		local bonus = if line.id == "lanterns_rest_main" then "porcelain_doll" else "trail_badge"
		return { { id = "scrap_metal", count = 10 }, { id = bonus, count = 1 } }
	elseif route == "stealth" then
		local rare = if line.id == "lanterns_rest_main" then "antique_locket" else "engraved_spurs"
		return { { id = line.mainMaterial, count = 12 }, { id = rare, count = 1 } }
	else
		local first = if line.id == "lanterns_rest_main" then "carnival_ticket_stub" else "weathered_horseshoe"
		local second = if line.id == "lanterns_rest_main" then "faded_playbill" else "saloon_token"
		return { { id = line.mainMaterial, count = 15 }, { id = first, count = 1 }, { id = second, count = 1 } }
	end
end

local FINALE_COINS: { [string]: number } = { fight = 250, stealth = 200, scavenge = 150 }

function MainQuestRoutes.isRoute(route: any): boolean
	return type(route) == "string" and table.find(MainQuestRoutes.Routes, route) ~= nil
end

function MainQuestRoutes.line(lineId: any): Line?
	if type(lineId) ~= "string" then
		return nil
	end
	return MainQuestRoutes.Lines[lineId]
end

-- The finale reward for a line and route, as a fresh table, or nil when the
-- line or route is unknown. `tunable` marks the amounts as proposals [sim].
function MainQuestRoutes.finaleReward(lineId: any, route: any): FinaleReward?
	local line = MainQuestRoutes.line(lineId)
	if line == nil or not MainQuestRoutes.isRoute(route) then
		return nil
	end
	return {
		coins = FINALE_COINS[route :: string],
		items = finaleItems(line, route :: string),
		keepsake = line.keepsake,
		tunable = true,
	}
end

-- Is a reward inside the contract caps (coins, FP, item stacks and stack size)?
function MainQuestRoutes.withinCaps(reward: any): boolean
	if type(reward) ~= "table" then
		return false
	end
	local caps = MainQuestRoutes.Caps
	local coins = reward.coins or 0
	local cp = reward.cp or 0
	if type(coins) ~= "number" or coins < 0 or coins > caps.coins then
		return false
	end
	if type(cp) ~= "number" or cp < 0 or cp > caps.cp then
		return false
	end
	local items = reward.items or {}
	if type(items) ~= "table" or #items > caps.items then
		return false
	end
	for _, item in items do
		if type(item) ~= "table" or type(item.id) ~= "string" or item.id == "" then
			return false
		end
		if type(item.count) ~= "number" or item.count < 1 or item.count > caps.itemCount or item.count % 1 ~= 0 then
			return false
		end
	end
	return true
end

function MainQuestRoutes.finaleRewardWithinCaps(lineId: any, route: any): boolean
	local reward = MainQuestRoutes.finaleReward(lineId, route)
	return reward ~= nil and MainQuestRoutes.withinCaps(reward)
end

-- Progress state -------------------------------------------------------------------

local function cleanProgress(state: any): Progress
	local out: Progress = {
		line = "",
		openingDone = false,
		route = nil,
		routeStepsDone = {},
		routeProgress = 0,
		finaleDone = false,
	}
	if type(state) ~= "table" then
		return out
	end
	out.line = if type(state.line) == "string" then state.line else ""
	out.openingDone = state.openingDone == true
	out.route = if MainQuestRoutes.isRoute(state.route) then state.route else nil
	if type(state.routeStepsDone) == "table" then
		for _, step in state.routeStepsDone do
			if (step == 1 or step == 2) and not table.find(out.routeStepsDone, step) then
				table.insert(out.routeStepsDone, step)
			end
		end
		table.sort(out.routeStepsDone)
	end
	out.routeProgress = if type(state.routeProgress) == "number" and state.routeProgress > 0
		then math.floor(state.routeProgress)
		else 0
	out.finaleDone = state.finaleDone == true
	return out
end

function MainQuestRoutes.newProgress(lineId: string): Progress
	return {
		line = lineId,
		openingDone = false,
		route = nil,
		routeStepsDone = {},
		routeProgress = 0,
		finaleDone = false,
	}
end

-- Marks the shared opening step done. Returns a fresh progress table.
function MainQuestRoutes.completeOpening(state: Progress): Progress
	local out = cleanProgress(state)
	out.openingDone = true
	return out
end

-- Can the player choose or change a route now? Only after the opening step,
-- before the finale, and (for a change) until the first route step is done.
function MainQuestRoutes.canChooseRoute(state: any): boolean
	local s = cleanProgress(state)
	return s.openingDone and not s.finaleDone and #s.routeStepsDone == 0
end

-- Chooses a route, or changes it while no route step is done yet. Changing to
-- a different route drops the abandoned route and any partial progress on it.
-- Returns ok, a reason when refused, and the new progress (input unchanged).
function MainQuestRoutes.chooseRoute(state: any, route: any): (boolean, string?, Progress)
	local out = cleanProgress(state)
	if not MainQuestRoutes.isRoute(route) then
		return false, "unknown_route", out
	end
	if not out.openingDone then
		return false, "opening_not_done", out
	end
	if out.finaleDone then
		return false, "finale_done", out
	end
	if out.route == route then
		return true, nil, out
	end
	if #out.routeStepsDone > 0 then
		return false, "route_locked", out
	end
	out.route = route
	out.routeStepsDone = {}
	out.routeProgress = 0
	return true, nil, out
end

-- Abandons the chosen route, dropping its progress. The player may then choose
-- another route. Once any route step is done or the finale is done, abandoning
-- is refused and the existing progress is preserved, so the route cannot be
-- swapped by abandoning and choosing again.
function MainQuestRoutes.abandonRoute(state: any): Progress
	local out = cleanProgress(state)
	if #out.routeStepsDone > 0 or out.finaleDone then
		return out
	end
	out.route = nil
	out.routeStepsDone = {}
	out.routeProgress = 0
	return out
end

-- Records partial progress toward the next route step (for example a count
-- earned in a raid). Dropped when the route is abandoned or changed. Progress
-- is recorded only while the opening is done, a route is active and a route
-- step remains; otherwise the existing progress is left unchanged.
function MainQuestRoutes.recordRouteProgress(state: any, amount: any): Progress
	local out = cleanProgress(state)
	if not out.openingDone or out.route == nil or out.finaleDone or #out.routeStepsDone >= 2 then
		return out
	end
	if type(amount) == "number" and amount > 0 then
		out.routeProgress += math.floor(amount)
	end
	return out
end

-- Marks one route step done (1, then 2, in order). Returns ok, reason, progress.
function MainQuestRoutes.completeRouteStep(state: any, step: any): (boolean, string?, Progress)
	local out = cleanProgress(state)
	if out.route == nil then
		return false, "no_route", out
	end
	if step ~= 1 and step ~= 2 then
		return false, "unknown_step", out
	end
	if table.find(out.routeStepsDone, step) then
		return true, nil, out
	end
	local expected = #out.routeStepsDone + 1
	if step ~= expected then
		return false, "out_of_order", out
	end
	table.insert(out.routeStepsDone, step)
	table.sort(out.routeStepsDone)
	out.routeProgress = 0
	return true, nil, out
end

function MainQuestRoutes.isReadyForFinale(state: any): boolean
	local s = cleanProgress(state)
	return s.openingDone and s.route ~= nil and #s.routeStepsDone == 2 and not s.finaleDone
end

-- Marks the shared finale done. The region opens only when the finale reward
-- is claimed (D217); this records the step, not the claim.
function MainQuestRoutes.completeFinale(state: any): (boolean, string?, Progress)
	local out = cleanProgress(state)
	if not MainQuestRoutes.isReadyForFinale(out) then
		return false, "not_ready_for_finale", out
	end
	out.finaleDone = true
	return true, nil, out
end

-- The next stage for a progress table: "opening", "choose_route", "route",
-- "finale" or "done".
function MainQuestRoutes.nextStage(state: any): string
	local s = cleanProgress(state)
	if s.finaleDone then
		return "done"
	end
	if not s.openingDone then
		return "opening"
	end
	if s.route == nil then
		return "choose_route"
	end
	if #s.routeStepsDone < 2 then
		return "route"
	end
	return "finale"
end

-- Data helpers -----------------------------------------------------------------------

-- The contracts of one line, in pool order.
function MainQuestRoutes.contractsForLine(contracts: { any }, lineId: string): { any }
	local out: { any } = {}
	for _, contract in contracts do
		if type(contract) == "table" and contract.line == lineId then
			table.insert(out, contract)
		end
	end
	return out
end

function MainQuestRoutes.openingStep(contracts: { any }, lineId: string): any
	for _, contract in contracts do
		if type(contract) == "table" and contract.line == lineId and contract.step == 1 and contract.route == nil then
			return contract
		end
	end
	return nil
end

-- The two steps of one route of a line, in step order.
function MainQuestRoutes.routeSteps(contracts: { any }, lineId: string, route: string): { any }
	local out: { any } = {}
	for _, contract in contracts do
		if
			type(contract) == "table"
			and contract.line == lineId
			and contract.route == route
			and contract.finale ~= true
			and (contract.step == 2 or contract.step == 3)
		then
			table.insert(out, contract)
		end
	end
	table.sort(out, function(a: any, b: any): boolean
		return a.step < b.step
	end)
	return out
end

-- The shared finale contract for a line and route (same objective on every
-- route; only the reward varies).
function MainQuestRoutes.finaleStep(contracts: { any }, lineId: string, route: string): any
	for _, contract in contracts do
		if
			type(contract) == "table"
			and contract.line == lineId
			and contract.route == route
			and contract.finale == true
		then
			return contract
		end
	end
	return nil
end

-- Checks the pool shape for the new main lines. Returns true, or false and the
-- problems. This checks structure only; Quests.validate checks each contract.
function MainQuestRoutes.validateLines(contracts: { any }): (boolean, { string })
	local problems: { string } = {}
	local function bad(message: string)
		table.insert(problems, message)
	end
	if type(contracts) ~= "table" then
		return false, { "contracts is not a table" }
	end
	local seen: { [string]: boolean } = {}
	for _, contract in contracts do
		if type(contract) ~= "table" then
			bad("a contract is not a table")
			continue
		end
		local id = tostring(contract.id)
		if seen[id] then
			bad(`duplicate contract id {id}`)
		end
		seen[id] = true
		if contract.timeStage ~= nil then
			bad(`{id}: a main step requires no time stage`)
		end
		if contract.rank ~= nil and contract.rank ~= 1 then
			bad(`{id}: a main step is not rank-gated beyond rank 1`)
		end
		if contract.tier ~= "line" then
			bad(`{id}: a main step is a line step`)
		end
	end
	for lineId, line in MainQuestRoutes.Lines do
		local opening = MainQuestRoutes.openingStep(contracts, lineId)
		if opening == nil then
			bad(`{lineId}: missing opening step`)
		elseif opening.kind ~= "capture" then
			bad(`{lineId}: the opening step is a capture step`)
		end
		for _, route in MainQuestRoutes.Routes do
			local steps = MainQuestRoutes.routeSteps(contracts, lineId, route)
			if #steps ~= 2 then
				bad(`{lineId}: route {route} has {#steps} steps, needs 2`)
			end
			local finale = MainQuestRoutes.finaleStep(contracts, lineId, route)
			if finale == nil then
				bad(`{lineId}: route {route} has no finale`)
			else
				if finale.kind ~= "capture" or finale.variant ~= "carry_item" then
					bad(`{lineId}: route {route} finale is a carry-out capture`)
				end
				if finale.keepsake ~= line.keepsake then
					bad(`{lineId}: route {route} finale keepsake differs`)
				end
				if not MainQuestRoutes.withinCaps(finale.reward) then
					bad(`{lineId}: route {route} finale reward is outside the caps`)
				end
			end
		end
	end
	return #problems == 0, problems
end

return table.freeze(MainQuestRoutes)

--!strict
-- The Hub Blacksmith on the server (OT-289; D169, D174). HubBlacksmith (the hub place) builds the
-- station, makes the `ReplicatedStorage.Blacksmith` remotes and passes requests here. Every
-- request is checked before anything changes: the hub only (no raid in progress), a Rifter
-- standing at the station, a well-formed request (an action, a uid the profile owns, a slot, a
-- rarity or an affix index: never a value, cost or stat), the rules (BlacksmithRules) and the
-- cost. Only then it charges Credits and components, changes `ownedGear` and saves once. A
-- rejected request charges and saves nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BlacksmithRules = require(Shared:WaitForChild("BlacksmithRules"))
local Config = require(Shared:WaitForChild("Config"))
local GearAffixes = require(Shared:WaitForChild("GearAffixes"))
local GearSlots = require(Shared:WaitForChild("GearSlots"))
local SkillLevels = require(Shared:WaitForChild("SkillLevels"))
local Stash = require(Shared:WaitForChild("Stash"))

local Blacksmith = {}

Blacksmith.RateLimit = 0.25 -- seconds between requests per player
Blacksmith.MaxIdLen = 24

export type Request = { action: string, uid: string?, slot: string?, rarity: string?, index: number? }
export type Context = { near: boolean, seed: number }
export type Deps = {
	getProfile: (Player) -> any,
	save: (Player) -> (),
	refresh: (Player) -> (),
	near: (Player) -> boolean,
	send: (Player, any) -> (),
	message: (Player, string) -> (),
	now: () -> number,
	seed: () -> number,
}

local function shortId(v: any): string?
	if type(v) ~= "string" or #v < 1 or #v > Blacksmith.MaxIdLen or string.find(v, "[^%w_]") then
		return nil
	end
	return v
end

-- Parses a client request (action, a, b): never trusts a value, only ids and an index. Returns
-- nil for anything malformed.
function Blacksmith.parse(action: any, a: any, b: any, extra: any?): Request?
	if extra ~= nil or type(action) ~= "string" or not BlacksmithRules.Actions[action] then
		return nil
	end
	if action == "craft" then
		local slot, rarity = shortId(a), shortId(b)
		if not slot or not GearSlots.isSlot(slot) or not rarity or not BlacksmithRules.ValueBase[rarity] then
			return nil
		end
		return { action = action, slot = slot, rarity = rarity } :: Request
	end
	if type(a) ~= "string" or not Stash.isUid(a) then
		return nil
	end
	if action == "reroll" then
		if type(b) ~= "number" or b ~= math.floor(b) or b < 1 or b > 4 then
			return nil
		end
		return { action = action, uid = a, index = b } :: Request
	end
	if b ~= nil then
		return nil
	end
	return { action = action, uid = a } :: Request
end

local function find(profile: any, uid: string): (number?, any)
	for i, g in profile.ownedGear do
		if g.uid == uid then
			return i, g
		end
	end
	return nil, nil
end

local function skillsOf(profile: any): { [string]: number }
	return if type(profile.skills) == "table" then profile.skills else {}
end

-- Applies one parsed request to a profile: (true, message) after charging and changing it, or
-- (false, reason) with the profile untouched.
function Blacksmith.apply(profile: any, req: Request, ctx: Context): (boolean, string)
	if type(profile) ~= "table" or type(profile.ownedGear) ~= "table" then
		return false, "Your profile is still loading."
	elseif profile.raid ~= nil then
		return false, "Finish your raid first."
	elseif not ctx.near then
		return false, "Walk up to the Blacksmith first."
	end
	local stash = if type(profile.stash) == "table" then profile.stash else {}
	local coins = if type(profile.coins) == "number" then profile.coins else 0
	local skills = skillsOf(profile)
	local smithing = skills.smithing or 0
	local level = Stash.level(profile.xp or 0)

	local function pay(cost: BlacksmithRules.Cost): string?
		if not BlacksmithRules.affordable(cost, coins, stash) then
			return if coins < cost.coins then "Not enough Credits." else "Not enough components."
		end
		if next(cost.items) ~= nil and not Stash.remove(stash, cost.items) then
			return "Not enough components."
		end
		profile.coins = coins - cost.coins
		return nil
	end

	if req.action == "craft" then
		if #profile.ownedGear >= Stash.MaxGear then
			return false, "Your gear rack is full. Salvage something first."
		end
		local piece, costOrReason =
			BlacksmithRules.craft(req.slot :: string, req.rarity :: string, level, smithing, ctx.seed, "")
		if not piece then
			return false, costOrReason :: string
		end
		local why = pay(costOrReason :: BlacksmithRules.Cost)
		if why then
			return false, why
		end
		-- the uid is issued only once the craft is paid for, so a rejection changes nothing
		piece.uid = Stash.newUid(profile)
		table.insert(profile.ownedGear, piece)
		return true, `Forged: {GearSlots.displayName(piece)}.`
	end

	local index, piece = find(profile, req.uid :: string)
	if not index or not piece then
		return false, "That piece isn't in your gear."
	end
	if req.action == "salvage" then
		if type(profile.equipped) == "table" and profile.equipped[piece.slot] == piece.uid then
			return false, "Unequip it before you salvage it."
		end
		local gives = BlacksmithRules.salvageYield(piece, SkillLevels.salvageBonus(skills.salvaging or 0))
		table.remove(profile.ownedGear, index)
		Stash.add(stash, gives, Config.StashItemCap)
		profile.stash = stash
		return true, `Salvaged {GearSlots.displayName(piece)}.`
	end
	local changed, costOrReason
	if req.action == "upgrade" then
		changed, costOrReason = BlacksmithRules.upgrade(piece, level, smithing)
	else
		changed, costOrReason = BlacksmithRules.reroll(piece, req.index :: number, smithing, GearAffixes.rng(ctx.seed))
	end
	if not changed then
		return false, costOrReason :: string
	end
	local why = pay(costOrReason :: BlacksmithRules.Cost)
	if why then
		return false, why
	end
	profile.ownedGear[index] = changed
	return true, if req.action == "upgrade" then `Now {GearSlots.displayName(changed)}.` else "Affix rerolled."
end

-- The panel's view of a profile.
function Blacksmith.view(profile: any): any
	if type(profile) ~= "table" then
		return nil
	end
	return BlacksmithRules.view(
		profile.ownedGear or {},
		profile.equipped or {},
		profile.coins or 0,
		profile.stash or {},
		Stash.level(profile.xp or 0),
		skillsOf(profile)
	)
end

-- Live wiring ---------------------------------------------------------------------------------

local deps: Deps? = nil
local lastAt: { [Player]: number } = {}

function Blacksmith.start(d: Deps)
	deps = d
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		lastAt[player] = nil
	end)
end

-- Sends the panel state (and opens the panel when `open`).
function Blacksmith.open(player: Player, open: boolean?)
	local d = deps
	if not d then
		return
	end
	local v = Blacksmith.view(d.getProfile(player))
	if v then
		v.open = open == true
		d.send(player, v)
	end
end

-- One client request (the remote's arguments). Rate limited; malformed calls are dropped.
function Blacksmith.onRequest(player: Player, ...: any)
	local d = deps
	if not d then
		return
	end
	local now = d.now()
	if now - (lastAt[player] or -math.huge) < Blacksmith.RateLimit then
		return
	end
	lastAt[player] = now
	local req = Blacksmith.parse(...)
	if not req then
		return
	end
	local profile = d.getProfile(player)
	local ok, text = Blacksmith.apply(profile, req, { near = d.near(player), seed = d.seed() })
	if ok then
		d.save(player)
		d.refresh(player)
	end
	d.message(player, text)
	Blacksmith.open(player, false)
end

return Blacksmith

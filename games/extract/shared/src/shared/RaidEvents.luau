--!strict
-- OT-401: pure raid-start rules. The server owns site checks, spawn caps and loot removal.
local RaidEvents = {}
export type Event = "blood_moon" | "rift_surge"

local BloodMoon = table.freeze({
	chance = 0.075,
	stages = table.freeze({ "dusk", "night" }),
	spawnFactor = 0.67,
	lootChanceFactor = 0.67,
	lureFactor = 0.8,
	genreTarget = 0.38,
})
local RiftSurge = table.freeze({
	chance = 0.015,
	pulses = 4,
	pulseSeconds = 90,
	startMinute = table.freeze({ 3, 5 }),
	perPulse = table.freeze({ 3, 5 }),
	leash = 30,
	lifeSeconds = 120,
})
RaidEvents.BloodMoon = BloodMoon
RaidEvents.RiftSurge = RiftSurge

-- Mix the TimeOfDay seed locally. Products stay below 2^53 for exact integer arithmetic.
local function unit(seed: number, salt: number): number
	local x = bit32.bxor(seed, salt)
	for _ = 1, 2 do
		x = bit32.bxor(x, bit32.rshift(x, 16)) * 0x1F123B % 2 ^ 32
	end
	return bit32.bxor(x, bit32.rshift(x, 16)) / 2 ^ 32
end

local function moonStage(stage: string?): boolean
	return stage ~= nil and table.find(BloodMoon.stages, stage) ~= nil
end

function RaidEvents.roll(seed: number, mapEntry: { genre: string?, events: boolean? }, stage: string): Event?
	local genre = mapEntry.genre
	if not genre or genre == "" or mapEntry.events == false then
		return nil
	end
	local draw = unit(seed, 0x5EED0E7E)
	if genre == "horror" or moonStage(stage) then
		if draw < BloodMoon.chance then
			return "blood_moon"
		end
		-- Rescale the remaining interval so Surge keeps its conditional chance.
		draw = (draw - BloodMoon.chance) / (1 - BloodMoon.chance)
	end
	if draw < RiftSurge.chance then
		return "rift_surge"
	end
	return nil
end

function RaidEvents.active(event: Event?, genre: string, cyclePhase: string?): boolean
	return event == "blood_moon" and (genre ~= "horror" or moonStage(cyclePhase))
end

-- Only named standard mobs in quests 7.4 can cross, never universal mobs or bosses.
local rust = { "thornling", "gremlin", "hollowed", "clockwork_chick" }
local visitors: { [string]: { string } } = {
	horror = { "dust_coyote", "prospector_husk", "clockwork_chick", "jelly_heckler" },
	western = rust,
	postapoc = rust,
	cartoon = { "dust_coyote", "gremlin", "glimmer" },
	fantasy = { "dust_coyote", "prospector_husk", "thornling", "glimmer" },
}
function RaidEvents.visitors(mapGenre: string): { string }
	return table.clone(visitors[mapGenre] or {})
end

-- Pulse times are elapsed seconds from raid start.
function RaidEvents.surgePlan(seed: number): { startMinute: number, pulseTimes: { number } }
	local bounds = RiftSurge.startMinute
	local minute = bounds[1] + math.floor(unit(seed, 0x53555247) * (bounds[2] - bounds[1] + 1))
	local times = {}
	for i = 1, RiftSurge.pulses do
		times[i] = minute * 60 + (i - 1) * RiftSurge.pulseSeconds
	end
	return { startMinute = minute, pulseTimes = times }
end

local banners: { [string]: string } = {
	western = "Harvest Moon rising",
	postapoc = "Harvest Moon rising",
	cartoon = "Jelly Moon rising",
	fantasy = "Crimson Eclipse",
}
function RaidEvents.banner(event: Event?, genre: string): string?
	if event == "rift_surge" then
		return "Rift Surge: something crossed over"
	end
	if event == "blood_moon" then
		return banners[genre] or "Blood Moon rising"
	end
	return nil
end
return RaidEvents

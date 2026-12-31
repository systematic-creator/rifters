--!strict
-- Server side of the post-extraction readout (spec 09 section 3, D208, D360). After a
-- successful extraction the map server writes a compact, bounded `lastExtract` snapshot into
-- the player's profile table, the same table the extraction payout goes into, so the next
-- profile save stores both together. The snapshot is built and stamped here on the server
-- (`writtenAt` is the server's clock); teleport or client payloads are refused by
-- ExtractionReadout and never reach the profile. A failed raid never overwrites the last
-- extraction's snapshot. The hub reads it with getLastExtract and dismisses it with
-- markViewed (saved on the next normal profile save).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ExtractionReadout = require(Shared:WaitForChild("ExtractionReadout"))

local ExtractionReadoutService = {}

-- The only raid result that writes a snapshot (RaidManager's `RaidResult.result`).
ExtractionReadoutService.ExtractedResult = "extracted"

local function serverNow(now: number?): number
	if type(now) == "number" and now == now and now > 0 and now < math.huge then
		return math.floor(now)
	end
	return os.time()
end

-- Write the snapshot for a successful extraction. `payload` carries the server's raid
-- results: `result` ("extracted"), `raidId`, `xpBySource`, `loot`, `quests`, `fpGains`,
-- `skillGains` and `codexUnlocks` (the shapes ExtractionReadout.build reads). Returns true
-- when the profile now holds the new, unviewed snapshot; otherwise false and why, with the
-- profile unchanged ("not_extracted" for a failed raid, or ExtractionReadout's reason).
function ExtractionReadoutService.recordExtraction(profile: any, payload: any, now: number?): (boolean, string?)
	if type(profile) ~= "table" then
		return false, "no_profile"
	end
	if type(payload) ~= "table" then
		return false, "not_a_table"
	end
	if payload.result ~= ExtractionReadoutService.ExtractedResult then
		return false, "not_extracted" -- a failed raid keeps the last extraction's snapshot
	end
	local raw = table.clone(payload)
	raw.writtenAt = serverNow(now) -- stamped here, never taken from the payload
	raw.viewed = false
	local snapshot, err = ExtractionReadout.build(raw)
	if not snapshot then
		return false, err
	end
	profile.lastExtract = snapshot
	return true, nil
end

-- The stored snapshot, sanitized, or nil when there is none (or it is not server-stamped).
function ExtractionReadoutService.getLastExtract(profile: any): ExtractionReadout.Snapshot?
	if type(profile) ~= "table" then
		return nil
	end
	local snapshot = ExtractionReadout.sanitize(profile.lastExtract)
	return snapshot
end

-- Mark the snapshot viewed (the hub readout was dismissed). Loot, XP, quest, FP, skill and
-- codex values stay exactly as they were. Returns false when there is nothing to mark.
function ExtractionReadoutService.markViewed(profile: any): boolean
	if type(profile) ~= "table" then
		return false
	end
	local viewed = ExtractionReadout.markViewed(profile.lastExtract)
	if not viewed then
		return false
	end
	profile.lastExtract = viewed
	return true
end

-- D360: true while an unviewed snapshot waits for the hub to open it once.
function ExtractionReadoutService.shouldAutoOpen(profile: any): boolean
	return type(profile) == "table" and ExtractionReadout.shouldAutoOpen(profile.lastExtract)
end

return ExtractionReadoutService

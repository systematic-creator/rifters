--!strict
-- Teleports between the hub and map places of the same universe. Teleport data is only
-- used for display; values always come from the saved profile.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local PlaceIds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlaceIds"))

local Teleport = {}

function Teleport.available(placeId: number?): boolean
	return type(placeId) == "number" and placeId > 0 and not RunService:IsStudio()
end

-- Reserved server for a squad. Returns ok and an error message. `regionId` (OT-141) defaults to
-- the map id (the default region); the map server re-checks it (ManifestSchema.resolveRegion).
-- `riftId` (OT-205) is the Drop Select pick; the map server re-checks it (resolveRift).
function Teleport.toMap(mapId: string, players: { Player }, regionId: string?, riftId: string?): (boolean, string?)
	local placeId = PlaceIds.maps[mapId]
	if not Teleport.available(placeId) then
		return false, "This map is not published yet (or teleports are off in Studio)."
	end
	local options = Instance.new("TeleportOptions")
	-- A fresh GUID gives the squad its own reserved server (current Roblox API).
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData({ source = "hub", mapId = mapId, regionId = regionId or mapId, riftId = riftId })
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(placeId, players, options)
	end)
	if not ok then
		return false, "Teleport failed: " .. tostring(err)
	end
	return true, nil
end

-- Back to the hub after a raid. Kicks with a message if the hub is not reachable.
function Teleport.toHub(player: Player, message: string)
	if not Teleport.available(PlaceIds.hub) then
		player:Kick(message .. " (Hub place not configured yet. Your result is saved.)")
		return
	end
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData({ source = "raid" })
	for attempt = 1, 3 do
		local ok = pcall(function()
			TeleportService:TeleportAsync(PlaceIds.hub, { player }, options)
		end)
		if ok then
			return
		end
		task.wait(2 * attempt)
	end
	player:Kick(message .. " (Could not reach the hub. Your result is saved; rejoin the game.)")
end

return Teleport

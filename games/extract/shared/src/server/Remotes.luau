--!strict
-- Creates the RemoteEvents and wraps client requests with a per-player rate limit and
-- pcall. Handlers must still validate every argument (types, ranges, ownership).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AntiCheatRules = require(Shared:WaitForChild("AntiCheatRules"))
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))

local AntiCheat = require(script.Parent.AntiCheat)

local Remotes = {}

local folder: Folder? = nil
local lastCall: { [Player]: { [string]: number } } = {}
local flood: { [Player]: { count: number, since: number } } = {}

function Remotes.init()
	if folder then
		return
	end
	local f = Instance.new("Folder")
	f.Name = Net.FolderName
	for _, name in Net.Events do
		local e = Instance.new("RemoteEvent")
		e.Name = name
		e.Parent = f
	end
	f.Parent = ReplicatedStorage
	folder = f
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
		flood[player] = nil
	end)
end

function Remotes.event(name: string): RemoteEvent
	Remotes.init()
	local e = (folder :: Folder):FindFirstChild(name)
	assert(e and e:IsA("RemoteEvent"), "unknown remote " .. name)
	return e
end

function Remotes.fire(name: string, player: Player, ...: any)
	Remotes.event(name):FireClient(player, ...)
end

function Remotes.fireAll(name: string, ...: any)
	Remotes.event(name):FireAllClients(...)
end

-- handler(player, ...) runs at most once per minInterval seconds per player.
function Remotes.on(name: string, minInterval: number, handler: (Player, ...any) -> ())
	Remotes.event(name).OnServerEvent:Connect(function(player: Player, ...: any)
		local now = os.clock()
		local calls = lastCall[player]
		if not calls then
			calls = {}
			lastCall[player] = calls
		end
		if calls[name] and now - calls[name] < minInterval then
			-- dropped; many drops per second = a script spamming remotes (flag once per burst)
			local f: { count: number, since: number } = flood[player] or { count = 0, since = now }
			local over
			f.count, f.since, over =
				AntiCheatRules.floodStep(f.count, f.since, now, Config.AntiCheat.RemoteFloodPerSecond)
			flood[player] = f
			if over then
				AntiCheat.flag(player, "remote_flood", name)
			end
			return
		end
		if select("#", ...) > 4 then
			return -- no request takes more than a few arguments
		end
		calls[name] = now
		local args = table.pack(...)
		local ok, err = pcall(function()
			handler(player, table.unpack(args, 1, args.n))
		end)
		if not ok then
			warn(`[Remotes] {name} from {player.Name} failed: {err}`)
		end
	end)
end

-- Argument checks for handlers.
function Remotes.isInt(v: any, min: number, max: number): boolean
	return type(v) == "number" and v == v and v == math.floor(v) and v >= min and v <= max
end

function Remotes.isShortString(v: any): boolean
	return type(v) == "string" and #v > 0 and #v <= 64
end

return Remotes

--!strict
-- Homestead Isle plot assignment (OT-185; docs/base_plots.md sections 2 and 2.1). Every player
-- on a hub server gets one of the 14 plot slots that HubHomestead builds (OT-184): next to a
-- friend's slot when a friend is on the server, else the lowest free slot. The slot clears
-- ReleaseSeconds (5 s) after its owner leaves; rejoining inside that time keeps the slot. With
-- Hub.MaxPlayers = Hub.PlotSlots = 14 every player has a plot; if a 15th ever arrives they get
-- no plot and a message, never an error. The player owns one base; the slot is only where it
-- appears on this server.
--
-- The rules are the pure Book functions below (tested in Lune); `start` wires them to the hub:
--   * the slot's Base part and Model get `ex_plot_owner` (UserId) and `ex_plot_owner_name`,
--   * the player gets the attribute `ex_plot_slot` (their slot index, for the client renderer),
--   * a taken slot's sign prompt ("Look") turns on: "Your plot" to its owner, the owner's name
--     to anyone else (a prompt's text is the same for every player, so the reply differs),
--   * the commons' plot board lists who is where.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local PlotService = {}

PlotService.OwnerAttribute = "ex_plot_owner"
PlotService.OwnerNameAttribute = "ex_plot_owner_name"
PlotService.SlotAttribute = "ex_plot_slot"
PlotService.FullMessage = "Homestead Isle is full on this server, so your base has no plot here."

-- ---------------------------------------------------------------- pure rules

export type Book = {
	slots: number,
	owner: { [number]: number }, -- slot index -> UserId
	slotOf: { [number]: number }, -- UserId -> slot index
	releaseAt: { [number]: number }, -- UserId -> time the slot clears (owner left)
	waiting: { number }, -- UserIds with no plot (a 15th player), in join order
}

function PlotService.newBook(slots: number?): Book
	return {
		slots = slots or Config.Hub.PlotSlots,
		owner = {},
		slotOf = {},
		releaseAt = {},
		waiting = {},
	}
end

-- Steps around the ring between two slots (the isle's slots are a closed ring).
function PlotService.ringDistance(a: number, b: number, slots: number): number
	local d = math.abs(a - b) % slots
	return math.min(d, slots - d)
end

-- The free slot for a new owner: the free slot nearest a friend's (fewest ring steps; ties to
-- the lower friend slot, then the lower index), else the lowest free slot. nil when full.
function PlotService.pick(book: Book, friendSlots: { number }): number?
	local best: number?, bestDistance, bestFriend = nil, math.huge, math.huge
	local friends = table.clone(friendSlots)
	table.sort(friends)
	for _, f in friends do
		for s = 1, book.slots do
			if book.owner[s] == nil then
				local d = PlotService.ringDistance(s, f, book.slots)
				if d < bestDistance or (d == bestDistance and f < bestFriend) then
					best, bestDistance, bestFriend = s, d, f
				end
			end
		end
	end
	if best then
		return best
	end
	for s = 1, book.slots do
		if book.owner[s] == nil then
			return s
		end
	end
	return nil
end

-- Releases every slot whose owner left at least ReleaseSeconds ago. Returns the freed slots.
function PlotService.tick(book: Book, now: number): { number }
	local freed = {}
	local due = {}
	for userId, at in book.releaseAt do
		if now >= at then
			table.insert(due, userId)
		end
	end
	table.sort(due)
	for _, userId in due do
		local slot = book.slotOf[userId]
		book.releaseAt[userId] = nil
		book.slotOf[userId] = nil
		if slot and book.owner[slot] == userId then
			book.owner[slot] = nil
			table.insert(freed, slot)
		end
	end
	table.sort(freed)
	return freed
end

-- A player joins: returns their slot (an existing one when they rejoined before it cleared),
-- or nil when every slot is taken. `friendIds` are the UserIds of their friends on the server.
function PlotService.assign(book: Book, userId: number, friendIds: { number }, now: number): number?
	PlotService.tick(book, now)
	local held = book.slotOf[userId]
	if held then
		book.releaseAt[userId] = nil -- back before the slot cleared: keep it
		return held
	end
	local friendSlots = {}
	for _, id in friendIds do
		local s = book.slotOf[id]
		if s and book.releaseAt[id] == nil then
			table.insert(friendSlots, s)
		end
	end
	local slot = PlotService.pick(book, friendSlots)
	if slot == nil then
		if not table.find(book.waiting, userId) then
			table.insert(book.waiting, userId) -- gets the next slot that clears (`drain`)
		end
		return nil
	end
	local w = table.find(book.waiting, userId)
	if w then
		table.remove(book.waiting, w)
	end
	book.owner[slot] = userId
	book.slotOf[userId] = slot
	return slot
end

-- A player leaves: their slot clears `delay` seconds from now (Hub.PlotReleaseSeconds).
function PlotService.leave(book: Book, userId: number, now: number, delay: number?)
	if book.slotOf[userId] then
		book.releaseAt[userId] = now + (delay or Config.Hub.PlotReleaseSeconds)
	end
	local w = table.find(book.waiting, userId)
	if w then
		table.remove(book.waiting, w) -- left before a plot freed up
	end
end

-- Frees what is due (`tick`), then gives the cleared slots to players waiting for one, in join
-- order (lowest free slot each). Returns { userId, slot } per new owner, and the freed slots.
function PlotService.drain(book: Book, now: number): ({ { userId: number, slot: number } }, { number })
	local freed = PlotService.tick(book, now)
	local given = {}
	while #book.waiting > 0 do
		local userId = book.waiting[1]
		local slot = PlotService.pick(book, {})
		if slot == nil then
			break
		end
		table.remove(book.waiting, 1)
		book.owner[slot] = userId
		book.slotOf[userId] = slot
		table.insert(given, { userId = userId, slot = slot })
	end
	return given, freed
end

-- The plot board's text: one line per taken slot, in slot order.
function PlotService.boardText(book: Book, nameOf: (number) -> string): string
	local lines = { "Homestead Isle" }
	local any = false
	for s = 1, book.slots do
		local id = book.owner[s]
		if id and book.releaseAt[id] == nil then
			table.insert(lines, `{s}. {nameOf(id)}`)
			any = true
		end
	end
	if not any then
		table.insert(lines, "14 plots, all free")
	end
	return table.concat(lines, "\n")
end

-- ---------------------------------------------------------------- the hub

local started = false

function PlotService.start()
	if started then
		return
	end
	started = true
	local world = workspace:WaitForChild("HubWorld", 60)
	local homestead = world and world:WaitForChild("Homestead", 60)
	local slotsFolder = homestead and homestead:WaitForChild("Slots", 60)
	if not slotsFolder then
		warn("[PlotService] Homestead Isle not found; plots are off")
		return
	end
	local slotModels: { [number]: Instance } = {}
	for _, m in slotsFolder:GetChildren() do
		local index = m:GetAttribute(PlotService.SlotAttribute)
		if type(index) == "number" then
			slotModels[index] = m
		end
	end
	local book = PlotService.newBook(Config.Hub.PlotSlots)
	local names: { [number]: string } = {}
	local Remotes = require(script.Parent.Remotes) :: any

	local boardLabel: TextLabel? = nil
	local commons = homestead and homestead:FindFirstChild("Commons")
	local board = commons and commons:FindFirstChild("PlotBoard")
	if board then
		local label = board:FindFirstChild("Label", true)
		if label and label:IsA("TextLabel") then
			boardLabel = label
		end
	end

	local function paint(slot: number)
		local m = slotModels[slot]
		if not m then
			return
		end
		local id = book.owner[slot]
		local live = id ~= nil and book.releaseAt[id] == nil
		local name = if live then names[id :: number] or "A Rifter" else nil
		local targets: { Instance } = { m }
		local base = m:FindFirstChild("Base")
		if base then
			table.insert(targets, base)
		end
		for _, inst in targets do
			inst:SetAttribute(PlotService.OwnerAttribute, if live then id else nil)
			inst:SetAttribute(PlotService.OwnerNameAttribute, name)
		end
		local sign = m:FindFirstChild("Sign")
		local prompt = sign and sign:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Enabled = live
			prompt.ActionText = "Look"
			prompt.ObjectText = if name then `{name}'s plot` else `Plot {slot}`
		end
		local text = sign and sign:FindFirstChild("Label", true)
		if text and text:IsA("TextLabel") then
			text.Text = if name then `{name}` else `Plot {slot}`
		end
		if boardLabel then
			boardLabel.Text = PlotService.boardText(book, function(userId: number): string
				return names[userId] or "A Rifter"
			end)
		end
	end

	-- the sign prompt: a hello on your own plot, the owner's name on someone else's
	for slot, m in slotModels do
		local sign = m:FindFirstChild("Sign")
		local prompt = sign and sign:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Triggered:Connect(function(player: Player)
				local id = book.owner[slot]
				if id == player.UserId then
					Remotes.fire("Message", player, "Your plot. Your base is built here on this server.")
				elseif id then
					Remotes.fire("Message", player, `{names[id] or "A Rifter"}'s plot.`)
				end
			end)
		end
	end

	local function friendsOf(player: Player): { number }
		local out = {}
		for _, other in Players:GetPlayers() do
			if other ~= player then
				local ok, friends = pcall(player.IsFriendsWithAsync, player, other.UserId)
				if ok and friends then
					table.insert(out, other.UserId)
				end
			end
		end
		return out
	end

	local playerOf: { [number]: Player } = {}
	local release: () -> ()

	local function onJoin(player: Player)
		if player.Parent ~= Players then
			return -- left before the Homestead was ready: nothing to assign
		end
		names[player.UserId] = player.DisplayName
		playerOf[player.UserId] = player
		local friends = friendsOf(player) -- yields (one web call per other player)
		local slot = PlotService.assign(book, player.UserId, friends, os.clock())
		if player.Parent ~= Players then
			-- left while the friend checks ran: PlayerRemoving saw no slot, so release it here
			PlotService.leave(book, player.UserId, os.clock())
			playerOf[player.UserId] = nil
			if slot then
				paint(slot)
				task.delay(Config.Hub.PlotReleaseSeconds + 0.1, release)
			end
			return
		end
		if slot then
			player:SetAttribute(PlotService.SlotAttribute, slot)
			paint(slot)
		else
			player:SetAttribute(PlotService.SlotAttribute, nil)
			task.delay(5, function()
				if player.Parent and player:GetAttribute(PlotService.SlotAttribute) == nil then
					Remotes.fire("Message", player, PlotService.FullMessage)
				end
			end)
		end
	end

	-- frees due slots and hands them to anyone waiting (a 15th player)
	release = function()
		local given, freed = PlotService.drain(book, os.clock())
		for _, s in freed do
			paint(s)
		end
		for _, g in given do
			local p = playerOf[g.userId]
			if p and p.Parent == Players then
				p:SetAttribute(PlotService.SlotAttribute, g.slot)
				Remotes.fire("Message", p, "A plot on Homestead Isle cleared: your base is here now.")
			end
			paint(g.slot)
		end
	end

	Players.PlayerAdded:Connect(onJoin)
	for _, player in Players:GetPlayers() do
		task.spawn(onJoin, player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local slot = book.slotOf[player.UserId]
		PlotService.leave(book, player.UserId, os.clock())
		playerOf[player.UserId] = nil
		if slot then
			paint(slot) -- the board and prompt show it free at once; the slot is held 5 s
		end
		task.delay(Config.Hub.PlotReleaseSeconds + 0.1, release)
	end)
end

return PlotService

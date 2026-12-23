--!strict
-- The Delve / Ready-Up Panel (OT-237, H7, D178; bible 09-ui). Opened by the Central Rift
-- Portal's "Delve" prompt (the server fires PartyQueue.Open). Display only: every button sends
-- one request ({ action = ..., ... }) to ReplicatedStorage.PartyQueue.Request and the server
-- (PartyQueue, PartyQueueRules) decides; the panel follows PartyQueue.State.
--
--   * Left: one card per Realm with its maps. Open maps are buttons (the leader picks); a
--     locked Realm is greyed with its unlock requirement.
--   * Right: Solo / Duos / Party, Party Fill On / Off, the 4-slot roster (Kick, Promote and
--     Mute per member), Invite (Rifters in this Hub, and Roblox friends through
--     SocialService:PromptGameInvite when available), Ready, Leave and, once the fill queue
--     has waited long enough, Launch Now. Invites to you show at the top with Accept / Decline.
--   * Mute hides that Rifter's party pings and callouts on this client only
--     (ReadyUpPanel.isMuted); Voice and TextChat are muted through Roblox's own menu, which
--     scripts cannot do, and the panel says so.
-- Controller: Nav traps the selection in the panel, A selects, B closes. Every text is at
-- least 12 and every button at least the 44 px touch target. The pure parts (statusText,
-- slots, modeLabel, isMuted / setMuted) are tested offline.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Controls = require(Shared:WaitForChild("Controls"))
local SafeArea = require(Shared:WaitForChild("SafeArea"))
local UiTheme = require(Shared:WaitForChild("UiTheme"))

local ReadyUpPanel = {}

ReadyUpPanel.Panel = "readyup" -- the Nav id
ReadyUpPanel.MinText = 12
ReadyUpPanel.Width = 760
ReadyUpPanel.Height = 520
ReadyUpPanel.Slots = 4
ReadyUpPanel.MuteHint = "Muted: their party pings are hidden for you. To mute voice or chat, use Roblox's menu."

-- ---------------------------------------------------------------- pure parts

local muted: { [number]: boolean? } = {}

function ReadyUpPanel.isMuted(userId: number): boolean
	return muted[userId] == true
end

function ReadyUpPanel.setMuted(userId: number, on: boolean)
	muted[userId] = if on then true else nil
end

function ReadyUpPanel.modeLabel(mode: string): string
	return ({ solo = "Solo", duos = "Duos", party = "Party" } :: { [string]: string })[mode] or mode
end

export type Slot = { userId: number?, name: string, ready: boolean, leader: boolean, me: boolean, open: boolean }

-- The roster as 4 slots: members first (leader marked), then open seats up to the mode cap,
-- then closed seats.
function ReadyUpPanel.slots(view: any, myId: number, nameOf: (number) -> string): { Slot }
	local out: { Slot } = {}
	for _, m in (view.roster or {}) :: { any } do
		table.insert(out, {
			userId = m.userId,
			name = nameOf(m.userId),
			ready = m.ready == true,
			leader = m.leader == true,
			me = m.userId == myId,
			open = false,
		})
	end
	while #out < ReadyUpPanel.Slots do
		local open = #out < (view.cap or 1)
		table.insert(out, {
			userId = nil,
			name = if open then "Open seat" else "Closed",
			ready = false,
			leader = false,
			me = false,
			open = open,
		})
	end
	return out
end

-- One line under the roster: what the party is waiting for.
function ReadyUpPanel.statusText(view: any, mapName: string?): string
	local state = view.state
	if state == "need_map" then
		return if view.isLeader then "Pick a map on the left." else "Waiting for the leader to pick a map."
	elseif state == "not_ready" then
		local ready, n = 0, 0
		for _, m in (view.roster or {}) :: { any } do
			n += 1
			if m.ready then
				ready += 1
			end
		end
		return `{ready} of {n} ready for {mapName or "the Rift"}.`
	elseif state == "queue" then
		local wait = view.launchNowIn
		local line = `Filling {view.filling or #(view.roster or {})} of {view.cap} for {mapName or "the Rift"}.`
		if type(wait) == "number" and wait > 0 then
			return line .. ` Launch Now in {math.ceil(wait)} s.`
		end
		return line .. (if view.isLeader then " Launch Now is ready." else " The leader can launch now.")
	elseif state == "launch" then
		return "Launching..."
	end
	return ""
end

-- The rect the panel docks in: centred in the TV-safe area.
function ReadyUpPanel.rect(w: number, h: number, margin: number): SafeArea.Rect
	return SafeArea.centered(SafeArea.area(w, h, margin), ReadyUpPanel.Width, ReadyUpPanel.Height)
end

-- ---------------------------------------------------------------- the panel

function ReadyUpPanel.mount(gui: Instance)
	local Players = game:GetService("Players")
	local SocialService = game:GetService("SocialService")
	local Ui = require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("Ui")) :: any
	local Nav = require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("Nav")) :: any
	local Device = require(script.Parent.Parent:WaitForChild("FrameworkClient"):WaitForChild("Device")) :: any

	local folder = ReplicatedStorage:WaitForChild("PartyQueue")
	local request = folder:WaitForChild("Request") :: RemoteEvent
	local stateEvent = folder:WaitForChild("State") :: RemoteEvent
	local openEvent = folder:WaitForChild("Open") :: RemoteEvent

	local me = Players.LocalPlayer
	local touch = UiTheme.Touch
	local view: any = nil
	local inviting = false
	local muteNote = false

	local function send(req: { [string]: any })
		request:FireServer(req)
	end
	local function nameOf(uid: number): string
		local p = Players:GetPlayerByUserId(uid)
		return if p then p.DisplayName else "Rifter"
	end
	local function minText(t: any)
		Ui.minText(t, ReadyUpPanel.MinText)
	end
	local function label(parent: Instance, text: string, size: UDim2, props: { [string]: any }?): TextLabel
		local l = Ui.label(parent, text, size, props)
		minText(l)
		return l
	end
	local function button(parent: Instance, text: string, size: UDim2, fn: () -> ()): TextButton
		local b = Ui.button(parent, text, size, fn)
		minText(b)
		return b
	end
	local function accent(b: TextButton)
		b.BackgroundColor3 = Ui.Colors.Accent
		b.TextColor3 = Ui.Colors.Panel
	end

	local panel = Ui.panel(gui, UDim2.fromOffset(ReadyUpPanel.Width, ReadyUpPanel.Height), UDim2.new(), nil)
	panel.Name = "ReadyUpPanel"
	panel.Visible = false

	local close: () -> () = function() end
	label(panel, "The Central Rift", UDim2.new(1, -touch - 8, 0, 28), { Name = "Title" })
	local closeButton = button(panel, "X", UDim2.fromOffset(touch, touch), function()
		close()
	end)
	closeButton.Name = "Close"
	closeButton.Position = UDim2.new(1, -touch, 0, 0)

	local top = touch + 6
	local left = Ui.list(panel, UDim2.new(0.42, -6, 1, -top))
	left.Name = "Realms"
	left.Position = UDim2.fromOffset(0, top)
	local right = Ui.list(panel, UDim2.new(0.58, -6, 1, -top))
	right.Name = "Party"
	right.Position = UDim2.new(0.42, 6, 0, top)

	local function mapName(id: string?): string?
		if id == nil or view == nil then
			return nil
		end
		for _, realm in (view.cards or {}) :: { any } do
			for _, m in realm.maps do
				if m.id == id then
					return `{m.name} ({realm.name})`
				end
			end
		end
		return id
	end

	local function renderLeft()
		Nav.rebuild(left, function()
			Ui.clear(left)
			local order = 0
			for _, realm in ((view and view.cards) or {}) :: { any } do
				order += 1
				local head = label(left, realm.name, UDim2.new(1, -8, 0, 26), { Name = "Realm_" .. realm.id })
				head.LayoutOrder = order
				if not realm.open then
					head.TextColor3 = Ui.Colors.Dim
					order += 1
					local why = label(left, `Locked: {realm.requirement or "not open yet"}`, UDim2.new(1, -8, 0, 22), {
						TextColor3 = Ui.Colors.Dim,
					})
					why.LayoutOrder = order
				else
					for _, m in realm.maps do
						order += 1
						local b = button(left, `{m.name}  T{m.tier}`, UDim2.new(1, -8, 0, touch), function()
							send({ action = "map", mapId = m.id })
						end)
						b.Name = "Map_" .. m.id
						b.LayoutOrder = order
						b.TextXAlignment = Enum.TextXAlignment.Left
						if view and view.mapId == m.id then
							accent(b)
						end
					end
				end
			end
		end)
	end

	local function renderRight()
		Nav.rebuild(right, function()
			Ui.clear(right)
			local order = 0
			local function add(inst: GuiObject)
				order += 1
				inst.LayoutOrder = order
			end
			if view == nil then
				add(label(right, "Opening the Rift...", UDim2.new(1, -8, 0, 26)))
				return
			end
			-- invites waiting for you
			for _, inv in view.invites do
				add(label(right, `{nameOf(inv.leader)} invites you to their party.`, UDim2.new(1, -8, 0, 24)))
				local row = Ui.make("Frame", { Size = UDim2.new(1, -8, 0, touch), BackgroundTransparency = 1 })
				row.Parent = right
				add(row)
				local yes = button(row, "Accept", UDim2.new(0.5, -4, 1, 0), function()
					send({ action = "accept", partyId = inv.partyId })
				end)
				accent(yes)
				local no = button(row, "Decline", UDim2.new(0.5, -4, 1, 0), function()
					send({ action = "decline", partyId = inv.partyId })
				end)
				no.Position = UDim2.new(0.5, 4, 0, 0)
			end
			-- queue mode and fill
			local modes = Ui.make("Frame", { Size = UDim2.new(1, -8, 0, touch), BackgroundTransparency = 1 })
			modes.Name = "Modes"
			modes.Parent = right
			add(modes)
			for i, mode in { "solo", "duos", "party" } do
				local b = button(modes, ReadyUpPanel.modeLabel(mode), UDim2.new(1 / 3, -4, 1, 0), function()
					send({ action = "mode", mode = mode })
				end)
				b.Name = "Mode_" .. mode
				b.Position = UDim2.fromScale((i - 1) / 3, 0)
				if view.mode == mode then
					accent(b)
				end
			end
			local fill = button(
				right,
				`Party Fill: {if view.fill then "On" else "Off"}`,
				UDim2.new(1, -8, 0, touch),
				function()
					send({ action = "fill", on = not view.fill })
				end
			)
			fill.Name = "Fill"
			add(fill)
			-- the roster
			for i, slot in ReadyUpPanel.slots(view, me.UserId, nameOf) do
				local row = Ui.make("Frame", { Size = UDim2.new(1, -8, 0, touch), BackgroundTransparency = 1 })
				row.Name = "Slot" .. i
				row.Parent = right
				add(row)
				local text = slot.name
				if slot.leader then
					text ..= "  (leader)"
				end
				if slot.userId then
					text ..= if slot.ready then "  Ready" else "  Not ready"
					if ReadyUpPanel.isMuted(slot.userId) then
						text ..= "  Muted"
					end
				end
				local who = label(row, text, UDim2.fromScale(0.5, 1), { TextXAlignment = Enum.TextXAlignment.Left })
				if not slot.userId then
					who.TextColor3 = Ui.Colors.Dim
				end
				local uid = slot.userId
				if uid and not slot.me then
					local x = 0.5
					if view.isLeader then
						local kick = button(row, "Kick", UDim2.new(1 / 6, -4, 1, 0), function()
							send({ action = "kick", target = uid })
						end)
						kick.Position = UDim2.new(x, 4, 0, 0)
						x += 1 / 6
						local lead = button(row, "Lead", UDim2.new(1 / 6, -4, 1, 0), function()
							send({ action = "promote", target = uid })
						end)
						lead.Position = UDim2.new(x, 4, 0, 0)
						x += 1 / 6
					end
					local mute = button(
						row,
						if ReadyUpPanel.isMuted(uid) then "Unmute" else "Mute",
						UDim2.new(1 / 6, -4, 1, 0),
						function()
							ReadyUpPanel.setMuted(uid, not ReadyUpPanel.isMuted(uid))
							muteNote = true
							renderRight()
						end
					)
					mute.Position = UDim2.new(x, 4, 0, 0)
				end
			end
			if muteNote then
				add(label(right, ReadyUpPanel.MuteHint, UDim2.new(1, -8, 0, 36), { TextColor3 = Ui.Colors.Dim }))
			end
			-- invite
			local seats = #view.roster < view.cap
			if view.isLeader and seats then
				local invite = button(
					right,
					if inviting then "Hide invites" else "Invite",
					UDim2.new(1, -8, 0, touch),
					function()
						inviting = not inviting
						renderRight()
					end
				)
				invite.Name = "Invite"
				add(invite)
				if inviting then
					for _, p in Players:GetPlayers() do
						local inParty = false
						for _, m in view.roster do
							inParty = inParty or m.userId == p.UserId
						end
						if not inParty then
							add(button(right, `Invite {p.DisplayName}`, UDim2.new(1, -8, 0, touch), function()
								send({ action = "invite", target = p.UserId })
							end))
						end
					end
					add(button(right, "Invite Roblox friends", UDim2.new(1, -8, 0, touch), function()
						local okCan, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, me)
						if okCan and can then
							pcall(SocialService.PromptGameInvite, SocialService, me)
						end
					end))
				end
			end
			-- status, ready, launch now, leave
			add(label(right, ReadyUpPanel.statusText(view, mapName(view.mapId)), UDim2.new(1, -8, 0, 40), {
				Name = "Status",
			}))
			local myReady = false
			for _, m in view.roster do
				if m.userId == me.UserId then
					myReady = m.ready
				end
			end
			local ready = button(right, if myReady then "Not ready" else "Ready", UDim2.new(1, -8, 0, touch), function()
				send({ action = "ready", on = not myReady })
			end)
			ready.Name = "Ready"
			if not myReady then
				accent(ready)
			end
			add(ready)
			if view.isLeader and view.state == "queue" and view.launchNowIn == 0 then
				local now = button(right, "Launch Now", UDim2.new(1, -8, 0, touch), function()
					send({ action = "launch" })
				end)
				now.Name = "LaunchNow"
				accent(now)
				add(now)
			end
			if #view.roster > 1 then
				add(button(right, "Leave party", UDim2.new(1, -8, 0, touch), function()
					send({ action = "leave" })
				end))
			end
		end)
	end

	local function render()
		renderLeft()
		renderRight()
	end

	local function place()
		local w, h = Device.screen()
		local r = Device.toSafeFrame(ReadyUpPanel.rect(w, h, Device.margin()))
		panel.Position = UDim2.fromOffset(r.x, r.y)
		panel.Size = UDim2.fromOffset(r.w, r.h)
	end
	place()
	Device.onChange(place)

	close = function()
		Ui.showPanel(panel, false)
		Nav.close(ReadyUpPanel.Panel)
	end
	local function open()
		render()
		Ui.showPanel(panel, true)
		Nav.open(ReadyUpPanel.Panel, {
			root = panel,
			first = function()
				return Nav.first(right) or Nav.first(left) or closeButton
			end,
			onClose = function()
				Ui.showPanel(panel, false)
			end,
			trap = true, -- the selection stays in the panel; A selects, B closes
			hints = Controls.PanelHints,
		})
	end

	stateEvent.OnClientEvent:Connect(function(v: any)
		if type(v) ~= "table" then
			return
		end
		view = v
		if panel.Visible then
			render()
		end
	end)
	openEvent.OnClientEvent:Connect(function()
		if panel.Visible then
			close() -- a second use of the portal closes it
		else
			open()
		end
	end)
end

return ReadyUpPanel

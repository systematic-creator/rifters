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
-- Layout: wider screens keep the two columns; a narrow safe width (below about 700 px)
-- or a short landscape phone stacks Realm and map cards, then mode and Party Fill, then
-- the roster and status in one scrolling list, with Ready (and Launch Now when offered)
-- and Leave in a pinned footer that stays visible while the list scrolls. Roster actions
-- (Kick, Promote, Mute) show only on the selected (tapped) roster row.
-- Controller: Nav traps the selection in the panel, A selects, B closes; once a map is
-- picked the default selection is Ready. Every text is at least 12 and every button at
-- least the 44 px touch target. The pure parts (statusText, slots, modeLabel, layoutMode,
-- footerButtons, rosterActions, lockedText, defaultFocus, isMuted / setMuted) are tested
-- offline.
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
ReadyUpPanel.StackedBelow = 700 -- safe width (px) below which the panel stacks
ReadyUpPanel.ShortLandscapeBelow = 520 -- a landscape screen shorter than this stacks too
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

-- "stacked" on a narrow screen (below about 700 px of safe width) or on a short
-- landscape phone (landscape, shorter than ShortLandscapeBelow, e.g. 1024 x 473);
-- "columns" everywhere else, so Xbox keeps the two-column layout.
function ReadyUpPanel.layoutMode(w: number, h: number): string
	if w < ReadyUpPanel.StackedBelow then
		return "stacked"
	end
	if w > h and h < ReadyUpPanel.ShortLandscapeBelow then
		return "stacked"
	end
	return "columns"
end

-- The locked line for one Realm card: the server's requirement, plus when it opens
-- where that is known from the requirement text. Only the post-launch high-tech
-- Realm (Neon Spire) is known to open after launch; no other unlock rule or date
-- is invented, and every other Realm keeps the requirement text unchanged.
function ReadyUpPanel.lockedText(realm: any): string
	local requirement = "not open yet"
	if type(realm) == "table" and type(realm.requirement) == "string" and #realm.requirement > 0 then
		requirement = realm.requirement
	end
	local line = `Locked: {requirement}`
	if
		requirement == "Opens when its first map arrives"
		and type(realm) == "table"
		and (realm.id == "scifi" or realm.name == "Neon Spire")
	then
		line ..= " Opens after launch."
	end
	return line
end

-- The pinned footer of the stacked layout: Ready always, Launch Now only when it
-- is offered (leader, queued, countdown finished), and Leave only with a party to
-- leave, matching the two-column panel.
function ReadyUpPanel.footerButtons(view: any): { string }
	local out: { string } = {}
	if type(view) ~= "table" then
		return out
	end
	table.insert(out, "Ready")
	if view.isLeader and view.state == "queue" and view.launchNowIn == 0 then
		table.insert(out, "Launch Now")
	end
	if type(view.roster) == "table" and #view.roster > 1 then
		table.insert(out, "Leave")
	end
	return out
end

-- Roster actions for one slot: Kick, Promote and Mute show only on the selected
-- (or tapped) row. Leaders keep Kick and Promote; members see no leader-only
-- actions. Your own row and empty seats never show actions.
function ReadyUpPanel.rosterActions(slot: any, isLeader: boolean, selected: boolean): { string }
	local out: { string } = {}
	if not selected or type(slot) ~= "table" or slot.userId == nil or slot.me then
		return out
	end
	if isLeader then
		table.insert(out, "Kick")
		table.insert(out, "Promote")
	end
	table.insert(out, "Mute")
	return out
end

-- What the controller selects first: once a map is picked, Ready, so the D-pad
-- reaches it without stepping through roster actions.
function ReadyUpPanel.defaultFocus(view: any): string?
	if type(view) == "table" and view.mapId ~= nil then
		return "Ready"
	end
	return nil
end

-- ---------------------------------------------------------------- the panel

function ReadyUpPanel.mount(gui: Instance)
	local Players = game:GetService("Players")
	local GuiService = game:GetService("GuiService")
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
	local layout = "columns" -- "columns" or "stacked" (ReadyUpPanel.layoutMode)
	local selectedUid: number? = nil -- the roster row whose actions show
	local readyButton: TextButton? = nil
	local hadMap = false -- a map has been picked (for the Ready default selection)
	local render: () -> () = function() end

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
	-- Stacked layout: one scrolling list above a pinned footer. The footer is a
	-- sibling of the list, so it stays visible while the list scrolls.
	local stacked = Ui.list(panel, UDim2.new(1, 0, 1, -(top + touch + 6)))
	stacked.Name = "Stacked"
	stacked.Position = UDim2.fromOffset(0, top)
	stacked.Visible = false
	local footer = Ui.make("Frame", {
		Name = "Footer",
		Size = UDim2.new(1, 0, 0, touch),
		Position = UDim2.new(0, 0, 1, -touch),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = panel,
	})
	footer.Visible = false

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

	local function buildRealms(parent: Instance, add: (GuiObject) -> ())
		for _, realm in ((view and view.cards) or {}) :: { any } do
			local head = label(parent, realm.name, UDim2.new(1, -8, 0, 26), { Name = "Realm_" .. realm.id })
			add(head)
			if not realm.open then
				head.TextColor3 = Ui.Colors.Dim
				local why = label(parent, ReadyUpPanel.lockedText(realm), UDim2.new(1, -8, 0, 22), {
					TextColor3 = Ui.Colors.Dim,
				})
				add(why)
			else
				for _, m in realm.maps do
					local b = button(parent, `{m.name}  T{m.tier}`, UDim2.new(1, -8, 0, touch), function()
						send({ action = "map", mapId = m.id })
					end)
					b.Name = "Map_" .. m.id
					add(b)
					b.TextXAlignment = Enum.TextXAlignment.Left
					if view and view.mapId == m.id then
						accent(b)
					end
				end
			end
		end
	end

	local function buildParty(parent: Instance, add: (GuiObject) -> (), inFooter: boolean)
		if view == nil then
			add(label(parent, "Opening the Rift...", UDim2.new(1, -8, 0, 26)))
			return
		end
		-- invites waiting for you
		for _, inv in view.invites do
			add(label(parent, `{nameOf(inv.leader)} invites you to their party.`, UDim2.new(1, -8, 0, 24)))
			local row = Ui.make("Frame", { Size = UDim2.new(1, -8, 0, touch), BackgroundTransparency = 1 })
			row.Parent = parent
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
		modes.Parent = parent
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
			parent,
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
			row.Parent = parent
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
			local uid = slot.userId
			local actions = ReadyUpPanel.rosterActions(slot, view.isLeader == true, uid ~= nil and uid == selectedUid)
			if uid then
				local who = button(row, text, UDim2.fromScale(if #actions > 0 then 0.5 else 1, 1), function()
					selectedUid = if selectedUid == uid then nil else uid
					render()
				end)
				who.Name = "SlotName" .. i
				who.TextXAlignment = Enum.TextXAlignment.Left
				who.BackgroundTransparency = 1
			else
				local who = label(row, text, UDim2.fromScale(1, 1), { TextXAlignment = Enum.TextXAlignment.Left })
				who.TextColor3 = Ui.Colors.Dim
			end
			if uid then
				local x = 0.5
				for _, action in actions do
					if action == "Kick" then
						local kick = button(row, "Kick", UDim2.new(1 / 6, -4, 1, 0), function()
							send({ action = "kick", target = uid })
						end)
						kick.Name = "Kick"
						kick.Position = UDim2.new(x, 4, 0, 0)
						x += 1 / 6
					elseif action == "Promote" then
						local lead = button(row, "Lead", UDim2.new(1 / 6, -4, 1, 0), function()
							send({ action = "promote", target = uid })
						end)
						lead.Name = "Promote"
						lead.Position = UDim2.new(x, 4, 0, 0)
						x += 1 / 6
					elseif action == "Mute" then
						local mute = button(
							row,
							if ReadyUpPanel.isMuted(uid) then "Unmute" else "Mute",
							UDim2.new(1 / 6, -4, 1, 0),
							function()
								ReadyUpPanel.setMuted(uid, not ReadyUpPanel.isMuted(uid))
								muteNote = true
								render()
							end
						)
						mute.Name = "Mute"
						mute.Position = UDim2.new(x, 4, 0, 0)
						x += 1 / 6
					end
				end
			end
		end
		if muteNote then
			add(label(parent, ReadyUpPanel.MuteHint, UDim2.new(1, -8, 0, 36), { TextColor3 = Ui.Colors.Dim }))
		end
		-- invite
		local seats = #view.roster < view.cap
		if view.isLeader and seats then
			local invite = button(
				parent,
				if inviting then "Hide invites" else "Invite",
				UDim2.new(1, -8, 0, touch),
				function()
					inviting = not inviting
					render()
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
						add(button(parent, `Invite {p.DisplayName}`, UDim2.new(1, -8, 0, touch), function()
							send({ action = "invite", target = p.UserId })
						end))
					end
				end
				add(button(parent, "Invite Roblox friends", UDim2.new(1, -8, 0, touch), function()
					local okCan, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, me)
					if okCan and can then
						pcall(SocialService.PromptGameInvite, SocialService, me)
					end
				end))
			end
		end
		-- status stays in the scrolling list in both layouts
		add(label(parent, ReadyUpPanel.statusText(view, mapName(view.mapId)), UDim2.new(1, -8, 0, 40), {
			Name = "Status",
		}))
		if inFooter then
			return -- Ready, Launch Now and Leave live in the pinned footer
		end
		local myReady = false
		for _, m in view.roster do
			if m.userId == me.UserId then
				myReady = m.ready
			end
		end
		local ready = button(parent, if myReady then "Not ready" else "Ready", UDim2.new(1, -8, 0, touch), function()
			send({ action = "ready", on = not myReady })
		end)
		ready.Name = "Ready"
		readyButton = ready
		if not myReady then
			accent(ready)
		end
		add(ready)
		if view.isLeader and view.state == "queue" and view.launchNowIn == 0 then
			local now = button(parent, "Launch Now", UDim2.new(1, -8, 0, touch), function()
				send({ action = "launch" })
			end)
			now.Name = "LaunchNow"
			accent(now)
			add(now)
		end
		if #view.roster > 1 then
			add(button(parent, "Leave party", UDim2.new(1, -8, 0, touch), function()
				send({ action = "leave" })
			end))
		end
	end

	local function buildFooter()
		Ui.clear(footer)
		readyButton = nil
		if view == nil then
			return
		end
		local names = ReadyUpPanel.footerButtons(view)
		local myReady = false
		for _, m in view.roster do
			if m.userId == me.UserId then
				myReady = m.ready
			end
		end
		local n = math.max(1, #names)
		for i, name in names do
			local width = UDim2.new(1 / n, -4, 1, 0)
			local at = UDim2.fromScale((i - 1) / n, 0)
			if name == "Ready" then
				local ready = button(footer, if myReady then "Not ready" else "Ready", width, function()
					send({ action = "ready", on = not myReady })
				end)
				ready.Name = "Ready"
				ready.Position = at
				readyButton = ready
				if not myReady then
					accent(ready)
				end
			elseif name == "Launch Now" then
				local now = button(footer, "Launch Now", width, function()
					send({ action = "launch" })
				end)
				now.Name = "LaunchNow"
				now.Position = at
				accent(now)
			elseif name == "Leave" then
				local leave = button(footer, "Leave party", width, function()
					send({ action = "leave" })
				end)
				leave.Name = "Leave"
				leave.Position = at
			end
		end
	end

	local function makeAdd()
		local order = 0
		return function(inst: GuiObject)
			order += 1
			inst.LayoutOrder = order
		end
	end

	render = function()
		readyButton = nil
		if selectedUid ~= nil then
			local stillThere = false
			for _, m in (view and view.roster) or {} do
				stillThere = stillThere or m.userId == selectedUid
			end
			if not stillThere then
				selectedUid = nil
			end
		end
		local focusReady = view ~= nil and view.mapId ~= nil and not hadMap
		hadMap = view ~= nil and view.mapId ~= nil
		if layout == "stacked" then
			Nav.rebuild(stacked, function()
				Ui.clear(stacked)
				local add = makeAdd()
				buildRealms(stacked, add) -- Realm and map cards first
				buildParty(stacked, add, true) -- then mode and fill, roster and status
			end)
			Nav.rebuild(footer, buildFooter)
		else
			Nav.rebuild(left, function()
				Ui.clear(left)
				buildRealms(left, makeAdd())
			end)
			Nav.rebuild(right, function()
				Ui.clear(right)
				buildParty(right, makeAdd(), false)
			end)
		end
		if focusReady and readyButton and panel.Visible and Device.isGamepad() then
			local target = readyButton
			task.defer(function()
				if panel.Visible then
					GuiService.SelectedObject = target
				end
			end)
		end
	end

	local function place()
		local w, h = Device.screen()
		local area = SafeArea.area(w, h, Device.margin())
		local nextLayout = ReadyUpPanel.layoutMode(area.w, area.h)
		local changed = nextLayout ~= layout
		layout = nextLayout
		local stackedLayout = layout == "stacked"
		left.Visible = not stackedLayout
		right.Visible = not stackedLayout
		stacked.Visible = stackedLayout
		footer.Visible = stackedLayout
		local r = Device.toSafeFrame(ReadyUpPanel.rect(w, h, Device.margin()))
		panel.Position = UDim2.fromOffset(r.x, r.y)
		panel.Size = UDim2.fromOffset(r.w, r.h)
		if changed and panel.Visible then
			render()
		end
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
				if ReadyUpPanel.defaultFocus(view) == "Ready" and readyButton then
					return readyButton
				end
				return Nav.first(stacked) or Nav.first(right) or Nav.first(left) or Nav.first(footer) or closeButton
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

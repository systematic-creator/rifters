--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("BaseRules"))
local PlotState = require(Shared:WaitForChild("PlotState"))
local BaseService = {}
local pads: { [number]: BasePart } = {}
local store: any
local saving: { [Player]: boolean } = {}

local function refresh(pad: BasePart, slot: number)
	local owner = pad:GetAttribute("ex_plot_owner")
	local player = if type(owner) == "number" then Players:GetPlayerByUserId(owner) else nil
	local profile = player and store.get(player)
	pad:SetAttribute(PlotState.Attribute, if profile then PlotState.encode(Rules.state(profile.base, slot)) else nil)
end

function BaseService.start(profileStore: any)
	store = profileStore
	-- PlotService starts first. Assignment and profile loading can finish in either order.
	local slots = workspace:WaitForChild("HubWorld"):WaitForChild("Homestead"):WaitForChild("Slots")
	for _, model in slots:GetChildren() do
		local slot = model:GetAttribute("ex_plot_slot")
		local pad = model:FindFirstChild("Base")
		if type(slot) == "number" and pad and pad:IsA("BasePart") then
			pads[slot] = pad
			pad:GetAttributeChangedSignal("ex_plot_owner"):Connect(function()
				refresh(pad, slot)
			end)
			refresh(pad, slot)
		end
	end
	store.onLoaded(function(player: Player)
		for slot, pad in pads do
			if pad:GetAttribute("ex_plot_owner") == player.UserId then
				refresh(pad, slot)
			end
		end
	end)
end

-- Called after RemoteArgs and the shared BaseAction throttle. The client never selects a pad.
function BaseService.handle(player: Player, profile: any, request: any): string
	local slot = player:GetAttribute("ex_plot_slot")
	if type(slot) ~= "number" then
		return "Stand near your own Rift Anchor."
	end
	local pad = pads[slot]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if
		not pad
		or pad:GetAttribute("ex_plot_owner") ~= player.UserId
		or not root
		or not root:IsA("BasePart")
		or not ((root.Position - pad.Position).Magnitude <= 18)
	then
		return "Stand near your own Rift Anchor."
	end
	if saving[player] then
		return "Your Realm is saving."
	end
	local result, text =
		Rules.apply(profile.base, request.action, request.id, profile.coins, profile.stash.scrap_metal or 0, slot)
	if not result then
		return text
	end
	profile.base = profile.base or {}
	profile.base.realm = result.realm
	profile.coins = result.coins
	profile.stash.scrap_metal = if result.scrap > 0 then result.scrap else nil
	if profile.loadout.scrap_metal then
		profile.loadout.scrap_metal = if result.scrap > 0
			then math.min(profile.loadout.scrap_metal, result.scrap)
			else nil
	end
	refresh(pad, slot)
	saving[player] = true
	local saved = store.save(player)
	saving[player] = nil
	return if saved then text else "Realm updated. Save pending."
end
return BaseService

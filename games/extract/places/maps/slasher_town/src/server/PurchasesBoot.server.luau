--!strict
-- Premium purchases (OT-418, spec 11 B2): starts the shared receipt handler on this server.
-- A receipt is saved to the player's purchase inbox in the same profile write as the receipt
-- record (Purchases, OT-417); nothing opens and play is not interrupted. Every product stays
-- disabled by its PremiumConfig flag until sys_owner approves it, so no prompt can sell one.
-- Optional: a failure is logged and never stops the place from starting.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local ok, err = pcall(function()
	local Framework = ServerScriptService:WaitForChild("Framework")
	local Purchases = require(Framework:WaitForChild("Purchases")) :: any
	local PremiumConfig = require(Framework:WaitForChild("PremiumConfig")) :: any
	local ProfileStore = require(Framework:WaitForChild("ProfileStore")) :: any
	Purchases.start({
		marketplace = MarketplaceService,
		players = Players,
		profileStore = ProfileStore,
		config = PremiumConfig,
		universeId = game.GameId,
		clock = {
			Now = function(_self: any): number
				return os.time()
			end,
		},
	})
end)
if not ok then
	warn(`[EX] purchases failed: {err}`)
end

--!strict
-- Server-only tag definitions and assignments. This module lives under
-- the server tree so these tags never reach a client through a shared
-- module. Pure data: no requires.
return {
	families = {
		internal = { label = "Internal", order = 13, types = { "enemy", "item" } },
	},
	tags = {
		["internal.noncounting"] = {
			label = "Noncounting",
			description = "Never counts toward a goal or a codex entry.",
			types = { "enemy" },
			consumers = { "quest_goal", "codex" },
			status = "active",
		},
		["internal.no_exchange"] = {
			label = "No Exchange",
			description = "Never offered to the exchange.",
			types = { "item" },
			consumers = { "exchange" },
			status = "active",
		},
	},
	assign = {
		enemy = {
			training_dummy = { tags = { "internal.noncounting" } },
		},
		item = {
			-- spec 01 section 3.3: quest items never reach the exchange.
			quest_item = { tags = { "internal.no_exchange" } },
		},
	},
}

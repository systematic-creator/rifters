--!strict
-- Reviewed allowlist of ItemDb ids that may lack a PNG and an ItemIcons.files
-- entry until the lead uploads and records the art (OT-082).
-- Add an id only in a reviewed change; do not skip items inline in tests.
-- Empty this list when the icons land.
return {
	"quest_item", -- OT-140: the marked parcel keeps its initials until its icon lands
	-- OT-176: base components and genre essences (icons for the lead's generator)
	"plastic",
	"glass",
	"lumber",
	"wire",
	"rubber",
	"leather",
	"paper",
	"mech_parts",
	"chemicals",
	"precious_metal",
	"essence_lantern_ash",
	"essence_brass",
	"essence_cell",
	"essence_putty",
	"essence_rune_dust",
	-- OT-182: cartoon loot pack (icons for the lead's generator)
	"rubber_duck",
	"party_popper",
	"wind_up_key",
	"patchwork_plush",
	"coil_spring",
	"golden_kazoo",
	"ringmaster_figurine",
	"gumball_machine",
} :: { string }

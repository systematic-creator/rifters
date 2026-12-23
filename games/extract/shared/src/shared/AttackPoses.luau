--!strict
-- Root-space offsets in studs and degrees. The default carries all the
-- independently jointed details (eyes, hats, etc.) with the silhouette.
export type Offset = { number }
export type Frame = { [string]: Offset }
export type Set = { windup: Frame, strike: Frame, recovery: Frame }

local function frame(y: number, z: number, pitch: number, groups: { [string]: Offset }?): Frame
	local result: Frame = { ["*"] = { 0, y, z, pitch, 0 } }
	if groups then
		for names, offset in groups do
			for name in string.gmatch(names, "%S+") do
				result[name .. "Joint"] = offset
			end
		end
	end
	return result
end

local function pose(windup: Frame, strike: Frame, recovery: Frame): Set
	return { windup = windup, strike = strike, recovery = recovery }
end

-- Each arm group includes the hand and anything in its grip.
local left = "ArmL HandL LanternHandle lantern"
local right = "ArmR HandR"
-- The pick turns in the raised hand, then leads the chop.
local pick = "pickaxe PickaxeHead"
local face = "Head Beak Comb Eye-1 Eye1"
local rest = { 0, 0, 0, 0, 0 }
local feet = "FootL FootR"
-- Cartoon rigs use rigid parts. Their local visual poses also use a sixth
-- channel for yaw and a seventh for vertical spring scale, when supplied.
local function toyFrame(body: Offset, groups: { [string]: Offset }): Frame
	local result = frame(body[2], body[3], body[4], groups)
	result["*"] = body
	return result
end

local mayorKey = "Weapon KeyLoopL KeyLoopR"
local mayorShoes = "LegL LegR ShoeL ShoeR"
local jackBox = "Box BoxTrim BoxDiamond Crank CrankGrip"
local jackTop = "Body Collar Button1 Button2 Head Eye Mouth CheekL CheekR Cap BellL BellR"
local jackLeft = "SpringArmL HandL"
local jackRight = "SpringArmR HandR"

local sets: { [string]: { [string]: Set } } = {
	gremlin = {
		steal = pose(
			frame(-0.12, 0.15, 8, { [right] = { 0.14, 0.08, 0.35, -25, 15 } }),
			frame(0, -0.36, -14, { [right] = { -0.18, 0.4, -1, 65, -12 } }),
			frame(0.34, 0.44, 10, { [right] = { -0.34, 0.48, 0, 40, -14 } })
		),
	},
	hollowed = {
		grab = pose(
			frame(0, 0.1, 6, { [left] = { -0.82, 0.52, 0, 12, -56 }, [right] = { 0.82, 0.52, 0, 12, 56 } }),
			frame(0, -0.42, -14, { [left] = { 0.52, 0.86, -1.54, 74, 0 }, [right] = { -0.52, 0.86, -1.54, 74, 0 } }),
			frame(0, -0.16, -7, { [left] = { 0.22, 0.38, -0.92, 42, 0 }, [right] = { -0.22, 0.38, -0.92, 42, 0 } })
		),
	},
	thornling = {
		dart = pose(
			frame(-0.22, 0.28, -8, { ["RootWest RootEast RootRear RootWestFork RootRearFork"] = rest }),
			frame(0.2, -0.84, 6),
			frame(0.04, -0.32, -10)
		),
	},
	glimmer = {
		drain = pose(
			frame(-0.12, 0.1, 0, { VeilFinEast = { -0.14, -0.12, 0, 0, -20 }, VeilFinWest = { 0.14, -0.12, 0, 0, 20 } }),
			frame(0.18, -0.22, 0, {
				VeilFinEast = { 0.22, 0.2, -0.22, 0, 24 },
				VeilFinWest = { -0.22, 0.2, -0.22, 0, -24 },
				CrownVeil = {
					0,
					0.32,
					-0.22,
					0,
					0,
				},
			}),
			frame(-0.06, -0.08, 6)
		),
	},
	prospector_husk = {
		pickaxe_swing = pose(
			frame(0, 0.08, 7, { [right] = { 0, 1.28, -0.42, 148, 0 }, [pick] = { 0, 2.16, -0.71, 12, 0 } }),
			frame(0, -0.18, -12, { [right] = { 0, 0.24, -0.62, 48, 0 }, [pick] = { 0, 0.07, -1.65, -74, 0 } }),
			frame(0, -0.12, -8, { [right] = { 0, 0.08, -0.36, 24, 0 }, [pick] = { 0, 0.04, -0.99, -40, 0 } })
		),
	},
	dust_coyote = {
		pounce = pose(
			frame(-0.18, 0.18, -12, { ["LegFL LegFR LegBL LegBR"] = rest }),
			frame(0.46, -0.76, 12, { ["LegFL LegFR"] = { 0, 0.7, -1.04, 58, 0 } }),
			frame(0.12, -0.48, -12)
		),
	},
	jelly_heckler = {
		bounce = pose(
			frame(-0.28, 0, 0, { [feet] = rest, NubL = { -0.18, -0.24, 0, 0, 0 }, NubR = { 0.18, -0.24, 0, 0, 0 } }),
			frame(-0.34, -0.48, -18, { [feet] = { 0, 0, -0.48, 0, 0 } }),
			frame(0.38, -0.16, 10)
		),
	},
	clockwork_chick = {
		peck = pose(
			frame(0.08, 0.08, 22, { [feet] = rest }),
			frame(0, -0.16, -28, { [face] = { 0, -0.08, -0.32, -48, 0 }, [feet] = rest }),
			frame(0.06, 0, 12)
		),
	},
	windup_mayor = {
		toy_lunge = pose(
			toyFrame({ 0, -0.08, 0.12, 10, -8, -14 }, {
				[mayorShoes] = rest,
				[mayorKey] = { 0, 0, 0, 0, 148 },
			}),
			toyFrame({ 0, 0.05, -0.42, -15, 9, 5 }, {
				[mayorShoes] = { 0, 0, -0.24, 0, 0 },
				[mayorKey] = { 0, 0, 0, 0, 38 },
			}),
			toyFrame({ 0, -0.14, -0.08, 7, -7, 0 }, {
				[mayorShoes] = rest,
			})
		),
	},
	jack_in_the_box = {
		pop_swipe = pose(
			frame(-0.82, 0.08, 0, {
				[jackBox] = rest,
				[jackTop] = { 0, -0.94, 0.1, 4, 0 },
				[jackLeft] = { 0.15, -0.67, 0.1, 0, -15 },
				[jackRight] = { -0.15, -0.67, 0.1, 0, 15 },
				BellowsLow = { 0, -0.08, 0, 0, 0, 0, 0.68 },
				BellowsHigh = { 0, -0.28, 0, 0, 0, 0, 0.58 },
				Weapon = { 0, 0, 0, -13, 0 },
			}),
			frame(0.62, -0.28, 0, {
				[jackBox] = rest,
				[jackTop] = { 0.07, 0.66, -0.35, -9, -6, 8 },
				[jackLeft] = { 0.03, 0.53, -0.29, -9, 15, 10 },
				[jackRight] = { -0.05, 0.58, -0.58, -24, -38, 33 },
				BellowsLow = { 0, 0.16, 0, 0, 0, 0, 1.35 },
				BellowsHigh = { 0, 0.38, -0.08, 0, 0, 0, 1.48 },
				Weapon = { 0, 0, 0, 12, 0 },
			}),
			frame(-0.34, -0.04, 0, {
				[jackBox] = rest,
				[jackTop] = { 0, -0.35, 0.03, 4, 4 },
				[jackLeft] = { 0, -0.28, 0, 0, -8 },
				[jackRight] = { 0, -0.28, -0.05, -4, 8 },
				BellowsLow = { 0, -0.04, 0, 0, 0, 0, 0.84 },
				BellowsHigh = { 0, -0.13, 0, 0, 0, 0, 0.76 },
				Weapon = { 0, 0, 0, -5, 0 },
			})
		),
	},
	training_dummy = {
		slow_grab = pose(
			frame(0, 0, 0, { ["Arm-1 Arm1"] = { 0, 0.18, -0.5, 40, 0 } }),
			frame(0, 0, 0, { ["Arm-1 Arm1"] = { 0, 0.74, -0.76, 90, 0 } }),
			frame(0, 0, 0, { ["Arm-1 Arm1"] = { 0, 0.52, -0.68, 70, 0 } })
		),
	},
}
-- OT-282 (D168): the region bosses of Lantern's Rest and the Rust Lands. Killer rigs weld every
-- part to the root; EnemyAttackAnim turns those welds into client-only joints named
-- "<part>Joint", so the groups below are part names. Every killer holds its weapon in the right
-- hand, so the right group carries the hand and every weapon part with the arm.
local killerRight =
	"ArmR HandR CuffR FingersR WeaponHandle Weapon WeaponGuard WeaponSpine HookCurve HookTip Ribbon BloomA"
local killerLeft = "ArmL HandL CuffL FingersL"
sets.thornmother = {
	-- rears back with both arms up, then slams the roots down in front of her
	root_slam = pose(
		frame(0.35, 0.5, 16, { [killerRight] = { 0, 0.8, 0.4, 160, -10 }, [killerLeft] = { 0, 0.8, 0.4, 160, 10 } }),
		frame(-0.5, -1, -24, { [killerRight] = { 0, -0.2, -1.4, 80, -6 }, [killerLeft] = { 0, -0.2, -1.4, 80, 6 } }),
		frame(-0.25, -0.5, -12, { [killerRight] = { 0, 0, -0.8, 45, 0 }, [killerLeft] = { 0, 0, -0.8, 45, 0 } })
	),
}
sets.phantom_bride = {
	-- draws the bouquet back, then reaches out in a long lunge
	reach = pose(
		frame(0.1, 0.3, 10, { [killerRight] = { 0, 0.2, 0.5, -30, 0 } }),
		frame(0, -1.2, -18, { [killerRight] = { 0, 0.6, -1.4, 95, 0 }, [killerLeft] = { 0, 0.3, -0.9, 70, 0 } }),
		frame(0, -0.5, -8, { [killerRight] = { 0, 0.2, -0.6, 40, 0 } })
	),
}
sets.masked_slasher = {
	-- crouches with the blade raised high, dashes, then staggers upright
	lunge = pose(
		frame(-0.35, 0.25, 6, { [killerRight] = { 0, 1, 0.3, 170, 0 } }),
		frame(-0.1, -0.9, -20, { [killerRight] = { 0, 0.1, -1.1, 60, 0 } }),
		frame(0.15, -0.3, -6, { [killerRight] = { 0, -0.1, -0.4, 20, 0 } })
	),
}
sets.carnival_clown = {
	-- winds the mallet up and out to the side, then swipes across
	swipe = pose(
		frame(0, 0.1, 4, { [killerRight] = { 0.4, 0.8, 0.4, 120, 40 } }),
		frame(0, -0.5, -10, { [killerRight] = { -1.2, 0.4, -1, 85, -50 } }),
		frame(0, -0.2, -4, { [killerRight] = { -0.6, 0.1, -0.5, 40, -25 } })
	),
}
sets.killer_doll = {
	-- tips back with the scissors open, then snaps forward
	snip = pose(
		frame(-0.15, 0.2, 10, { [killerRight] = { 0, 0.15, 0.2, 30, 0 }, [killerLeft] = { 0, 0.15, 0.2, 30, 0 } }),
		frame(0, -0.6, -22, { [killerRight] = { 0, 0.3, -0.5, 85, 0 }, [killerLeft] = { 0, 0.3, -0.5, 85, 0 } }),
		frame(0.05, -0.2, -8)
	),
}
sets.butcher = {
	-- lowers his shoulders with the cleaver drawn back, then charges in heavy
	heavy_charge = pose(
		frame(-0.7, 0.3, -12, { [killerRight] = { 0, 0.6, 0.6, -35, 0 }, [killerLeft] = { 0, 0, 0.3, -20, 0 } }),
		frame(-0.4, -1.4, -26, { [killerRight] = { 0, 0.8, -1.8, 95, 0 }, [killerLeft] = { 0, 0.2, -0.8, 40, 0 } }),
		frame(0.2, -0.6, -8, { [killerRight] = { 0, 0.2, -0.6, 30, 0 } })
	),
}
sets.shade = {
	-- lifts a long pale arm out wide, then sweeps it across
	pale_swipe = pose(
		frame(0, 0.2, 6, { [killerRight] = { 0.6, 0.6, 0.4, 100, 60 } }),
		frame(0, -0.5, -10, { [killerRight] = { -1.4, 0.5, -1, 90, -60 } }),
		frame(0, -0.2, -4, { [killerRight] = { -0.7, 0.2, -0.5, 45, -30 } })
	),
}
sets.trapper = {
	-- draws the hook back behind him, then swings it through
	hook = pose(
		frame(0, 0.15, 10, { [killerRight] = { 0.2, 0.8, 0.9, -60, 10 } }),
		frame(0, -0.6, -14, { [killerRight] = { -0.4, 0.6, -1.2, 110, -20 } }),
		frame(0, -0.25, -6, { [killerRight] = { -0.2, 0.2, -0.6, 50, -10 } })
	),
}

local fallback: { [string]: Set } = {
	bite = sets.thornling.dart,
	grab = sets.training_dummy.slow_grab,
	slam = sets.jelly_heckler.bounce,
	drain = sets.glimmer.drain,
	steal = sets.gremlin.steal,
}
local AttackPoses = { sets = sets }
function AttackPoses.get(enemy: string, id: string, kind: string): Set?
	local attacks = sets[enemy]
	return (attacks and attacks[id]) or fallback[kind]
end
return AttackPoses

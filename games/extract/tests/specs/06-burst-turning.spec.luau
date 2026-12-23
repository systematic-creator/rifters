-- Tests: burst turning
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local Config = _ExtractTestCtx.Config
	local KILLERS_DIR = _ExtractTestCtx.KILLERS_DIR
	local KillerBrain = _ExtractTestCtx.KillerBrain
	local KillerSchema = _ExtractTestCtx.KillerSchema
	local Sounds = _ExtractTestCtx.Sounds
	local abilityIds = _ExtractTestCtx.abilityIds
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local loadModule = _ExtractTestCtx.loadModule
	local slasher = _ExtractTestCtx.slasher
	local test = _ExtractTestCtx.test

	print("burst turning")

	local function slasherWith(edit: (any) -> ()): (boolean, { string })
		local k = loadModule(KILLERS_DIR .. "/masked_slasher.luau")
		edit(k)
		return KillerSchema.validate(k, abilityIds, Sounds)
	end

	test("KillerSchema.SprintSpeed matches Config.SprintSpeed", function()
		eq(KillerSchema.SprintSpeed, Config.SprintSpeed, "sprint speed")
	end)

	test("bursts above sprint speed need a turn-rate limit", function()
		check(slasher.abilities[1].speed > Config.SprintSpeed, "the slasher burst stays faster than a sprint")
		check(type(slasher.movement.burstTurnRate) == "number", "the slasher has a burst turn rate")
		check(not (slasherWith(function(k)
			k.movement.burstTurnRate = nil
		end)), "a fast burst without burstTurnRate is rejected")
		check((slasherWith(function(k)
			k.movement.burstTurnRate = nil
			k.abilities[1].speed = Config.SprintSpeed - 1
		end)), "a burst below sprint speed needs no turn limit")
		check(not (slasherWith(function(k)
			k.movement.burstTurnRate = 720
		end)), "turn rate too high to juke")
		check(not (slasherWith(function(k)
			k.abilities[1].speed = 60
		end)), "burst speed above 40")
	end)

	test("turnToward: limited turning, exact when close", function()
		local x, z = KillerBrain.turnToward(0, -1, 1, 0, math.rad(9)) -- target 90 degrees right
		local angle = math.deg(math.acos(math.clamp(x * 0 + z * -1, -1, 1)))
		check(math.abs(angle - 9) < 1e-6, "turns exactly the max step, got " .. angle)
		check(math.abs(x * x + z * z - 1) < 1e-9, "unit length")
		x, z = KillerBrain.turnToward(0, -1, 0.05, -1, math.rad(9))
		local l = math.sqrt(0.05 * 0.05 + 1)
		check(math.abs(x - 0.05 / l) < 1e-9 and math.abs(z + 1 / l) < 1e-9, "small turns are exact")
		x, z = KillerBrain.turnToward(0, -1, -1, 0, math.rad(9))
		check(x < 0, "turns left for a target on the left")
		x, z = KillerBrain.turnToward(1, 0, 0, 0, 0.1)
		check(x == 1 and z == 0, "zero desired keeps the heading")
		x, z = KillerBrain.turnToward(0, 0, 0, 3, 0.1)
		check(x == 0 and z == 1, "no heading takes the desired direction")
	end)

	test("a sharp turn shakes off the slasher's burst (juke)", function()
		local burst = slasher.abilities[1]
		local rate = math.rad(slasher.movement.burstTurnRate)
		-- turning radius of the burst: v / omega. A sprinting survivor turns on the spot.
		local radius = burst.speed / rate
		check(radius >= 12, "burst turning radius at least 12 studs, got " .. radius)
		-- simulate a juke: the killer bursts at a survivor 6 studs ahead, who cuts back at
		-- 135 degrees (past the killer's side) at sprint speed
		local function chase(turnRate: number): number
			local kx, kz, hx, hz = 0, 6, 0, -1
			local sx, sz = 0, 0
			local a = math.rad(135)
			local vx, vz = math.sin(a) * Config.SprintSpeed, -math.cos(a) * Config.SprintSpeed
			local dt = 0.1
			for _ = 1, math.floor(burst.duration / dt) do
				sx += vx * dt
				sz += vz * dt
				hx, hz = KillerBrain.turnToward(hx, hz, sx - kx, sz - kz, turnRate * dt)
				kx += hx * burst.speed * dt
				kz += hz * burst.speed * dt
			end
			return math.sqrt((sx - kx) ^ 2 + (sz - kz) ^ 2)
		end
		local limited, unlimited = chase(rate), chase(math.huge)
		check(unlimited < slasher.attacks[1].triggerRange, "without a limit the burst keeps up: " .. unlimited)
		check(limited > 15, "with the limit the burst overshoots: " .. limited)
	end)
end

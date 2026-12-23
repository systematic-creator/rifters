-- Tests: anti-cheat movement rules
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local AntiCheatRules = _ExtractTestCtx.AntiCheatRules
	local Config = _ExtractTestCtx.Config
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local roblox = _ExtractTestCtx.roblox
	local test = _ExtractTestCtx.test

	print("anti-cheat movement rules")

	local ACM = Config.AntiCheat
	local GRAVITY = 196.2
	local JUMP_V = math.sqrt(2 * GRAVITY * 7.2) -- default JumpHeight 7.2

	test("AntiCheatRules.airborneTooLong + hoverStep: hover flagged, jumps and falls pass", function()
		local function hoverAfter(seq: { { any } }): number
			local air = 0
			for _, s in seq do
				air = AntiCheatRules.hoverStep(air, s[1], s[2], s[3], ACM.HoverVerticalSpeed)
			end
			return air
		end
		local function flagged(air: number): boolean
			return AntiCheatRules.airborneTooLong(air, ACM.MaxJumpAirSeconds, ACM.FlySlack)
		end
		-- a normal jump sampled every 0.05 s: only the apex is in the hover band
		local jump = {}
		local t = 0
		while t < 2 * JUMP_V / GRAVITY do
			table.insert(jump, { 0.05, true, JUMP_V - GRAVITY * t })
			t += 0.05
		end
		check(not flagged(hoverAfter(jump)), "a normal jump")
		check(hoverAfter(jump) < 0.2, "a jump spends under 0.2 s in the hover band")
		-- falling: vy grows fast
		local fall = {}
		for i = 1, 12 do
			table.insert(fall, { 0.25, true, -GRAVITY * i * 0.25 })
		end
		check(not flagged(hoverAfter(fall)), "a long fall")
		check(not flagged(hoverAfter({ { 0.25, false, 0 }, { 10, false, 0 } })), "standing for 10 s")
		check(not flagged(ACM.MaxJumpAirSeconds + ACM.FlySlack), "exactly at the limit")
		-- a lag spike: one long dt while airborne at the apex, then the fall resumes
		check(not flagged(hoverAfter({ { 0.25, true, 1 }, { 0.25, true, -30 } })), "apex then fall")
		-- hovering and flying level
		local hover = {}
		for _ = 1, 16 do
			table.insert(hover, { 0.25, true, 0.3 })
		end
		check(flagged(hoverAfter(hover)), "hovering 4 s")
		check(flagged(hoverAfter({ { 3.5, true, -1 } })), "a 3.5 s level glide")
		check(flagged(4), "4 s airborne level")
		eq(AntiCheatRules.hoverStep(5, 0.25, false, 0, ACM.HoverVerticalSpeed), 0, "landing resets")
		eq(AntiCheatRules.hoverStep(5, 0.25, true, -20, ACM.HoverVerticalSpeed), 0, "falling resets")
	end)

	test("AntiCheatRules.verticalTooFast: flying up flagged, jumps, ledges, stairs and falls pass", function()
		local function bad(dy: number, s: number): boolean
			return AntiCheatRules.verticalTooFast(dy, s, ACM.MaxJumpRise, ACM.VerticalSlack)
		end
		check(not bad(7.2, 0.25), "a jump's full rise in one sample")
		check(not bad(7.2 + 2.5, 0.5), "a jump onto a ledge")
		check(not bad(20 * 0.7, 1), "stairs at sprint speed for a second (45 degrees)")
		check(not bad(14, 1), "climbing a ladder for a second")
		check(not bad(-30, 0.5), "falling from the carnival roof")
		check(not bad(0, 0), "standing still, no time")
		check(not bad(12, 0.25), "a jump onto a 4.8 stud box (rise counted with slack)")
		check(bad(60, 1), "flying up 60 studs in a second")
		check(bad(40, 0.25), "teleporting 40 studs up")
		check(bad(16, 0.1), "16 studs up in a tenth of a second")
		check(bad(50, 1.5), "a slow fly up 50 studs")
	end)

	test("AntiCheatRules.teleportJump: jumps flagged, lag and falls pass", function()
		local V3 = roblox.Vector3.new
		local function bad(dist: number, s: number): boolean
			return AntiCheatRules.teleportJump(dist, s, ACM.TeleportMaxSpeed)
		end
		check(not bad(20 * 0.25, 0.25), "a sprint sample")
		check(not bad(24, 2.25), "a lag spike: frozen 2 s, then caught up")
		check(not bad(60, 3), "a long server hitch")
		check(not bad(0, 0), "no movement, no time")
		eq(AntiCheatRules.jumpDistance(V3(0, 40, 0), V3(3, 3, 0)), 3, "a fall from a roof counts only the horizontal")
		check(not bad(AntiCheatRules.jumpDistance(V3(0, 40, 0), V3(3, 3, 0)), 0.25), "falling from the roof")
		eq(AntiCheatRules.jumpDistance(V3(0, 0, 0), V3(3, 4, 4)), 9, "horizontal 5 + rise 4")
		check(bad(80, 0.25), "80 studs in one sample")
		check(bad(400, 1), "across the map in a second")
		check(bad(30, 0.25), "30 studs in a quarter second (120 studs/s)")
		check(bad(1, 0), "moving with no time passing")
		check(bad(AntiCheatRules.jumpDistance(V3(0, 3, 0), V3(0, 53, 0)), 0.25), "50 studs straight up")
	end)

	test("AntiCheatRules.sprintWithoutStamina: flagged only when the bar is empty", function()
		local tol = ACM.SprintStaminaTolerance
		local function bad(speed: number, walk: number, empty: boolean): boolean
			return AntiCheatRules.sprintWithoutStamina(speed, walk, empty, tol)
		end
		check(not bad(Config.SprintSpeed, Config.SprintSpeed, false), "a sprint with stamina")
		check(not bad(Config.SprintSpeed, Config.SprintSpeed, true), "the window still holds the sprint speed")
		check(not bad(Config.WalkSpeed, Config.WalkSpeed, true), "walking with an empty bar")
		check(not bad(Config.WalkSpeed * 1.3, Config.WalkSpeed, true), "a small physics push")
		check(not bad(Config.SprintSpeed, Config.WalkSpeed, false), "stamina left (not this rule)")
		check(not bad(0, Config.WalkSpeed, true), "standing still")
		check(bad(Config.SprintSpeed, Config.WalkSpeed, true), "sprinting with an empty bar")
		check(bad(Config.WalkSpeed * tol + 0.1, Config.WalkSpeed, true), "just over the tolerance")
		check(bad(30, Config.WalkSpeed, true), "a speed hack with an empty bar")
		check(not bad(Config.WalkSpeed * tol, Config.WalkSpeed, true), "exactly at the tolerance")
	end)

	-- The simulator: the same order of checks as AntiCheat.step (teleport, fly, rise, speed,
	-- sprint), with the server values given per sample. Returns the flags raised.
	type Sample = {
		t: number,
		pos: any,
		vy: number?,
		air: boolean?,
		walk: number?, -- server WalkSpeed (default WalkSpeed)
		stamina: number?,
		supported: boolean?, -- something under the root (ledge hang)
		grace: boolean?, -- inside the spawn grace (allowTeleport)
	}
	local function simulate(samples: { Sample }): { string }
		local flags: { string } = {}
		local tr = {
			samples = {} :: { any },
			strikes = 0,
			maxSpeedSeen = 0,
			maxSpeedAt = 0,
			hover = 0,
			lastMovedAt = 0,
			sprintStrikes = 0,
		}
		local function reset(now: number)
			tr.samples = {}
			tr.strikes = 0
			tr.hover = 0
			tr.sprintStrikes = 0
			tr.lastMovedAt = now
		end
		for _, s in samples do
			local now = s.t
			if s.grace then
				reset(now)
				continue
			end
			local walk = s.walk or Config.WalkSpeed
			if walk >= tr.maxSpeedSeen or now - tr.maxSpeedAt > ACM.SpeedWindow then
				tr.maxSpeedSeen = walk
				tr.maxSpeedAt = now
			end
			local prev = tr.samples[#tr.samples]
			if prev then
				local jump = AntiCheatRules.jumpDistance(prev.pos, s.pos)
				if AntiCheatRules.teleportJump(jump, now - tr.lastMovedAt, ACM.TeleportMaxSpeed) then
					table.insert(flags, "teleport")
					reset(now)
					continue
				end
			end
			if not prev or (s.pos - prev.pos).Magnitude > 0.05 then
				tr.lastMovedAt = now
			end
			tr.hover = AntiCheatRules.hoverStep(
				tr.hover,
				if prev then now - prev.t else 0,
				s.air == true,
				s.vy or 0,
				ACM.HoverVerticalSpeed
			)
			if AntiCheatRules.airborneTooLong(tr.hover, ACM.MaxJumpAirSeconds, ACM.FlySlack) then
				if s.supported then
					tr.hover = 0
				else
					table.insert(flags, "fly")
					reset(now)
					continue
				end
			end
			table.insert(tr.samples, { t = now, pos = s.pos })
			while #tr.samples > 1 and now - tr.samples[1].t > ACM.SpeedWindow do
				table.remove(tr.samples, 1)
			end
			local first = tr.samples[1]
			local elapsed = now - first.t
			if AntiCheatRules.verticalTooFast(s.pos.Y - first.pos.Y, elapsed, ACM.MaxJumpRise, ACM.VerticalSlack) then
				table.insert(flags, "fly")
				reset(now)
				continue
			end
			if elapsed >= ACM.SpeedWindow * 0.75 then
				local speed = AntiCheatRules.horizontalSpeed(first.pos, s.pos, elapsed)
				local empty = s.stamina ~= nil and s.stamina < Config.StaminaMinToSprint
				if AntiCheatRules.sprintWithoutStamina(speed, tr.maxSpeedSeen, empty, ACM.SprintStaminaTolerance) then
					tr.sprintStrikes += 1
					if tr.sprintStrikes == ACM.SprintStrikesBeforeFlag then
						table.insert(flags, "sprint_no_stamina")
					end
				else
					tr.sprintStrikes = 0
				end
				if AntiCheatRules.tooFast(speed, tr.maxSpeedSeen, ACM.SpeedTolerance, ACM.SpeedSlack) then
					tr.strikes += 1
					if tr.strikes >= ACM.StrikesBeforeCorrect then
						table.insert(flags, "speed")
						reset(now)
					end
				else
					tr.strikes = 0
				end
			end
		end
		return flags
	end

	-- Sequence builders (dt = SampleSeconds, y = 3 on the ground).
	local SAMPLE = ACM.SampleSeconds
	local function run(seq: { Sample }, seconds: number, step: (t: number, i: number) -> Sample)
		local i = 0
		local t0 = if #seq > 0 then seq[#seq].t else 0
		while i * SAMPLE < seconds - 1e-9 do
			i += 1
			local s = step(t0 + i * SAMPLE, i)
			s.t = t0 + i * SAMPLE
			table.insert(seq, s)
		end
		return seq[#seq].pos
	end

	test("movement rules: a normal raid never raises a flag", function()
		local V3 = roblox.Vector3.new
		local seq: { Sample } = {}
		-- spawn (server teleport, inside the grace), then walk 6 s
		table.insert(seq, { t = 0, pos = V3(0, 3, -178), grace = true })
		table.insert(seq, { t = 0.25, pos = V3(500, 3, 500), grace = true }) -- respawn far away, still in grace
		local p = V3(500, 3, 500)
		p = run(seq, 6, function(_, i)
			return { t = 0, pos = p + V3(0, 0, Config.WalkSpeed * SAMPLE * i), stamina = 6 }
		end)
		-- sprint until the bar is empty (6 s), the server drops to walk speed
		local q = p
		p = run(seq, 6, function(_, i)
			local st = math.max(0, 6 - i * SAMPLE)
			return {
				t = 0,
				pos = q + V3(Config.SprintSpeed * SAMPLE * i, 0, 0),
				walk = Config.SprintSpeed,
				stamina = st,
			}
		end)
		-- the sprint toggle boundary: the client keeps sprint speed for one more sample
		q = p
		p = run(seq, 0.25, function()
			return { t = 0, pos = q + V3(Config.SprintSpeed * SAMPLE, 0, 0), walk = Config.WalkSpeed, stamina = 0 }
		end)
		-- walking with an empty bar for 4 s
		q = p
		p = run(seq, 4, function(_, i)
			return { t = 0, pos = q + V3(Config.WalkSpeed * SAMPLE * i, 0, 0), stamina = math.min(6, 0.75 * i * SAMPLE) }
		end)
		-- jump three times while walking
		for _ = 1, 3 do
			q = p
			p = run(seq, 1, function(_, i)
				local tt = i * SAMPLE
				local up = math.max(0, JUMP_V * tt - GRAVITY * tt * tt / 2)
				local air = up > 0
				return {
					t = 0,
					pos = q + V3(Config.WalkSpeed * tt, up, 0),
					vy = if air then JUMP_V - GRAVITY * tt else 0,
					air = air,
					stamina = 3,
				}
			end)
		end
		-- climb stairs to a roof (4 s at 45 degrees, ~34 studs up), then walk off the edge and fall
		q = p
		p = run(seq, 4, function(_, i)
			local d = Config.WalkSpeed * SAMPLE * i
			return { t = 0, pos = q + V3(d * 0.7, d * 0.7, 0), stamina = 4 }
		end)
		q = p
		check(q.Y > 30, "the roof is 30+ studs up")
		p = run(seq, 1, function(_, i)
			local tt = i * SAMPLE
			local y = math.max(3, q.Y - GRAVITY * tt * tt / 2)
			return {
				t = 0,
				pos = V3(q.X + Config.WalkSpeed * tt, y, q.Z),
				vy = if y > 3 then -GRAVITY * tt else 0,
				air = y > 3,
				stamina = 5,
			}
		end)
		-- a lag spike: frozen 1 s, then caught up in one sample. (A longer catch-up can trip the
		-- existing speed rule, which averages over SpeedWindow; the new rules time from the last
		-- move instead, see the 2 s case below.)
		q = p
		p = run(seq, 1, function()
			return { t = 0, pos = q, stamina = 6 }
		end)
		q = p
		p = run(seq, 0.25, function()
			return { t = 0, pos = q + V3(Config.WalkSpeed * 1.25, 0, 0), stamina = 6 }
		end)
		-- hang on a ledge for 4 s (airborne to the humanoid, but supported)
		q = p
		p = run(seq, 4, function()
			return { t = 0, pos = q, air = true, vy = 0, supported = true, stamina = 6 }
		end)
		-- stand in the extract zone for 12 s
		q = p
		run(seq, 12, function()
			return { t = 0, pos = q, stamina = 6 }
		end)
		local flags = simulate(seq)
		eq(#flags, 0, "flags: " .. table.concat(flags, ", "))
		check(#seq > 150, "a long sequence: " .. #seq)
		-- a 2 s lag spike: no new-rule flag (teleport, fly, sprint); only the existing speed rule
		-- may correct the catch-up (docs/anticheat.md)
		local lag: { Sample } = { { t = 0, pos = V3(0, 3, 0) } }
		run(lag, 2, function()
			return { t = 0, pos = V3(0, 3, 0) }
		end)
		run(lag, 0.25, function()
			return { t = 0, pos = V3(Config.WalkSpeed * 2.25, 3, 0) }
		end)
		for _, f in simulate(lag) do
			eq(f, "speed", "a 2 s lag spike trips no new rule")
		end
	end)

	test("movement rules: cheats are caught in a sequence", function()
		local V3 = roblox.Vector3.new
		local function only(seq: { Sample }): string
			return table.concat(simulate(seq), ",")
		end
		local hover: { Sample } = { { t = 0, pos = V3(0, 3, 0) } }
		run(hover, 5, function()
			return { t = 0, pos = V3(0, 30, 0), air = true, vy = 0 }
		end)
		check(string.find(only(hover), "fly", 1, true) ~= nil, "hovering 27 studs up: " .. only(hover))
		local glide: { Sample } = { { t = 0, pos = V3(0, 20, 0) } }
		run(glide, 5, function(_, i)
			return { t = 0, pos = V3(Config.WalkSpeed * SAMPLE * i, 20, 0), air = true, vy = 0.5 }
		end)
		eq(only(glide), "fly", "flying level")
		local up: { Sample } = { { t = 0, pos = V3(0, 3, 0) } }
		run(up, 1, function(_, i)
			return { t = 0, pos = V3(0, 3 + 40 * SAMPLE * i, 0), air = true, vy = 40 }
		end)
		eq(only(up), "fly", "flying up at 40 studs/s")
		local tp: { Sample } = { { t = 0, pos = V3(0, 3, 0) } }
		run(tp, 1, function(_, i)
			return { t = 0, pos = V3(Config.WalkSpeed * SAMPLE * i, 3, 0) }
		end)
		run(tp, 0.25, function()
			return { t = 0, pos = V3(150, 3, 0) }
		end)
		eq(only(tp), "teleport", "teleporting 140 studs")
		local sprint: { Sample } = { { t = 0, pos = V3(0, 3, 0) } }
		run(sprint, 5, function(_, i)
			return { t = 0, pos = V3(Config.SprintSpeed * SAMPLE * i, 3, 0), stamina = 0 }
		end)
		eq(only(sprint), "sprint_no_stamina", "sprinting 5 s on an empty bar (flagged once)")
		local granted: { Sample } = { { t = 0, pos = V3(0, 3, 0) } }
		run(granted, 5, function(_, i)
			return { t = 0, pos = V3(Config.SprintSpeed * SAMPLE * i, 3, 0), walk = Config.SprintSpeed, stamina = 1 }
		end)
		eq(only(granted), "", "the server granted the sprint (stamina 1 still allows it)")
	end)

	-- Hub economy (OT-025): invariants that must always hold, and the proposed bands from
	-- games/extract/docs/economy.md that are true today. The sim is
	-- games/extract/tools/economy_sim.luau; here it runs a smaller population (the doc's
	-- tables come from the script's 1000 players).

	-- Shared with later specs (same bindings as the old single-file suite).
	_ExtractTestCtx.run = run
end

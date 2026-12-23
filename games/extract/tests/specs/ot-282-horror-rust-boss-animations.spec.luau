--!strict
-- Tests: OT-282 (D168), readable attack animations for the Lantern's Rest and Rust Lands bosses:
-- pose sets for the eight killers, client-only joints on their welded rigs, and the State-driven
-- playback started from KillerFx.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local roblox = ctx.roblox
	local poses = ctx.loadModule(ctx.SHARED .. "AttackPoses.luau")
	local KILLERS = {
		"thornmother",
		"phantom_bride",
		"masked_slasher",
		"carnival_clown",
		"killer_doll",
		"butcher",
		"shade",
		"trapper",
	}
	local PHASES = { "windup", "strike", "recovery" }

	local function killerData(id: string): any
		return ctx.loadModule(ctx.SHARED .. "Killers/" .. id .. ".luau", ctx.buildEnv)
	end

	local function buildRig(id: string): any
		local data = killerData(id)
		local rig = ctx.loadModule(ctx.SHARED .. "KillerRigs/" .. id .. ".luau", ctx.buildEnv)
		return rig.build(data, roblox.Vector3.new(10, 3, -4)), data
	end

	local function anim(): any
		local shared = {
			WaitForChild = function(self)
				return self
			end,
		}
		return ctx.loadModule(ctx.GAME .. "/shared/src/client/EnemyAttackAnim.luau", {
			game = {
				GetService = function()
					return shared
				end,
			},
			require = function()
				return poses
			end,
			CFrame = roblox.CFrame,
			Vector3 = roblox.Vector3,
			Instance = roblox.Instance,
			string = string,
			table = table,
			math = math,
			type = type,
		})
	end

	ctx.test("OT-282: each listed killer's attack has wind-up, strike and recovery keyframes", function()
		for _, id in KILLERS do
			local data = killerData(id)
			ctx.eq(data.id, id, id .. " data")
			local attack = data.attacks[1]
			ctx.check(attack ~= nil, id .. " has an attack")
			local set = poses.sets[id] and poses.sets[id][attack.id]
			ctx.check(set ~= nil, `{id}: a pose set for {attack.id}`)
			ctx.eq(poses.get(id, attack.id, attack.kind), set, id .. ": get returns its own set")
			for _, phase in PHASES do
				local frame = set[phase]
				ctx.check(type(frame) == "table" and frame["*"] ~= nil, `{id} {phase}: a whole-body frame`)
				for joint, values in frame do
					ctx.eq(#values, 5, `{id} {phase} {joint}: x, y, z, pitch, roll`)
				end
			end
		end
	end)

	ctx.test("OT-282: the eight killer attacks look different from each other and from the mobs", function()
		local seen: { [string]: string } = {}
		local function fingerprint(set: any): string
			local parts = {}
			for _, phase in PHASES do
				for joint, values in set[phase] do
					table.insert(parts, phase .. joint .. table.concat(values, ","))
				end
			end
			table.sort(parts)
			return table.concat(parts, "/")
		end
		for enemy, attacks in poses.sets do
			for attackId, set in attacks do
				local f = fingerprint(set)
				ctx.check(seen[f] == nil, `{enemy}/{attackId} differs from {seen[f] or ""}`)
				seen[f] = enemy .. "/" .. attackId
			end
		end
		for _, id in KILLERS do
			local set = poses.sets[id][killerData(id).attacks[1].id]
			-- the strike leans or drops the body forward from the wind-up (the dash or the blow)
			ctx.check(set.strike["*"][3] < set.windup["*"][3], id .. ": the strike comes forward")
		end
	end)

	ctx.test("OT-282: every arm group a killer pose names is a part of that killer's rig", function()
		for _, id in KILLERS do
			local model, data = buildRig(id)
			local names: { [string]: boolean } = {}
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					names[d.Name .. "Joint"] = true
				end
			end
			local set = poses.sets[id][data.attacks[1].id]
			local moved = 0
			for _, phase in PHASES do
				for joint in set[phase] do
					if joint ~= "*" and names[joint] then
						moved += 1
					end
				end
			end
			ctx.check(moved > 0, `{id}: the pose moves at least one of its parts`)
			ctx.check(names.ArmRJoint == true, `{id}: has a right arm`)
		end
	end)

	ctx.test("OT-282: welded rigs get client joints that leave the root, collision and hitbox alone", function()
		local Anim = anim()
		for _, id in KILLERS do
			local model = buildRig(id)
			local root = model:FindFirstChild("HumanoidRootPart")
			local rootCf, rootCollide, rootSize = root.CFrame, root.CanCollide, root.Size
			local welds, partCf = {}, {}
			for _, d in model:GetDescendants() do
				if d:IsA("WeldConstraint") then
					d.Enabled = true -- Lune has no default for it; a live weld is enabled
					table.insert(welds, d)
				elseif d:IsA("BasePart") then
					partCf[d] = d.CFrame
				end
			end
			local joints, restore = Anim.rigJoints(model)
			local count = 0
			for name, motor in joints do
				count += 1
				ctx.check(motor:IsA("Motor6D"), name .. " is a Motor6D")
				ctx.eq(motor.Part0, root, `{id} {name}: jointed to the root`)
				ctx.check(motor.Part1 ~= root, `{id} {name}: never moves the root`)
				local at = root.CFrame * motor.C0
				local want = partCf[motor.Part1]
				ctx.check((at.Position - want.Position).Magnitude < 1e-3, `{id} {name}: no jump at rest`)
			end
			ctx.check(count > 5, `{id}: its parts are jointed ({count})`)
			for _, w in welds do
				local onRoot = w.Part0 == root or w.Part1 == root
				ctx.eq(w.Enabled, not onRoot, `{id}: root welds are off while posed, others untouched`)
			end
			ctx.eq(root.CFrame, rootCf, id .. ": root not moved")
			ctx.eq(root.CanCollide, rootCollide, id .. ": root collision unchanged")
			ctx.eq(root.Size, rootSize, id .. ": hitbox unchanged")
			restore()
			restore() -- twice is harmless
			for _, w in welds do
				ctx.check(w.Enabled, id .. ": welds back on after the attack")
			end
			for _, d in model:GetDescendants() do
				ctx.check(not d:IsA("Motor6D"), id .. ": no client joints left")
			end
		end
		local bare = roblox.Instance.new("Model")
		local joints = Anim.rigJoints(bare)
		ctx.eq(next(joints), nil, "a rig without a root gets no joints")
	end)

	ctx.test("OT-282: KillerFx starts the killer animations, driven by State and reset on knockout", function()
		local fx = ctx.fs.readFile(ctx.GAME .. "/shared/src/client/KillerFx.luau")
		ctx.check(string.find(fx, "startKillers()", 1, true) ~= nil, "KillerFx starts them")
		ctx.check(string.find(fx, "task.spawn(pcall,", 1, true) ~= nil, "guarded, on its own thread")
		local src = ctx.fs.readFile(ctx.GAME .. "/shared/src/client/EnemyAttackAnim.luau")
		for _, needle in
			{
				'GetAttributeChangedSignal("State")',
				'GetAttributeChangedSignal("KnockedOut")',
				'GetTagged("EX_Killer")',
				'GetInstanceRemovedSignal("EX_Killer")',
				"workspace.DescendantRemoving",
				"attack.windup, attack.recovery, restore",
			}
		do
			ctx.check(string.find(src, needle, 1, true) ~= nil, "EnemyAttackAnim: " .. needle)
		end
	end)
end

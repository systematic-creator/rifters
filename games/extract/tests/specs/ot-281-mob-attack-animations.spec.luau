--!strict
return function(ctx: any)
	local poses = ctx.loadModule(ctx.SHARED .. "AttackPoses.luau")
	ctx.test("OT-281: every mob attack has distinct explicit keyframes and a kind fallback", function()
		local seen: { [string]: boolean } = {}
		for _, file in ctx.fs.readDir(ctx.SHARED .. "Mobs/") do
			if not file:match("%.luau$") then
				continue
			end
			local mob = ctx.loadModule(ctx.SHARED .. "Mobs/" .. file)
			for _, attack in mob.attacks do
				local pose = poses.sets[mob.id][attack.id]
				ctx.eq(poses.get(mob.id, attack.id, attack.kind), pose)
				ctx.check(poses.get("unknown", "unknown", attack.kind) ~= nil, attack.kind)
				local parts = {}
				for _, phase in { "windup", "strike", "recovery" } do
					local frame = pose[phase]
					ctx.check(next(frame) ~= nil, mob.id .. phase)
					for joint, values in frame do
						table.insert(parts, phase .. joint .. table.concat(values, ","))
					end
				end
				table.sort(parts)
				local fingerprint = table.concat(parts, "/")
				ctx.check(not seen[fingerprint], mob.id)
				seen[fingerprint] = true
			end
		end
	end)

	ctx.test("OT-281: attack playback only writes Motor6D.Transform and stops at rest", function()
		local now = 0
		local step: any = nil
		local run = {
			PreSimulation = {
				Connect = function(_, callback)
					step = callback
					return {
						Disconnect = function()
							step = nil
						end,
					}
				end,
			},
		}
		local shared = {
			WaitForChild = function(self)
				return self
			end,
		}
		local cf = ctx.roblox.CFrame
		local anim = ctx.loadModule(ctx.GAME .. "/shared/src/client/EnemyAttackAnim.luau", {
			game = {
				GetService = function(_, name)
					return if name == "RunService" then run else shared
				end,
			},
			require = function()
				return poses
			end,
			os = {
				clock = function()
					return now
				end,
			},
			CFrame = cf,
			Vector3 = ctx.roblox.Vector3,
		})
		local transform = cf.identity
		local joint = setmetatable({
			C0 = cf.new(0, 1, 0),
			IsA = function(_, class)
				return class == "Motor6D"
			end,
			IsDescendantOf = function()
				return true
			end,
		}, {
			__newindex = function(_, key, value)
				ctx.eq(key, "Transform")
				transform = value
			end,
		})
		local other = setmetatable({
			IsA = function()
				return false
			end,
		}, {
			__newindex = function()
				error("wrote to non-motor")
			end,
		})
		local function play()
			return anim.play(table.freeze({}), { BodyJoint = joint, Other = other }, poses.sets.gremlin.steal, 1, 1)
		end
		local attack = play()
		now = 1
		step()
		local wound = transform
		ctx.check(wound ~= cf.identity, "windup")
		attack.hit()
		now = 1.14
		step()
		ctx.check(transform ~= wound, "strike")
		now = 2
		step()
		ctx.eq(transform, cf.identity)
		ctx.eq(step, nil)
		local second = play()
		now = 2.5
		step()
		second.cancel()
		ctx.eq(transform, cf.identity)
		ctx.eq(step, nil)
	end)
end

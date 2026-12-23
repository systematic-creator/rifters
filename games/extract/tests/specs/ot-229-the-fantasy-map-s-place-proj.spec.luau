--!strict
return function(_ExtractTestCtx: any)
	local ctx = _ExtractTestCtx
	local dir = ctx.MAPS_DIR .. "/sundered_realm"
	local manifest = ctx.loadModule(dir .. "/src/map/Manifest.luau")
	local test, check, eq = ctx.test, ctx.check, ctx.eq

	test("OT-229: Sundered Realm has a valid fantasy manifest", function()
		local ok, errors = ctx.ManifestSchema.validate(
			manifest,
			ctx.ItemDb,
			ctx.LootTables,
			ctx.LightingPresets,
			ctx.killerIds,
			ctx.Sounds
		)
		check(ok, table.concat(errors, "; "))
		eq(manifest.id, "sundered_realm", "folder id")
		eq(manifest.name, "Sundered Realm", "world name")
		eq(manifest.theme, "fantasy", "theme")
	end)

	test("OT-229: Sundered Realm has a complete place project", function()
		for _, path in
			{
				"default.project.json",
				"README.md",
				"src/map/Manifest.luau",
				"src/map/Build.luau",
				"src/client/Main.client.luau",
				"src/server/Main.server.luau",
			}
		do
			check(ctx.fs.isFile(dir .. "/" .. path), path)
		end
	end)

	test("OT-229: Sundered Realm builds anchored raid markers and named exits", function()
		local build = ctx.loadModule(dir .. "/src/map/Build.luau", ctx.buildEnv)
		local root = ctx.roblox.Instance.new("Folder")
		build(root, manifest)
		for tag, minimum in { EX_RaidSpawn = 2, EX_LootSpawn = 6, EX_Extract = 1, EX_KillerSpawn = 1 } do
			local count = 0
			for _, part in root:GetDescendants() do
				if part:HasTag(tag) then
					check(part:IsA("BasePart") and part.Anchored, tag)
					count += 1
					if tag == "EX_Extract" then
						local name = part:GetAttribute("ExtractName")
						check(type(name) == "string" and string.find(name, "%S") ~= nil, "named exit")
					end
				end
			end
			check(count >= minimum, `{tag}: expected at least {minimum}, got {count}`)
		end
	end)
end

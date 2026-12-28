-- Tests: sound coverage
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
-- Add new tests in a new specs/*.spec.luau file; do not edit the runner.
return function(_ExtractTestCtx)
	-- Shared bindings from the runner and earlier specs.
	local GAME = _ExtractTestCtx.GAME
	local MAPS_DIR = _ExtractTestCtx.MAPS_DIR
	local Sounds = _ExtractTestCtx.Sounds
	local archetypes = _ExtractTestCtx.archetypes
	local builtRoots = _ExtractTestCtx.builtRoots
	local check = _ExtractTestCtx.check
	local eq = _ExtractTestCtx.eq
	local fs = _ExtractTestCtx.fs
	local loadModule = _ExtractTestCtx.loadModule
	local test = _ExtractTestCtx.test

	print("sound coverage")

	-- The documented categories (docs/audio-plan.md, "Categories").
	local SOUND_CATEGORIES = {
		ambience = true,
		foley = true,
		world = true,
		mob = true,
		music = true,
		killer = true,
		combat = true,
		ui = true,
	}

	-- Every map manifest (one per folder in places/maps).
	local function soundManifests(): { [string]: any }
		local out = {}
		for _, dir in fs.readDir(GAME .. "/places/maps") do
			local path = `{GAME}/places/maps/{dir}/src/map/Manifest.luau`
			if fs.isDir(`{GAME}/places/maps/{dir}`) and fs.isFile(path) then
				out[dir] = loadModule(path)
			end
		end
		return out
	end

	-- Sound names an archetype uses: its `sounds` table and any ability param whose key ends in
	-- "Sound" (for example the Phantom Bride's blink `tellSound`).
	local function archetypeSoundRefs(k: any): { [string]: string }
		local refs = {}
		for key, name in k.sounds or {} do
			refs[name] = "sounds." .. key
		end
		for _, a in k.abilities or {} do
			for key, v in a do
				if type(key) == "string" and string.match(key, "[Ss]ound$") and type(v) == "string" then
					refs[v] = `abilities.{a.id}.{key}`
				end
			end
		end
		return refs
	end

	test("sounds: every name an archetype or a map manifest uses exists", function()
		for id, k in archetypes do
			for name, where in archetypeSoundRefs(k) do
				check(Sounds[name] ~= nil, `{id}.{where}: unknown sound {name}`)
			end
		end
		for mapId, m in soundManifests() do
			for _, name in m.ambience or {} do
				check(Sounds[name] ~= nil, `{mapId}.ambience: unknown sound {name}`)
			end
		end
	end)

	test("sounds: categories, volumes, ids and names are well-formed", function()
		local names = {}
		for key, snd in Sounds do
			check(string.match(key, "^[a-z][a-z0-9_]*$") ~= nil, key .. ": snake_case key")
			check(SOUND_CATEGORIES[snd.category] == true, `{key}.category: {snd.category} is not documented`)
			check(type(snd.volume) == "number" and snd.volume >= 0 and snd.volume <= 1, key .. ".volume 0-1")
			check(
				snd.id == nil or (type(snd.id) == "number" and snd.id > 0 and snd.id % 1 == 0),
				key .. ".id: positive integer or nil"
			)
			check(type(snd.use) == "string" and #snd.use > 0, key .. ".use")
			check(not names[snd.name], `{key}.name: duplicate of {names[snd.name]}`)
			names[snd.name] = key
		end
	end)

	-- Every .luau file under a folder, recursively.
	local function luauFiles(dir: string, out: { string })
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				luauFiles(path, out)
			elseif string.match(name, "%.luau$") then
				table.insert(out, path)
			end
		end
	end

	test("sounds: coverage report (prints unreferenced entries, never fails)", function()
		local used: { [string]: boolean } = {}
		for _, k in archetypes do
			for name in archetypeSoundRefs(k) do
				used[name] = true
			end
		end
		for _, m in soundManifests() do
			for _, name in m.ambience or {} do
				used[name] = true
			end
		end
		-- code: a quoted sound name in any source file (SoundFx.play("x"), ctx.playSound("x"),
		-- localSound("x"), Atmosphere ambience lists, ...), except Sounds itself and the tests
		local files = {}
		luauFiles(GAME .. "/shared/src", files)
		luauFiles(GAME .. "/places", files)
		for _, path in files do
			if not string.find(path, "/Sounds.luau", 1, true) then
				local src = fs.readFile(path)
				for name in Sounds do
					if not used[name] and string.find(src, '"' .. name .. '"', 1, true) then
						used[name] = true
					end
				end
			end
		end
		local unused = {}
		for name in Sounds do
			if not used[name] then
				table.insert(unused, name)
			end
		end
		table.sort(unused)
		print(
			`       coverage: {#unused} of the Sounds entries are unreferenced`
				.. (if #unused > 0 then ": " .. table.concat(unused, ", ") else "")
		)
	end)

	-- OT-021: Slasher Town's killer lineup. Each listed killer has a spawn, nobody spawns on a
	-- raid spawn or an extract pad, and each landmark killer has patrol points on open ground.
	test("slasher_town: killer lineup, spawns and territories", function()
		local root = builtRoots.slasher_town
		check(root ~= nil, "slasher_town was built")
		if not root then
			return
		end
		local manifest = loadModule(MAPS_DIR .. "/slasher_town/src/map/Manifest.luau")
		local roamRadius = math.min(manifest.size.x, manifest.size.z) / 2
		local spawns, raidSpawns, extracts, patrol = {}, {}, {}, {}
		local solids = {}
		for _, inst in root:GetDescendants() do
			if inst:IsA("BasePart") then
				local p = inst.CFrame.Position
				if inst:HasTag("EX_KillerSpawn") then
					table.insert(spawns, inst)
				elseif inst:HasTag("EX_RaidSpawn") then
					table.insert(raidSpawns, p)
				elseif inst:HasTag("EX_Extract") then
					table.insert(extracts, p)
				elseif inst:HasTag("EX_PatrolPoint") then
					table.insert(patrol, p)
				elseif inst.CanCollide then
					table.insert(solids, inst)
				end
			end
		end
		-- a point is blocked if it lies inside any solid part's box (walls, shelves, roofs, props)
		local function blockedBy(p: any): string?
			for _, s in solids do
				local l = s.CFrame:PointToObjectSpace(p)
				local h = s.Size / 2
				if math.abs(l.X) < h.X and math.abs(l.Y) < h.Y and math.abs(l.Z) < h.Z then
					return s:GetFullName()
				end
			end
			return nil
		end
		local function flat(a: any, b: any): number
			return math.sqrt((a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2)
		end

		local total = 0
		for _, k in manifest.killers do
			total += k.count
			local n = 0
			for _, s in spawns do
				local a = s:GetAttribute("Killer")
				if a == nil or a == k.archetype then
					n += 1
				end
			end
			check(n >= k.count, `{k.archetype}: {n} spawn markers < count {k.count}`)
		end
		-- OT-334: Forest Cabin's Thornmother and Phantom Bride join the lineup (6, within the schema's 6).
		check(total <= 6, `at most 6 killers (got {total})`)
		eq(total, 6, "the lineup is exactly 6 killers")

		local halfX, halfZ = manifest.size.x / 2, manifest.size.z / 2
		for _, s in spawns do
			local p = s.CFrame.Position
			local who = tostring(s:GetAttribute("Killer"))
			check(math.abs(p.X) <= halfX and math.abs(p.Z) <= halfZ, who .. " spawn is outside the map")
			for _, r in raidSpawns do
				check(flat(p, r) >= 60, `{who} spawn is {math.floor(flat(p, r))} studs from a raid spawn (< 60)`)
			end
			for _, e in extracts do
				check(flat(p, e) >= 40, `{who} spawn is {math.floor(flat(p, e))} studs from an extract (< 40)`)
			end
			local hit = blockedBy(p)
			check(hit == nil, `{who} spawn is inside {hit}`)
			local radius = s:GetAttribute("TerritoryRadius")
			if type(radius) == "number" and radius < roamRadius then
				local inside = 0
				for _, q in patrol do
					if (q - p).Magnitude <= radius then
						inside += 1
						local b = blockedBy(q)
						check(b == nil, `{who}: patrol point at {q} is inside {b}`)
					end
				end
				check(inside >= 3, `{who}: {inside} patrol points in its territory (< 3)`)
			end
		end
	end)

	-- Remote argument validation (OT-028): the pure validators in RemoteArgs, and a source scan
	-- that every client -> server handler validates its arguments first. docs/anticheat.md.
end

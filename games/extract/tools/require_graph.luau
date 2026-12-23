-- Static require-graph check for every built Extract place. Run from the repo root:
--   lune run games/extract/tools/require_graph.luau [place.rbxl ...]
-- With no arguments it builds every place with rojo into a temp folder first.
-- Starting at every Script and LocalScript that actually runs (Scripts under
-- ServerScriptService/Workspace, LocalScripts under StarterPlayerScripts/StarterGui), it
-- follows each require() path (script/.Parent/.Child/:WaitForChild/:FindFirstChild,
-- game:GetService and local aliases of those) through the built instance tree and reports:
--   * requires that point at nothing (or at a non-ModuleScript) - a runtime error, or an
--     infinite WaitForChild yield that silently stops the script
--   * require cycles ("Requested module was required recursively")
-- Dynamic requires (require(someVariable)) are skipped. Exit code 1 on any problem.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local PLACES = {
	hub = "games/extract/places/hub/default.project.json",
	slasher_town = "games/extract/places/maps/slasher_town/default.project.json",
	forest_cabin = "games/extract/places/maps/forest_cabin/default.project.json",
	dust_creek = "games/extract/places/maps/dust_creek/default.project.json",
}

type Ref = { kind: "inst", inst: any } | { kind: "missing", why: string }

local function fullName(inst: any): string
	local parts = {}
	local cur = inst
	while cur and cur.ClassName ~= "DataModel" do
		table.insert(parts, 1, cur.Name)
		cur = cur.Parent
	end
	return table.concat(parts, ".")
end

-- Strip comments and string contents we do not care about is overkill; just drop -- comments.
local function stripComments(src: string): string
	src = src:gsub("%-%-%[(=*)%[.-%]%1%]", "")
	src = src:gsub("%-%-[^\n]*", "")
	return src
end

-- Parse a path expression at position i of src. Returns (ref or nil, endPos).
-- ref is nil when the expression is not a static path (dynamic require).
local function parsePath(src: string, i: number, game: any, aliases: { [string]: Ref }, scriptInst: any): (Ref?, number)
	local function skipWs(p: number): number
		local s = src:find("[^%s]", p)
		return s or #src + 1
	end
	i = skipWs(i)
	local cur: Ref
	local ident, after = src:match("^([%a_][%w_]*)()", i)
	if not ident then
		return nil, i
	end
	i = after :: number
	if ident == "script" then
		cur = { kind = "inst", inst = scriptInst }
	elseif ident == "game" then
		local svc, a2 = src:match('^%s*:%s*GetService%s*%(%s*"([%w_]+)"%s*%)()', i)
		if not svc then
			return nil, i
		end
		i = a2 :: number
		local ok, s = pcall(function()
			return game:GetService(svc)
		end)
		if not ok or not s then
			cur = { kind = "missing", why = "service " .. svc }
		else
			cur = { kind = "inst", inst = s }
		end
	elseif aliases[ident] then
		cur = aliases[ident]
	else
		return nil, i
	end
	while true do
		local p = skipWs(i)
		local field, a3 = src:match("^%.%s*([%a_][%w_]*)()", p)
		if field then
			i = a3 :: number
			if cur.kind == "inst" then
				if field == "Parent" then
					local par = cur.inst.Parent
					cur = if par then { kind = "inst", inst = par } else { kind = "missing", why = "nil parent" }
				else
					local c = cur.inst:FindFirstChild(field)
					cur = if c
						then { kind = "inst", inst = c }
						else { kind = "missing", why = fullName(cur.inst) .. "." .. field }
				end
			end
		else
			local m, name, a4 = src:match('^:%s*([%a]+)%s*%(%s*"([^"]+)"[^)]*%)()', p)
			if m == "WaitForChild" or m == "FindFirstChild" then
				i = a4 :: number
				if cur.kind == "inst" then
					local c = cur.inst:FindFirstChild(name)
					cur = if c
						then { kind = "inst", inst = c }
						else { kind = "missing", why = `{fullName(cur.inst)}:{m}("{name}")` }
				end
			else
				break
			end
		end
	end
	return cur, i
end

type Edge = { target: Ref, line: number }

local function requiresOf(inst: any, game: any): ({ Edge }, number)
	local src = stripComments(inst.Source)
	local aliases: { [string]: Ref } = {}
	local edges: { Edge } = {}
	local dynamic = 0
	-- local aliases first (in order), then requires
	local pos = 1
	while true do
		local s, e, name = src:find("local%s+([%a_][%w_]*)%s*=%s*", pos)
		if not s then
			break
		end
		if src:sub(e + 1, e + 8) ~= "require(" then
			local ref, stop = parsePath(src, e + 1, game, aliases, inst)
			-- only a whole-expression alias (ends at a line break or ;)
			if ref and src:match("^%s*[\n;]", stop) then
				aliases[name] = ref
			end
		end
		pos = e + 1
	end
	pos = 1
	while true do
		local s, e = src:find("require%s*%(", pos)
		if not s then
			break
		end
		local before = src:sub(math.max(1, s - 1), s - 1)
		if before:match("[%w_%.:]") then
			pos = e + 1
			continue
		end
		local ref, stop = parsePath(src, e + 1, game, aliases, inst)
		local line = select(2, src:sub(1, s):gsub("\n", "")) + 1
		if ref and src:match("^%s*%)", stop) then
			table.insert(edges, { target = ref, line = line })
		else
			dynamic += 1
		end
		pos = e + 1
	end
	return edges, dynamic
end

local function runs(inst: any): boolean
	local function under(name: string): boolean
		local cur = inst.Parent
		while cur do
			if cur.ClassName == name then
				return true
			end
			cur = cur.Parent
		end
		return false
	end
	if inst.ClassName == "Script" then
		return under("ServerScriptService") or under("Workspace")
	elseif inst.ClassName == "LocalScript" then
		return under("StarterPlayerScripts") or under("StarterGui") or under("StarterCharacterScripts")
	end
	return false
end

local function checkPlace(label: string, path: string): { string }
	local game = roblox.deserializePlace(fs.readFile(path))
	local problems: { string } = {}
	local state: { [any]: string } = {} -- "visiting" | "done"
	local stack: { any } = {}
	local entryCount, moduleCount = 0, 0

	local function visit(inst: any)
		if state[inst] == "done" then
			return
		end
		if state[inst] == "visiting" then
			local names = {}
			local started = false
			for _, s in stack do
				if s == inst then
					started = true
				end
				if started then
					table.insert(names, fullName(s))
				end
			end
			table.insert(names, fullName(inst))
			table.insert(problems, `[{label}] require cycle: {table.concat(names, " -> ")}`)
			return
		end
		state[inst] = "visiting"
		table.insert(stack, inst)
		if inst.ClassName == "ModuleScript" then
			moduleCount += 1
		end
		local edges = requiresOf(inst, game)
		for _, edge in edges do
			local t = edge.target
			if t.kind == "missing" then
				table.insert(problems, `[{label}] {fullName(inst)}:{edge.line}: require target not found: {t.why}`)
			elseif t.inst.ClassName ~= "ModuleScript" then
				table.insert(
					problems,
					`[{label}] {fullName(inst)}:{edge.line}: require target is a {t.inst.ClassName}, not a ModuleScript: {fullName(
						t.inst
					)}`
				)
			else
				visit(t.inst)
			end
		end
		table.remove(stack)
		state[inst] = "done"
	end

	for _, inst in game:GetDescendants() do
		if runs(inst) then
			entryCount += 1
			visit(inst)
		elseif inst.ClassName == "Script" or inst.ClassName == "LocalScript" then
			table.insert(problems, `[{label}] {inst.ClassName} {fullName(inst)} is in a container where it never runs`)
		end
	end
	print(`{label}: {entryCount} entry scripts, {moduleCount} modules reached, {#problems} problem(s)`)
	return problems
end

local files: { { string } } = {}
if #process.args > 0 then
	for _, p in process.args do
		table.insert(files, { p, p })
	end
else
	local dir = "build/require-graph"
	fs.writeDir(dir)
	for label, project in PLACES do
		local out = `{dir}/{label}.rbxl`
		local r = process.exec("rojo", { "build", project, "-o", out })
		if not r.ok then
			print(r.stderr)
			error("rojo build failed for " .. label)
		end
		table.insert(files, { label, out })
	end
	table.sort(files, function(a, b)
		return a[1] < b[1]
	end)
end

local all: { string } = {}
for _, f in files do
	for _, p in checkPlace(f[1], f[2]) do
		table.insert(all, p)
	end
end
for _, p in all do
	print("FAIL " .. p)
end
if #all > 0 then
	process.exit(1)
end
print("require graph OK")

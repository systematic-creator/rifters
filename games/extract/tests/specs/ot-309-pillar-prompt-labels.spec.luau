--!strict
-- Tests: OT-309, distinct labels and offsets for the hub pillar prompts on
-- the client. The pure choice maps the dais, Delve and Convergence prompts
-- to three different labels and three different offsets, an unknown prompt
-- is left alone, the live wiring follows streamed parts, and the script
-- only writes ObjectText and UIOffset (never Enabled, never a remote).
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local GAME = ctx.GAME
	local check = ctx.check
	local eq = ctx.eq
	local fs = ctx.fs
	local loadModule = ctx.loadModule
	local roblox = ctx.roblox
	local test = ctx.test

	print("ot-309 pillar prompt labels")

	local function newSignal(): any
		local handlers: { any } = {}
		local signal: any = {}
		function signal.Connect(_: any, fn: any): any
			table.insert(handlers, fn)
			return {
				Disconnect = function() end,
			}
		end
		function signal.fire(_: any, ...: any)
			for _, fn in handlers do
				fn(...)
			end
		end
		return signal
	end

	local function newPrompt(name: string, actionText: string, objectText: string): any
		local prompt: any = {
			Name = name,
			ActionText = actionText,
			ObjectText = objectText,
			Enabled = true,
			UIOffset = roblox.Vector2.new(999, 999),
		}
		function prompt.IsA(_: any, className: string): boolean
			return className == "ProximityPrompt"
		end
		return prompt
	end

	local function newInstance(name: string): any
		local inst: any = { Name = name }
		function inst.IsA(_: any, _className: string): boolean
			return false
		end
		return inst
	end

	local function newWorkspace(): any
		local descendant = newSignal()
		local workspaceFake: any = { DescendantAdded = descendant, _descendant = descendant }
		function workspaceFake.setDais(self: any, prompt: any)
			self._daisPrompt = prompt
		end
		function workspaceFake.setDelve(self: any, prompt: any)
			self._delvePrompt = prompt
		end
		function workspaceFake.setConvergence(self: any, prompt: any)
			self._convergencePrompt = prompt
		end
		function workspaceFake.FindFirstChild(self: any, name: string, _recursive: boolean?): any
			if name == "ClassDais" then
				if not self._daisPrompt then
					return nil
				end
				local current = self._daisPrompt
				local stone: any = { Name = "DaisStone2" }
				function stone.FindFirstChildOfClass(_: any, className: string): any
					if className == "ProximityPrompt" then
						return current
					end
					return nil
				end
				local dais: any = { Name = "ClassDais" }
				function dais.FindFirstChild(_: any, childName: string): any
					if childName == "DaisStone2" then
						return stone
					end
					return nil
				end
				return dais
			elseif name == "DelvePrompt" then
				return self._delvePrompt
			elseif name == "ConvergencePrompt" then
				return self._convergencePrompt
			end
			return nil
		end
		return workspaceFake
	end

	local function loadLabels(workspaceFake: any): any
		return loadModule(GAME .. "/places/hub/src/client/PillarPromptLabels.client.luau", {
			workspace = workspaceFake,
			Vector2 = roblox.Vector2,
		})
	end

	test("ot-309: the three prompts get three different labels and offsets", function()
		local labels = loadLabels(newWorkspace())
		local dais = labels.styleFor("dais")
		local delve = labels.styleFor("delve")
		local convergence = labels.styleFor("convergence")
		check(dais ~= nil, "dais has a style")
		check(delve ~= nil, "delve has a style")
		check(convergence ~= nil, "convergence has a style")
		eq(dais.objectText, "Rift dais: Choose class", "dais label")
		eq(delve.objectText, "Central Rift: Delve", "delve label")
		eq(convergence.objectText, "Rift pillar: Convergence", "convergence label")
		check(
			dais.objectText ~= delve.objectText
				and delve.objectText ~= convergence.objectText
				and dais.objectText ~= convergence.objectText,
			"all three labels differ"
		)
		eq(dais.uiOffset.X, 0, "dais offset x")
		eq(dais.uiOffset.Y, -64, "dais shifted up")
		eq(delve.uiOffset.X, 0, "delve offset x")
		eq(delve.uiOffset.Y, 0, "delve centred")
		eq(convergence.uiOffset.X, 0, "convergence offset x")
		eq(convergence.uiOffset.Y, 64, "convergence shifted down")
		check(
			dais.uiOffset.Y ~= delve.uiOffset.Y
				and delve.uiOffset.Y ~= convergence.uiOffset.Y
				and dais.uiOffset.Y ~= convergence.uiOffset.Y,
			"all three offsets differ"
		)
		for _, style in { dais, delve, convergence } do
			check(#style.objectText <= 24, "label fits a phone bubble: " .. style.objectText)
			check(math.abs(style.uiOffset.X) <= 64, "offset x stays on a phone screen")
			check(math.abs(style.uiOffset.Y) <= 64, "offset y stays on a phone screen")
		end
	end)

	test("ot-309: prompt names map to the same styles as roles", function()
		local labels = loadLabels(newWorkspace())
		eq(labels.styleFor("DelvePrompt").objectText, "Central Rift: Delve", "DelvePrompt label")
		eq(labels.styleFor("DelvePrompt").uiOffset.Y, 0, "DelvePrompt offset")
		eq(labels.styleFor("ConvergencePrompt").objectText, "Rift pillar: Convergence", "ConvergencePrompt label")
		eq(labels.styleFor("ConvergencePrompt").uiOffset.Y, 64, "ConvergencePrompt offset")
	end)

	test("ot-309: an unknown prompt is left alone", function()
		local labels = loadLabels(newWorkspace())
		eq(labels.styleFor("MysteryPrompt"), nil, "unknown name has no style")
		eq(labels.styleFor("ProximityPrompt"), nil, "generic prompt name has no style")
		eq(labels.styleFor(""), nil, "empty key has no style")
		eq(labels.styleFor(nil), nil, "nil key has no style")
		eq(labels.styleFor(42), nil, "number key has no style")
		eq(labels.styleFor(true), nil, "boolean key has no style")
		eq(labels.styleFor({}), nil, "table key has no style")
		local prompt = newPrompt("MysteryPrompt", "Open", "Mystery")
		eq(labels.apply(prompt, "MysteryPrompt"), false, "unknown prompt not styled")
		eq(prompt.ObjectText, "Mystery", "unknown label untouched")
		eq(prompt.UIOffset.Y, 999, "unknown offset untouched")
		eq(labels.apply(nil, "delve"), false, "missing prompt is a no-op")
		eq(labels.apply(prompt, nil), false, "missing key is a no-op")
		eq(prompt.ObjectText, "Mystery", "label still untouched")
	end)

	test("ot-309: apply only writes ObjectText and UIOffset", function()
		local labels = loadLabels(newWorkspace())
		local prompt = newPrompt("ProximityPrompt", "Choose class", "Rift dais")
		prompt.Enabled = false
		eq(labels.apply(prompt, "dais"), true, "dais prompt styled")
		eq(prompt.ObjectText, "Rift dais: Choose class", "dais label applied")
		eq(prompt.UIOffset.X, 0, "dais offset x applied")
		eq(prompt.UIOffset.Y, -64, "dais offset y applied")
		eq(prompt.ActionText, "Choose class", "ActionText kept")
		eq(prompt.Enabled, false, "Enabled kept")
	end)

	test("ot-309: prompts already in the hub are styled on load", function()
		local workspaceFake = newWorkspace()
		local dais = newPrompt("ProximityPrompt", "Choose class", "Rift dais")
		dais.Enabled = false
		local delve = newPrompt("DelvePrompt", "Delve", "Central Rift")
		local convergence = newPrompt("ConvergencePrompt", "Open Convergence", "Beacon")
		workspaceFake:setDais(dais)
		workspaceFake:setDelve(delve)
		workspaceFake:setConvergence(convergence)
		loadLabels(workspaceFake)
		eq(dais.ObjectText, "Rift dais: Choose class", "dais styled on load")
		eq(dais.UIOffset.Y, -64, "dais offset on load")
		eq(delve.ObjectText, "Central Rift: Delve", "delve styled on load")
		eq(delve.UIOffset.Y, 0, "delve offset on load")
		eq(convergence.ObjectText, "Rift pillar: Convergence", "convergence styled on load")
		eq(convergence.UIOffset.Y, 64, "convergence offset on load")
		eq(dais.ActionText, "Choose class", "dais action kept on load")
		eq(delve.ActionText, "Delve", "delve action kept on load")
		eq(convergence.ActionText, "Open Convergence", "convergence action kept on load")
		eq(dais.Enabled, false, "dais hide kept on load")
		eq(delve.Enabled, true, "delve Enabled kept on load")
		eq(convergence.Enabled, true, "convergence Enabled kept on load")
	end)

	test("ot-309: prompts that stream in later are styled", function()
		local workspaceFake = newWorkspace()
		loadLabels(workspaceFake)
		local dais = newPrompt("ProximityPrompt", "Choose class", "Rift dais")
		workspaceFake:setDais(dais)
		workspaceFake._descendant:fire(dais)
		eq(dais.ObjectText, "Rift dais: Choose class", "late dais styled")
		eq(dais.UIOffset.Y, -64, "late dais offset")
		local delve = newPrompt("DelvePrompt", "Delve", "Central Rift")
		workspaceFake:setDelve(delve)
		workspaceFake._descendant:fire(newInstance("DelveAnchor"))
		workspaceFake._descendant:fire(delve)
		eq(delve.ObjectText, "Central Rift: Delve", "late delve styled")
		local convergence = newPrompt("ConvergencePrompt", "Open Convergence", "Beacon")
		workspaceFake:setConvergence(convergence)
		workspaceFake._descendant:fire(convergence)
		eq(convergence.ObjectText, "Rift pillar: Convergence", "late convergence styled")
		eq(convergence.UIOffset.Y, 64, "late convergence offset")
	end)

	test("ot-309: no pillar prompts is a quiet no-op", function()
		local workspaceFake = newWorkspace()
		loadLabels(workspaceFake)
		workspaceFake._descendant:fire(newInstance("Beacon"))
		workspaceFake._descendant:fire(newPrompt("OtherPrompt", "Open", "Other"))
		check(true, "missing prompts never error")
	end)

	test("ot-309: the script sends no remote and never writes Enabled", function()
		local src = fs.readFile(GAME .. "/places/hub/src/client/PillarPromptLabels.client.luau")
		check(string.find(src, "Rift dais: Choose class", 1, true) ~= nil, "dais label in script")
		check(string.find(src, "Central Rift: Delve", 1, true) ~= nil, "delve label in script")
		check(string.find(src, "Rift pillar: Convergence", 1, true) ~= nil, "convergence label in script")
		check(string.find(src, "DescendantAdded", 1, true) ~= nil, "watches for streamed parts")
		check(string.find(src, '"ClassDais"', 1, true) ~= nil, "finds the ClassDais model")
		check(string.find(src, '"DaisStone2"', 1, true) ~= nil, "finds the dais stone")
		check(string.find(src, '"DelvePrompt"', 1, true) ~= nil, "finds the Delve prompt")
		check(string.find(src, '"ConvergencePrompt"', 1, true) ~= nil, "finds the Convergence prompt")
		check(string.find(src, ".ObjectText", 1, true) ~= nil, "writes ObjectText")
		check(string.find(src, ".UIOffset", 1, true) ~= nil, "writes UIOffset")
		for _, banned in
			{
				"FireServer",
				"FireClient",
				"FireAllClients",
				"InvokeServer",
				"InvokeClient",
				"RemoteEvent",
				"RemoteFunction",
				".Enabled",
				".ActionText",
				".MaxActivationDistance",
				".KeyboardKeyCode",
				".GamepadKeyCode",
			}
		do
			check(string.find(src, banned, 1, true) == nil, "script never touches " .. banned)
		end
	end)
end

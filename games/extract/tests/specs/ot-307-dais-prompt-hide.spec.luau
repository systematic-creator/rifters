--!strict
-- Tests: OT-307, hide the class dais "Choose class" prompt on the client once
-- a Rifter has picked a class. The pure decision hides only for a valid picked
-- class, the live wiring follows the Class attribute and late-streamed dais
-- parts, and the script only writes the local prompt's Enabled.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local GAME = ctx.GAME
	local SHARED = ctx.SHARED
	local check = ctx.check
	local eq = ctx.eq
	local fs = ctx.fs
	local loadModule = ctx.loadModule
	local test = ctx.test

	print("ot-307 dais prompt hide")

	local kits = loadModule(SHARED .. "ClassKits.luau")
	local function identity(value: any): any
		return value
	end
	local classProfile = loadModule(SHARED .. "ClassProfile.luau", {
		script = { Parent = { ClassKits = kits } },
		require = identity,
	})
	local sanitize = classProfile.sanitize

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

	local function newPlayer(classValue: any): any
		local signal = newSignal()
		local player: any = { _class = classValue, _signal = signal }
		function player.GetAttribute(self: any, name: string): any
			if name == "Class" then
				return self._class
			end
			return nil
		end
		function player.GetAttributeChangedSignal(self: any, _name: string): any
			return self._signal
		end
		function player.setClass(self: any, value: any)
			self._class = value
			self._signal:fire()
		end
		return player
	end

	local function newPrompt(): any
		local prompt: any = { Name = "ProximityPrompt", Enabled = true }
		function prompt.IsA(_: any, className: string): boolean
			return className == "ProximityPrompt"
		end
		return prompt
	end

	local function newWorkspace(prompt: any): any
		local descendant = newSignal()
		local workspaceFake: any = { DescendantAdded = descendant, _descendant = descendant }
		function workspaceFake.setPrompt(self: any, nextPrompt: any)
			self._prompt = nextPrompt
		end
		workspaceFake._prompt = prompt
		function workspaceFake.FindFirstChild(self: any, name: string, _recursive: boolean?): any
			if name ~= "ClassDais" or not self._prompt then
				return nil
			end
			local current = self._prompt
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
		end
		return workspaceFake
	end

	local function loadHide(player: any, workspaceFake: any): any
		local shared: any = {}
		function shared.WaitForChild(_: any, name: string): any
			if name == "ClassProfile" then
				return classProfile
			end
			return nil
		end
		local replicated: any = {}
		function replicated.WaitForChild(_: any, _name: string): any
			return shared
		end
		local gameFake: any = {}
		function gameFake.GetService(_: any, name: string): any
			if name == "Players" then
				return { LocalPlayer = player }
			end
			return replicated
		end
		return loadModule(GAME .. "/places/hub/src/client/DaisPromptHide.client.luau", {
			game = gameFake,
			workspace = workspaceFake,
			require = identity,
			script = {},
		})
	end

	test("ot-307: picked class hides, nil or unknown value shows", function()
		local hide = loadHide(newPlayer(nil), newWorkspace(nil))
		for _, id in classProfile.Ids do
			eq(hide.shouldHide(id, sanitize), true, id .. " hides the prompt")
		end
		eq(hide.shouldHide(nil, sanitize), false, "no class shows the prompt")
		eq(hide.shouldHide("", sanitize), false, "empty value shows the prompt")
		eq(hide.shouldHide("nope", sanitize), false, "unknown id shows the prompt")
		eq(hide.shouldHide("Knight", sanitize), false, "ids are exact lowercase")
		eq(hide.shouldHide(" knight", sanitize), false, "leading space shows the prompt")
		eq(hide.shouldHide(42, sanitize), false, "a number shows the prompt")
		eq(hide.shouldHide(true, sanitize), false, "a boolean shows the prompt")
		eq(hide.shouldHide({}, sanitize), false, "a table shows the prompt")
		eq(hide.shouldHide({ "knight" }, sanitize), false, "a table holding an id shows the prompt")
	end)

	test("ot-307: apply only flips Enabled and reports the decision", function()
		local hide = loadHide(newPlayer(nil), newWorkspace(nil))
		local prompt = newPrompt()
		eq(hide.apply(prompt, "knight", sanitize), true, "picked class hides")
		eq(prompt.Enabled, false, "prompt disabled for a picked class")
		eq(hide.apply(prompt, nil, sanitize), false, "no class shows")
		eq(prompt.Enabled, true, "prompt enabled with no class")
		eq(hide.apply(prompt, "hacker", sanitize), false, "malformed class shows")
		eq(prompt.Enabled, true, "prompt enabled for a malformed class")
	end)

	test("ot-307: a picked Rifter starts hidden and an unpicked one starts shown", function()
		local pickedPrompt = newPrompt()
		loadHide(newPlayer("sexton"), newWorkspace(pickedPrompt))
		eq(pickedPrompt.Enabled, false, "picked class hides on load")
		local openPrompt = newPrompt()
		loadHide(newPlayer(nil), newWorkspace(openPrompt))
		eq(openPrompt.Enabled, true, "no class keeps the prompt on load")
		local badPrompt = newPrompt()
		loadHide(newPlayer("hacker"), newWorkspace(badPrompt))
		eq(badPrompt.Enabled, true, "malformed class keeps the prompt on load")
	end)

	test("ot-307: the prompt follows Class changes both ways", function()
		local prompt = newPrompt()
		local player = newPlayer(nil)
		loadHide(player, newWorkspace(prompt))
		eq(prompt.Enabled, true, "shown before the pick")
		player:setClass("drover")
		eq(prompt.Enabled, false, "hidden right after the pick")
		player:setClass(nil)
		eq(prompt.Enabled, true, "shown again when the class is cleared")
		player:setClass(42)
		eq(prompt.Enabled, true, "shown for a malformed change")
	end)

	test("ot-307: a dais that streams in later is hidden for a picked Rifter", function()
		local workspaceFake = newWorkspace(nil)
		local player = newPlayer("wayfarer")
		loadHide(player, workspaceFake)
		local prompt = newPrompt()
		workspaceFake:setPrompt(prompt)
		workspaceFake._descendant:fire(prompt)
		eq(prompt.Enabled, false, "late prompt hidden for a picked class")
	end)

	test("ot-307: no dais or prompt is a quiet no-op", function()
		local workspaceFake = newWorkspace(nil)
		local player = newPlayer("knight")
		loadHide(player, workspaceFake)
		player:setClass(nil)
		workspaceFake._descendant:fire(newPrompt())
		check(true, "missing dais never errors")
	end)

	test("ot-307: the script only sets the local prompt Enabled and sends no remote", function()
		local src = fs.readFile(GAME .. "/places/hub/src/client/DaisPromptHide.client.luau")
		check(string.find(src, "prompt.Enabled = not hide", 1, true) ~= nil, "only Enabled is written")
		check(string.find(src, 'GetAttributeChangedSignal("Class")', 1, true) ~= nil, "follows the Class attribute")
		check(string.find(src, "DescendantAdded", 1, true) ~= nil, "watches for streamed dais parts")
		check(string.find(src, '"ClassDais"', 1, true) ~= nil, "finds the ClassDais model")
		check(string.find(src, '"DaisStone2"', 1, true) ~= nil, "finds the south dais stone")
		check(string.find(src, 'FindFirstChildOfClass("ProximityPrompt")', 1, true) ~= nil, "finds its prompt")
		check(string.find(src, "ClassProfile", 1, true) ~= nil, "validates through ClassProfile")
		check(string.find(src, "sanitize", 1, true) ~= nil, "sanitizes the Class attribute")
		for _, banned in
			{
				"FireServer",
				"FireClient",
				"FireAllClients",
				"RemoteEvent",
				"RemoteFunction",
				"SetAttribute",
				".ActionText",
				".ObjectText",
				".MaxActivationDistance",
			}
		do
			check(string.find(src, banned, 1, true) == nil, "script never touches " .. banned)
		end
	end)
end

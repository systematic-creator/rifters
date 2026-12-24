--!strict
return function(ctx: any)
	local Settings = ctx.loadModule(ctx.SHARED .. "Settings.luau")
	local RemoteArgs = ctx.loadModule(ctx.SHARED .. "RemoteArgs.luau")
	local src = ctx.GAME .. "/shared/src/"

	ctx.test("Popups default to Full for new, older and malformed settings", function()
		ctx.eq(Settings.default().popups, "Full")
		ctx.eq(Settings.sanitize(nil).popups, "Full")
		ctx.eq(Settings.sanitize({ haptics = false }).popups, "Full")
		for _, value in { 1, false, {}, "off", "REDUCED", "", "Other" } do
			ctx.eq(Settings.sanitize({ popups = value }).popups, "Full")
		end
	end)

	ctx.test("Popup modes survive settings validation, save and reload", function()
		local onboarding = ctx.fs.readFile(src .. "server/Onboarding.luau")
		local fields = assert(onboarding:match("local SETTINGS_FIELDS.-=%s*(%b{})"))
		local schema = {}
		for key, kind in fields:gmatch('(%w+)%s*=%s*"(%w+)"') do
			ctx.check(Settings.Defaults[key] ~= nil, "known settings field " .. key)
			schema[key] = kind
		end
		ctx.eq(schema.popups, "string")
		for _, mode in { "Full", "Reduced", "Off", "unknown" } do
			local draft = Settings.default()
			draft.popups = mode
			local cleaned = assert(RemoteArgs.shallowTable(draft, schema))
			local saved = Settings.sanitize(cleaned)
			ctx.eq(Settings.sanitize(saved).popups, if mode == "unknown" then "Full" else mode)
		end
	end)

	ctx.test("Settings panel cycles and previews the popup mode", function()
		local panel = ctx.fs.readFile(src .. "client/SettingsPanel.luau")
		ctx.check(panel:find('Strings.get("settings.popups")', 1, true) ~= nil, "localized row")
		ctx.check(panel:find('Full = "Reduced", Reduced = "Off", Off = "Full"', 1, true) ~= nil, "cycle")
		ctx.check(panel:find("draft.popups = nextMode%[draft.popups%]%s+Device.preview%(draft%)") ~= nil, "preview")
	end)

	ctx.test("Combat popups apply saved and live settings", function()
		local combat = ctx.fs.readFile(src .. "client/CombatPopups.luau")
		local start = assert(combat:match("function CombatPopups%.start%(%)(.*)"))
		ctx.check(start:find("CombatPopups.setMode(Device.settings.popups)", 1, true) ~= nil, "read mode")
		ctx.check(start:find("applyMode%(%)%s+Device.onChange%(applyMode%)") ~= nil, "initial and live updates")
	end)
end

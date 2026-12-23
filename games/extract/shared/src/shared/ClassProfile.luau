--!strict
-- The saved class choice (OT-295, Bible rev 43 section 3.19, D65): pure helpers for the
-- profile's optional `class` field. Valid ids are exactly the 8 launch ids in
-- ClassKits.Ids; anything missing, unknown or malformed sanitizes to nil (unpicked), so
-- every Rifters profile written before this field existed loads unpicked with no version
-- bump. The server (ProfileStore) owns the choice: it sanitizes on load, publishes the
-- `Class` attribute and validates every change. Clients never set the class.
local ClassKits = require(script.Parent.ClassKits)

local ClassProfile = {}

-- The launch roster, in roster order (the same frozen table ClassKits publishes).
ClassProfile.Ids = ClassKits.Ids

local valid: { [string]: boolean } = {}
for _, id in ClassKits.Ids do
	valid[id] = true
end

-- True only for one of the 8 launch class ids (exact, lowercase match).
function ClassProfile.isValid(classId: any): boolean
	return type(classId) == "string" and valid[classId] == true
end

-- A stored class value cleaned for saving: the id itself when valid, else nil (unpicked).
function ClassProfile.sanitize(raw: any): string?
	if type(raw) == "string" and valid[raw] then
		return raw
	end
	return nil
end

-- The picked class of a profile (or of a raw stored value), or nil when unpicked.
function ClassProfile.of(profile: any): string?
	local raw = if type(profile) == "table" then profile.class else profile
	return ClassProfile.sanitize(raw)
end

-- True when a profile (or a raw stored value) has a valid class picked.
function ClassProfile.isPicked(profile: any): boolean
	return ClassProfile.of(profile) ~= nil
end

return table.freeze(ClassProfile)

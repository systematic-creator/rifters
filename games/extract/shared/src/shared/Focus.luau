--!strict
-- Focus stack for modal UI (pure; tested). Each opened panel or popup pushes an entry that
-- remembers what the gamepad had selected before; closing pops it and says what to select
-- again. The client (Nav.luau) does the Roblox side with GuiService.SelectedObject.
export type Entry = { id: string, previous: any?, [string]: any }
export type Stack = { entries: { Entry } }

local Focus = {}

function Focus.new(): Stack
	return { entries = {} }
end

function Focus.depth(stack: Stack): number
	return #stack.entries
end

function Focus.top(stack: Stack): Entry?
	return stack.entries[#stack.entries]
end

function Focus.find(stack: Stack, id: string): number?
	for i, e in stack.entries do
		if e.id == id then
			return i
		end
	end
	return nil
end

-- Opening an id that is already open moves it to the top and keeps its first `previous`.
function Focus.push(stack: Stack, entry: Entry)
	local at = Focus.find(stack, entry.id)
	if at then
		local old = table.remove(stack.entries, at) :: Entry
		entry.previous = old.previous
	end
	table.insert(stack.entries, entry)
end

-- Removes the entry (the top one when id is nil). Entries opened above it are removed too
-- (a parent closing takes its children with it). Returns the removed entry and any
-- children removed with it, top first.
function Focus.remove(stack: Stack, id: string?): (Entry?, { Entry })
	local at = if id then Focus.find(stack, id) else #stack.entries
	if not at or at < 1 then
		return nil, {}
	end
	local children: { Entry } = {}
	while #stack.entries > at do
		table.insert(children, table.remove(stack.entries) :: Entry)
	end
	return table.remove(stack.entries) :: Entry, children
end

-- Where selection goes after `entry` closes: what was selected before if it still exists,
-- else the entry below it (the caller picks a default), else nothing.
function Focus.restore(entry: Entry, isValid: (any) -> boolean): any?
	if entry.previous ~= nil and isValid(entry.previous) then
		return entry.previous
	end
	return nil
end

-- After a list is rebuilt, keep the cursor at the same row (clamped) instead of jumping.
function Focus.keepIndex(index: number?, count: number): number?
	if count <= 0 then
		return nil
	end
	if not index or index < 1 then
		return 1
	end
	return math.min(index, count)
end

return Focus

--!strict
-- Tests: OT-342, the faction panel says "rank" everywhere and shows how much
-- lifetime FP the next rank still needs.
-- Loaded by games/extract/tests/run.luau. Do not run this file directly.
return function(ctx: any)
	local check, eq, test = ctx.check, ctx.eq, ctx.test

	print("ot-342 faction rank wording")

	local src = ctx.fs.readFile(ctx.GAME .. "/shared/src/client/FactionPanel.luau")

	local function headerText(f: any): string
		local expr = src:match('(if f%.nextTierCp.-"Max rank")')
		check(expr ~= nil, "the shop header rank text is readable")
		local chunk = ctx.luau.load(`local f = ...\nreturn ({expr})`, { debugName = "ot-342 header" })
		local value = chunk(f)
		check(type(value) == "string", "the shop header rank text is a string")
		return value :: string
	end

	local function standingText(f: any, next: any): string
		local expr = src:match("(if next%s+then.-Max rank`)")
		check(expr ~= nil, "the standing card rank text is readable")
		local chunk = ctx.luau.load(`local f, next = ...\nreturn ({expr})`, { debugName = "ot-342 standing" })
		local value = chunk(f, next)
		check(type(value) == "string", "the standing card rank text is a string")
		return value :: string
	end

	test("ot-342: the shop header shows the remaining lifetime FP to the next rank", function()
		eq(headerText({ cpTotal = 40, nextTierCp = 100 }), "Next rank in 60 FP", "remaining lifetime FP")
		eq(headerText({ cpTotal = 100, nextTierCp = 100 }), "Next rank in 0 FP", "at the next rank threshold")
		eq(headerText({ cpTotal = 250, nextTierCp = 100 }), "Next rank in 0 FP", "past the next rank threshold")
		check(src:find("`{f.cp} FP`", 1, true) ~= nil, "the shop header still shows the spendable FP")
	end)

	test("ot-342: the shop header keeps the threshold text when lifetime FP is not a number", function()
		eq(headerText({ nextTierCp = 100 }), "Next rank at 100 FP", "missing cpTotal")
		eq(headerText({ cpTotal = "unknown", nextTierCp = 300 }), "Next rank at 300 FP", "non-number cpTotal")
	end)

	test("ot-342: the highest rank shows Max rank in the shop header and on the standing card", function()
		eq(headerText({ cpTotal = 2000 }), "Max rank", "shop header at the highest rank")
		eq(standingText({ cpTotal = 2000 }, nil), "2000 lifetime FP · Max rank", "standing card at the highest rank")
	end)

	test("ot-342: the standing card says rank and no longer says tier", function()
		local detail = standingText({ cpTotal = 40 }, 100)
		eq(detail, "40 / 100 lifetime FP to next rank", "standing card progress")
		check(detail:find("rank", 1, true) ~= nil, "the standing card says rank")
		check(detail:lower():find("tier", 1, true) == nil, "the standing card detail no longer says tier")
		local standing = src:match("local standing = card(.-)bar%(standing")
		check(standing ~= nil, "the standing card is readable")
		check((standing :: string):find("to next tier", 1, true) == nil, "the standing card no longer says next tier")
		check((standing :: string):find("Max tier", 1, true) == nil, "the standing card no longer says Max tier")
		check((standing :: string):find("next rank", 1, true) ~= nil, "the standing card source says next rank")
		check((standing :: string):find("Max rank", 1, true) ~= nil, "the standing card source says Max rank")
	end)
end

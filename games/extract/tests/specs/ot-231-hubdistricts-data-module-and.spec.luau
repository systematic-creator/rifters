--!strict
return function(ctx: any)
	local test, check = ctx.test, ctx.check
	local Vector3 = ctx.roblox.Vector3

	local function loadDistricts(maps: any): any
		return ctx.loadModule(ctx.SHARED .. "HubDistricts.luau", {
			script = { Parent = { MapList = "MapList" } },
			require = function(name: string)
				check(name == "MapList", "only MapList supplies district availability")
				return maps
			end,
		})
	end

	local districts = loadDistricts(ctx.MapList)
	local centre = Vector3.new(300, 12, -50)
	local width = 72

	local function point(angle: number, radius: number): Vector3
		local radians = math.rad(angle)
		return centre + Vector3.new(math.sin(radians) * radius, 0, -math.cos(radians) * radius)
	end

	local function sameAngle(a: number, b: number): boolean
		return math.abs((a - b + 180) % 360 - 180) < 1e-8
	end

	test("OT-231 hub wedges span the ring once, clockwise from Toonfield", function()
		local expectedIds = { "cartoon", "scifi", "horror", "western", "fantasy" }
		check(#districts.wedges == 5, "expected five sectors")
		local seen: { [string]: boolean } = {}
		local total = 0
		for index, wedge in districts.wedges do
			check(wedge.id == expectedIds[index] and wedge.order == index, "clockwise sector order")
			check(not seen[wedge.id], "duplicate sector id")
			seen[wedge.id] = true
			local span = (wedge.endAngle - wedge.startAngle) % 360
			total += span
			check(math.abs(width - span) < 1e-8, "equal sector widths")
			check(sameAngle(wedge.axis, (index - 1) * width), "axis must be centered on its sector")
			check(sameAngle(-math.deg(wedge.rotation), wedge.axis), "axis and Roblox yaw must agree")
			check(districts.forPoint(point(wedge.axis, 100), centre) == wedge, "axis lookup")
		end
		check(math.abs(total - 360) < 1e-8, "full circle exactly once")
	end)

	test("OT-231 hub point lookup leaves the camp core and outside ring neutral", function()
		check(districts.forPoint(centre, centre) == nil, "the centre is neutral")
		check(districts.forPoint(point(359, 59.9), centre) == nil, "just inside the core")
		check(districts.forPoint(point(0, 60), centre).id == "cartoon", "60 studs starts the ring")
		check(districts.forPoint(point(0, 140), centre).id == "cartoon", "outer edge still belongs to the ring")
		check(districts.forPoint(point(0, 140.1), centre) == nil, "beyond the ring is neutral")
		check(districts.forPoint(point(359, 100), centre).id == "cartoon", "north wraps around zero")
		check(
			districts.forPoint(point(0, 100) + Vector3.new(0, 120, 0), centre).id == "cartoon",
			"sector lookup projects onto the horizontal plane"
		)
	end)

	test("OT-231 hub seams follow the wedge boundaries with no extra seam inside Neon Spire or Rustline", function()
		check(#districts.seams == 5, "one edge per wedge")
		for index, seam in districts.seams do
			local from = districts.wedges[index]
			local to = districts.wedges[index % #districts.wedges + 1]
			check(seam.before == from.id and seam.after == to.id, "correct neighbors")
			check(sameAngle(seam.angle, from.endAngle) and sameAngle(seam.angle, to.startAngle), "shared boundary")
			check(districts.forPoint(point(seam.angle - 0.001, 100), centre) == from, "counterclockwise side")
			check(districts.forAngle(seam.angle) == to, "exact boundary is clockwise")
			check(districts.forPoint(point(seam.angle + 0.001, 100), centre) == to, "clockwise side")
			check(seam.isDistrictBoundary, "every seam separates distinct districts")
		end
	end)

	test("OT-231 hub names and availability come from the approved districts and registered genres", function()
		local names = { "Toonfield", "Neon Spire", "Hollow Lane", "Rustline", "Lumenwild" }
		local genres =
			{ { "cartoon" }, { "scifi", "cyberpunk" }, { "horror" }, { "postapoc", "western" }, { "fantasy" } }
		local registered: { [string]: boolean } = {}
		for _, map in ctx.MapList do
			registered[map.genre] = true
		end
		for index, wedge in districts.wedges do
			local expected = genres[index]
			local open = false
			check(#wedge.genreIds == #expected, "wrong number of genre IDs")
			for genreIndex, id in expected do
				check(wedge.genreIds[genreIndex] == id, "genre ID drift")
				open = open or registered[id] == true
			end
			check(wedge.name == names[index], "display name drift")
			check(wedge.open == open and wedge.locked == not open, "availability must track MapList")
		end
		local neon = loadDistricts({}).wedges[2]
		check(neon.locked, "Neon Spire is locked without a registered map")
		local counters = neon.fogLineFactionIds
		check(#counters == 2, "two fog-line counters")
		check(counters[1] == "scifi" and counters[2] == "cyberpunk", "preserve the two distinct factions")
	end)

	test("OT-231 either genre ID opens its shared wedge without opening others", function()
		local cases = {
			{ genre = "scifi", index = 2 },
			{ genre = "cyberpunk", index = 2 },
			{ genre = "postapoc", index = 4 },
			{ genre = "western", index = 4 },
		}
		for _, case in cases do
			local synthetic = loadDistricts({ { genre = case.genre } })
			for index, wedge in synthetic.wedges do
				local open = index == case.index
				check(wedge.open == open and wedge.locked == not open, "only the matching wedge opens")
			end
		end
	end)
end

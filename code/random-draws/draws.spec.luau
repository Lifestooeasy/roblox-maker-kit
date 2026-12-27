local T = require("../tests/harness")
local Draws = require("./src/Draws")

local BOX: Draws.Box = {
	chances = { { id = "common", percent = 80 }, { id = "rare", percent = 19 }, { id = "best", percent = 1 } },
	sure = { id = "rare", within = 10 },
}

T.it("a sound box has no problem", function()
	T.eq(Draws.problem(BOX), nil)
end)
T.it("a broken box is found", function()
	T.ok(Draws.problem({ chances = { { id = "a", percent = 90 } } }))
	T.ok(Draws.problem({ chances = { { id = "a", percent = 50 }, { id = "a", percent = 50 } } }))
	T.ok(Draws.problem({ chances = { { id = "a", percent = 100 } }, sure = { id = "b", within = 3 } }))
end)
T.it("what is shown is what comes: every step of the draw, before and at the promise", function()
	for _, misses in { 0, 8, 9, 30 } do
		local n, count = 100_000, {} :: { [string]: number }
		for i = 0, n - 1 do
			local id = Draws.roll(BOX, misses, i / n)
			count[id] = (count[id] or 0) + 1
		end
		for _, one in Draws.odds(BOX, misses) do
			T.near((count[one.id] or 0) / n * 100, one.percent, 0.002)
		end
	end
end)
T.it("nobody ever waits longer than promised", function()
	local misses, row, longest = 0, 0, 0
	for _ = 1, 200_000 do
		local id
		id, misses = Draws.roll(BOX, misses, math.random())
		row = if id == "common" then row + 1 else 0
		longest = math.max(longest, row)
	end
	T.eq(longest, 9)
end)
T.it("the ends of the draw", function()
	T.eq((Draws.roll(BOX, 0, 0)), "common")
	T.eq((Draws.roll(BOX, 9, 0)), "rare")
	T.eq((Draws.roll(BOX, 0, 1 - 2 ^ -53)), "best")
end)
T.it("a small chance never reads as 0", function()
	T.eq(Draws.words(12.5), "12.5%")
	T.eq(Draws.words(80), "80%")
	T.eq(Draws.words(0.05), "0.05%")
	T.eq(Draws.words(0), "0%")
end)
return T.finish

local T = require("../tests/harness")
local Reveal = require("./src/Reveal")
local it, ok, eq = T.it, T.ok, T.eq

it("hop, crack, open, shown: in this order, and short", function()
	ok(Reveal.LONG <= 3.5)
	local seen = {}
	for i = 0, math.ceil(Reveal.LONG * 60) + 1 do
		local p = Reveal.pose(i / 60)
		if seen[#seen] ~= p.phase then
			table.insert(seen, p.phase)
		end
		ok(p.high >= 0 and p.squash >= 0.75 - 1e-9 and p.squash <= 1)
		for _, share in { p.cracks, p.fall, p.beam, p.rise } do
			ok(share >= 0 and share <= 1)
		end
	end
	eq(table.concat(seen, " "), "hop crack open shown")
end)
it("skipping gives the finished picture", function()
	local p = Reveal.pose(Reveal.LONG + 0.001)
	eq(p.phase, "shown")
	eq(p.fall, 1)
	eq(p.rise, 1)
	eq(p.high, 0)
end)
it("the odds come from the weights, small ones are not rounded to nothing", function()
	eq(table.concat(Reveal.odds({ { "a", 70 }, { "b", 25 }, { "c", 5 } }), ", "), "a 70%, b 25%, c 5.0%")
	ok(Reveal.odds({ { "a", 9999 }, { "rare", 1 } })[2] == "rare 0.01%")
	T.breaks(function()
		Reveal.odds({ { "a", 0 } })
	end)
end)

return T.finish

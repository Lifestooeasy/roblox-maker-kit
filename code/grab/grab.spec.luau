local T = require("../tests/harness")
local Toss = require("./src/Toss")
local Share = require("./src/Share")
local it, ok, eq, near = T.it, T.ok, T.eq, T.near

local function flat()
	return 0, "ground"
end
local function carry(b: any, vx: number, seconds: number)
	local x = b.x
	for _ = 1, seconds * 60 do
		x += vx / 60
		Toss.pull(b, x, 8, b.z, 1 / 60)
	end
end
local function fall(b: any, dt: number, floor: any): { string }
	local heard = {}
	for _ = 1, 10 / dt do
		local what = Toss.step(b, dt, floor or flat)
		if what then
			table.insert(heard, what)
		end
	end
	return heard
end

it("the feet swing behind, and never too far", function()
	local b = Toss.take(0, 0, 0, 4)
	carry(b, 30, 1)
	ok(b.ox < -0.5, "behind")
	for _ = 1, 100 do
		Toss.pull(b, math.random(-500, 500), 8, math.random(-500, 500), 1 / 15)
		ok(math.sqrt(b.ox ^ 2 + b.oz ^ 2) <= Toss.OUT * 4 * 1.3 + 1e-6)
	end
end)
it("a throw keeps the finger's direction, is capped, bounces, lands and they get up", function()
	local b = Toss.take(0, 0, 0, 4)
	carry(b, 200, 0.5)
	Toss.let(b)
	eq(b.phase, "fly")
	near(b.vx, Toss.FAST, 0.01)
	local heard = fall(b, 1 / 60, nil)
	eq(heard[1], "bounce")
	eq(heard[#heard - 1], "landed")
	eq(heard[#heard], "up")
	eq(b.phase, "done")
	eq(b.y, 0)
end)
it("a slow frame rate lands near the same spot, and a roof is a floor", function()
	local function land(dt: number, floor: any): any
		local b = Toss.fly(0, 12, 0, 20, 5, 0, 4)
		fall(b, dt, floor)
		return b
	end
	near(land(1 / 60, nil).x, land(1 / 15, nil).x, 0.5)
	eq(land(1 / 60, function()
		return 6, "roof"
	end).y, 6)
end)
it("held is sent seldom, and only when something moved; a throw is one message", function()
	local out = {}
	local send = Share.sender(function(m)
		table.insert(out, m)
	end)
	local b = Toss.take(0, 0, 0, 4)
	for i = 1, 120 do -- two seconds at 60 a second, moving
		b.x = i
		send.held(i / 60, 1, b)
	end
	ok(#out <= 2 * Share.RATE + 1, `{#out} messages`)
	local before = #out
	for i = 121, 240 do
		send.held(i / 60, 1, b)
	end
	ok(#out <= before + 1, "still: nothing more")
	Toss.let(b)
	send.thrown(1, b)
	eq(out[#out][2], "fly")
	ok(Share.check(out[1]) and Share.check(out[#out]))
end)
it("nonsense from the network is refused, and too many are stopped", function()
	for _, bad in { "x", {}, { 1, "held", 1, 2 }, { 1, "held", 0 / 0, 1, 1 }, { 1, "held", 1e9, 1, 1 }, { 1, "fly", 0, 0, 0, math.huge, 0, 0 }, { 1, "eat", 1, 1, 1 }, { 1, "held", "1", 1, 1 } } :: { any } do
		eq(Share.check(bad), nil)
	end
	local gate, passed = Share.gate(8), 0
	for _ = 1, 100 do
		passed += if gate("a", 5) then 1 else 0
	end
	eq(passed, 8)
	ok(gate("a", 6.1) and gate("b", 5))
end)

return T.finish

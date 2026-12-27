-- lune run crowds/measure     what one person costs: thinking and walking (Crowd), and working out where all stand (the sums of Walkers, without Roblox moving parts)
-- Lune on your computer is not a phone: use it to compare before and after a change. For the truth use the MicroProfiler on a real phone.
local Crowd = require("./src/Crowd")
local Ways = require("./src/Ways")

local function park(count: number): any
	local crowd = Crowd.new({ seed = 3, ways = Ways.grid(20, 20, 12), money = 1e6 })
	for i = 1, 20 do
		local want = ({ "food", "fun", "rest" })[i % 3 + 1]
		crowd:place({ id = i, name = `Place {i}`, x = i * 11, z = i * 53 % 230, gives = { [want] = 1 }, price = 1, seats = 4, longest = 20 })
	end
	for i = 1, count do
		crowd:join({ point = 1 + i % 400 })
	end
	return crowd
end
local before = gcinfo()
local many = park(20000) -- so many that what is thrown away on the side hardly counts
print(string.format("memory: about %.1f KB each (%d people kept)", (gcinfo() - before) / 20000, #many.people))
many = nil
print("people   step a frame, microseconds   worst frame   where() for all")
for _, count in { 60, 200, 1000 } do
	park(count) -- warm
	local crowd = park(count)
	for _ = 1, 600 do
		crowd:step(1 / 60)
	end
	local frames, sum, worst = 60 * 60, 0, 0
	for _ = 1, frames do
		local from = os.clock()
		crowd:step(1 / 60)
		local took = os.clock() - from
		sum += took
		worst = math.max(worst, took)
	end
	local from = os.clock()
	for _ = 1, 1000 do
		for _, p in crowd.people do
			Crowd.where(p, crowd.now)
		end
	end
	local where = (os.clock() - from) / 1000
	print(string.format("%6d   %28.1f   %11.1f   %15.1f", count, sum / frames * 1e6, worst * 1e6, where * 1e6))
end

-- lune run random-draws/example
local Draws = require("./src/Draws")

local CHEST: Draws.Box = {
	chances = { { id = "Common", percent = 80 }, { id = "Rare", percent = 19.5 }, { id = "Legendary", percent = 0.5 } },
	sure = { id = "Rare", within = 10 },
}
assert(not Draws.problem(CHEST), Draws.problem(CHEST))

local misses = 8 -- comes from the player's save
for _, one in Draws.odds(CHEST, misses) do -- what the page shows
	print(one.id, Draws.words(one.percent))
end
local got, now = Draws.roll(CHEST, misses, math.random()) -- what the server does; in Roblox: Random.new():NextNumber()
print(`You got: {got}. A Rare or better within {Draws.left(CHEST, now)}`)

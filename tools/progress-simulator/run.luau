-- run.luau:
--   lune run run GAME.luau [players]          plays with the prices in the file; exit 1 when a goal comes at the wrong time
--   lune run run GAME.luau [players] solve    finds prices for the aimed minutes, prints them, and tries them on new players
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local Sim = require("./sim")

local file, players, solve = process.args[1], 200, false
for i = 2, #process.args do
	if process.args[i] == "solve" then
		solve = true
	else
		players = assert(tonumber(process.args[i]), `not a number of players: {process.args[i]}`)
	end
end
if not file then
	print("lune run run GAME.luau [players] [solve]")
	process.exit(2)
end
local game = luau.load(fs.readFile(file), { debugName = file })()

if solve then
	game.goals = Sim.solve(game, players)
	print("prices:")
	for _, g in game.goals do
		print(("  %-20s %d"):format(g.name, g.price))
	end
end
local bad = 0
print(("\n%-20s %10s %6s %8s %8s %8s %8s"):format("goal", "price", "aim", "median", "quick", "slow", "reached"))
for _, r in Sim.check(game, players) do
	bad += if r.off then 1 else 0
	print(("%-20s %10d %6.1f %8.1f %8.1f %8.1f %7.0f%% %s"):format(r.name, r.price, r.aim, r.median, r.early, r.late, r.reached * 100, if r.off then "WRONG" else ""))
end
print(`minutes of play; quick and slow: the 10th and 90th of 100 players. {bad} goals at the wrong time`)
process.exit(if bad > 0 then 1 else 0)

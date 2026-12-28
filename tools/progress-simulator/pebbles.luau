-- A small made-up game to try the simulator on: you dig pebbles, sometimes a gem; better tools dig more; new caves multiply what you find.
return {
	step = 2, -- seconds of play that one turn stands for
	patience = 180, -- a player buys a tool that pays for itself within this many seconds
	keen = { 0.7, 1 },
	earn = function(p, random)
		local found = (2 + p.add) * p.mult
		return if random() < 0.04 then found * 12 else found
	end,
	upgrades = {
		{ name = "Spoon", price = 30, grows = 1.6, add = 1, most = 8 },
		{ name = "Shovel", price = 400, grows = 1.7, add = 4, most = 8 },
		{ name = "Drill", price = 6000, grows = 1.8, add = 20, most = 8 },
	},
	goals = { -- minute: when the middle player shall get it. price: from `lune run run pebbles.luau 400 solve`
		{ name = "Lantern", minute = 2, mult = 1.5, price = 130 },
		{ name = "Second cave", minute = 6, mult = 2, price = 1200 },
		{ name = "Mine cart", minute = 14, mult = 2, price = 12000 },
		{ name = "Crystal cave", minute = 30, mult = 3, price = 130000 },
		{ name = "Deep cave", minute = 60, mult = 3, price = 1800000 },
	},
}

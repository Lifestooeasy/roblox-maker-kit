-- sim.luau: many made-up players play the progress of a game, step by step.
--   Sim.check(game, players, seed) -> { { name, aim, median, early, late, reached, off } }    with the prices the game has
--   Sim.solve(game, players, seed) -> a copy of game.goals with the prices that give each goal at its aimed minute
-- A player earns every step, buys an upgrade as soon as it pays itself back within `patience` seconds, and the next goal as soon as they can.
-- Some players are keener than others: each takes between `keen[1]` and `keen[2]` of what a step could give.
local Sim = {}

local function rng(seed: number): () -> number
	local state = seed % 4294967296
	return function()
		state = (state + 0x6D2B79F5) % 4294967296
		local t = state
		t = bit32.bxor(t, bit32.rshift(t, 15)) * (bit32.bor(t, 1)) % 4294967296
		t = bit32.bxor(t, (t + bit32.bxor(t, bit32.rshift(t, 7)) * bit32.bor(t, 61)) % 4294967296)
		return bit32.bxor(t, bit32.rshift(t, 14)) / 4294967296
	end
end

local function player(game: any, seed: number): any
	local random = rng(seed * 2654435761 % 4294967296)
	random()
	local keen = game.keen or { 0.7, 1 }
	return { coins = 0, add = 0, mult = 1, got = 0, t = 0, most = 0, owned = {}, random = random, keen = keen[1] + (keen[2] - keen[1]) * random() }
end

local function step(game: any, p: any)
	p.t += game.step
	p.coins += game.earn(p, p.random) * p.keen
	p.most = math.max(p.most, p.coins)
	-- upgrades: the one that pays back fastest first
	while true do
		local best, bestPrice, bestBack = nil, 0, math.huge
		for i, u in game.upgrades or {} do
			local n = p.owned[i] or 0
			if n < (u.most or math.huge) then
				local price = u.price * (u.grows or 1) ^ n
				local back = price / (u.add * p.mult * p.keen) * game.step
				if price <= p.coins and back <= (game.patience or 300) and back < bestBack then
					best, bestPrice, bestBack = i, price, back
				end
			end
		end
		if not best then
			break
		end
		p.coins -= bestPrice
		p.add += (game.upgrades[best] :: any).add
		p.owned[best] = (p.owned[best] or 0) + 1
	end
end

local function take(p: any, goal: any)
	p.coins -= goal.price
	p.got += 1
	p.mult *= goal.mult or 1
	p.most = p.coins
end

local function middle(list: { number }, share: number): number
	table.sort(list)
	return list[math.clamp(math.ceil(share * #list), 1, #list)]
end

local function tidy(n: number): number -- two figures, as a price is written
	if n < 10 then
		return math.max(1, math.floor(n + 0.5))
	end
	local unit = 10 ^ (math.floor(math.log10(n)) - 1)
	return math.floor(n / unit + 0.5) * unit
end

-- Goal after goal: everybody saves until the aimed minute; the price is what the middle player has had in hand by then.
function Sim.solve(game: any, players: number?, seed: number?): { any }
	local all = {}
	for i = 1, players or 200 do
		all[i] = player(game, (seed or 1) * 100003 + i)
	end
	local goals = {}
	for k, goal in game.goals do
		local found = table.clone(goal)
		found.price = math.huge
		local till = goal.minute * 60
		local hand = {}
		for i, p in all do
			-- look ahead on a copy, so that the player can go on from where they are once the price is known
			local q = table.clone(p)
			q.owned = table.clone(p.owned)
			local state = { 0 }
			local real = p.random
			local used = {}
			q.random = function()
				state[1] += 1
				used[state[1]] = used[state[1]] or real()
				return used[state[1]]
			end
			while q.t + game.step <= till do
				step(game, q)
			end
			hand[i] = q.most
			local n = 0
			p.random = function()
				n += 1
				return if used[n] ~= nil then used[n] else real()
			end
		end
		found.price = tidy(middle(hand, 0.5))
		assert(found.price > 0, `{goal.name}: nothing to save by minute {goal.minute}`)
		goals[k] = found
		for _, p in all do
			local limit = p.t + 4 * till + 3600
			while p.most < found.price and p.t < limit do
				step(game, p)
			end
			take(p, found)
		end
	end
	return goals
end

function Sim.check(game: any, players: number?, seed: number?): { any }
	local count = players or 200
	local times = {}
	for k in game.goals do
		times[k] = {}
	end
	local last = game.goals[#game.goals].minute * 60
	for i = 1, count do
		local p = player(game, (seed or 2) * 100003 + i)
		while p.got < #game.goals and p.t < 3 * last + 3600 do
			step(game, p)
			local goal = game.goals[p.got + 1]
			while goal and p.coins >= assert(goal.price, `{goal.name} has no price: run with "solve" first`) do
				take(p, goal)
				table.insert(times[p.got], p.t / 60)
				goal = game.goals[p.got + 1]
			end
		end
	end
	local rows = {}
	for k, goal in game.goals do
		local list = times[k]
		local reached = #list / count
		while #list < count do
			table.insert(list, math.huge)
		end
		local median = middle(list, 0.5)
		local room = math.max(goal.minute * (game.within or 0.1), 2 * game.step / 60)
		rows[k] = { name = goal.name, price = goal.price, aim = goal.minute, median = median, early = middle(list, 0.1), late = middle(list, 0.9), reached = reached, off = math.abs(median - goal.minute) > room }
	end
	return rows
end

return Sim

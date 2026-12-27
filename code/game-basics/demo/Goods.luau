--!strict
-- Goods.luau: what this game sells and gives away. On the server only: the codes are in here.
-- An id comes from the Creator Hub. 0 = there is none yet: nothing is sold or awarded, and nothing breaks.
return {
	products = { coins100 = { id = 0, give = function(saved: any)
		saved.coins += 100
	end } },
	passes = { vip = 0 },
	badges = { firstCoin = 0 },
	group = 0,
	daily = { 50, 75, 100, 150, 200, 300, 500 },
	playtime = { { minutes = 5, reward = 50 }, { minutes = 15, reward = 150 }, { minutes = 30, reward = 400 } },
	codes = { WELCOME = { reward = 100 } } :: { [string]: { reward: any, till: number? } },
}

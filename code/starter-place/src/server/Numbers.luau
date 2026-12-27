--!strict
-- Numbers.luau: every number of the game that you may want to change while it runs. The keys are the same on the Creator Hub, under Configs.
-- least and most: what a slip of the finger cannot go beyond.
return {
	["coins.press"] = { value = 1, least = 1, most = 100 }, -- coins for one press
	["press.most"] = { value = 12, least = 1, most = 50 }, -- presses that count in one second; faster than that is not a finger
}

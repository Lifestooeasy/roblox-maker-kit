--!strict
-- SaveShape.luau: what is kept of a player. To add something: put it into `blank`, and add ONE step that gives it to the older saves. For example:
--   steps = { function(saved) saved.hats = {} end }
return {
	blank = function(): { [string]: any }
		return { coins = 0 }
	end,
	steps = {} :: { (saved: any) -> () },
	problem = function(saved: any): string? -- a save with a problem is never written
		local coins = saved.coins
		if type(coins) ~= "number" or coins ~= coins or coins < 0 or coins == math.huge then
			return `coins cannot be {tostring(coins)}`
		end
		return nil
	end,
}

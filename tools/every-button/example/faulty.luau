return {
	script = "faulty.client.luau",
	scenes = { start = function() end },
	counts = {
		coins = function(world)
			return tonumber(world.game:GetService("Players"):GetChildren()[1].PlayerGui.Main.Count.Text) or 0
		end,
	},
}

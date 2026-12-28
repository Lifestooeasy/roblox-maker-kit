-- The screens of the kit's own ui-kit, as its example builds them.
return {
	modules = { kit = "../../../code/ui-kit/src" },
	script = "../../../code/ui-kit/example.luau",
	order = { "start", "shop", "pressed" },
	scenes = {
		start = function() end,
		shop = function(world, gui)
			world.press(gui.Main.View.Body.Shop)
		end,
		pressed = function(_, gui) -- the Shop tile as it looks while a finger is on it
			gui.Main.View.Body.Shop.Face.Position = UDim2.fromScale(0, 0.09)
		end,
	},
}

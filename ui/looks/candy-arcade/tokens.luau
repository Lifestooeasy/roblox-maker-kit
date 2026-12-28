-- Candy Arcade: a Theme for code/ui-kit. Put it beside Kit.luau and write  local kit = Kit.new(require(kitFolder.tokens))
local hex = Color3.fromHex
local function hue(top: string, bottom: string)
	return { top = hex(top), bottom = hex(bottom) }
end
local function face(file: string, weight: Enum.FontWeight?): Font
	return Font.new("rbxasset://fonts/families/" .. file .. ".json", weight or Enum.FontWeight.Regular)
end
local FAT, STRONG, PLAIN = face("LuckiestGuy"), face("BuilderSans", Enum.FontWeight.ExtraBold), face("BuilderSans", Enum.FontWeight.Medium)

return {
	page = hue("FF4FA0", "C91F78"), card = hue("FFFFFF", "FFE6F2"), line = hex("E6B3CF"), text = hex("4A1650"), dim = hex("A77FC4"), ink = hex("8E1254"),
	hue = { main = hue("2F8BF0", "0F52B5"), good = hue("45D05F", "147A2E"), gold = hue("FFCF3A", "C67F00"), danger = hue("F2453D", "A3151D"), quiet = hue("C9A8E0", "8E6FB0"), off = hue("8D8F99", "6A6C76") },
	role = {
		huge = { font = FAT, size = 40, outline = true }, title = { font = FAT, size = 22, outline = true }, button = { font = FAT, size = 18, outline = true },
		number = { font = FAT, size = 26, outline = true }, name = { font = STRONG, size = 16, outline = false }, body = { font = PLAIN, size = 15, outline = false },
		small = { font = STRONG, size = 12, outline = false },
	},
	round = { card = 40, button = 0.5 }, -- the button's as a share of its height
	pad = { small = 6, normal = 10, window = 16, between = 8 }, -- points; ui-kit keeps its own, use these in your screens
	touch = 44, time = { press = 0.08, quick = 0.18, bump = 0.25 },
}

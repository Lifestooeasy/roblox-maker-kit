-- Pow! as built: a Theme for code/ui-kit. Put it beside Kit.luau and write  local kit = Kit.new(require(kitFolder.tokens))
local hex = Color3.fromHex
local function hue(top: string, bottom: string)
	return { top = hex(top), bottom = hex(bottom) }
end
local function face(file: string, weight: Enum.FontWeight?): Font
	return Font.new("rbxasset://fonts/families/" .. file .. ".json", weight or Enum.FontWeight.Regular)
end
local FAT, STRONG, PLAIN = face("Bangers"), face("BuilderSans", Enum.FontWeight.ExtraBold), face("BuilderSans", Enum.FontWeight.Medium)

return {
	page = hue("3A1789", "FF8A3A"), card = hue("FFF4DE", "FFF4DE"), line = hex("1B0B33"), text = hex("1B0B33"), dim = hex("5A4A70"), ink = hex("1B0B33"),
	hue = { main = hue("7A3FF2", "7A3FF2"), good = hue("FF7A1F", "FF7A1F"), gold = hue("FFC62B", "FFC62B"), danger = hue("D42A2A", "D42A2A"), quiet = hue("8D63E6", "8D63E6"), off = hue("8D8F99", "6A6C76") },
	role = {
		huge = { font = FAT, size = 40, outline = true }, title = { font = FAT, size = 22, outline = true }, button = { font = FAT, size = 18, outline = true },
		number = { font = FAT, size = 26, outline = true }, name = { font = STRONG, size = 16, outline = false }, body = { font = PLAIN, size = 15, outline = false },
		small = { font = STRONG, size = 12, outline = false },
	},
	round = { card = 4, button = 0.07 }, -- the button's as a share of its height
	pad = { small = 6, normal = 10, window = 16, between = 8 }, -- points; ui-kit keeps its own, use these in your screens
	touch = 44, time = { press = 0.08, quick = 0.18, bump = 0.25 },
}

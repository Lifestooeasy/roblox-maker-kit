-- Shop Street: a Theme for code/ui-kit. Put it beside Kit.luau and write  local kit = Kit.new(require(kitFolder.tokens))
local hex = Color3.fromHex
local function hue(top: string, bottom: string)
	return { top = hex(top), bottom = hex(bottom) }
end
local function face(file: string, weight: Enum.FontWeight?): Font
	return Font.new("rbxasset://fonts/families/" .. file .. ".json", weight or Enum.FontWeight.Regular)
end
local FAT, STRONG, PLAIN = face("FredokaOne"), face("BuilderSans", Enum.FontWeight.ExtraBold), face("BuilderSans", Enum.FontWeight.Medium)

return {
	page = hue("8FD3FF", "4D8FE8"), card = hue("FFFAF0", "FFE9C2"), line = hex("7A4A2C"), text = hex("2C2350"), dim = hex("7A6A88"), ink = hex("123A30"),
	hue = { main = hue("2C6FE0", "174AB0"), good = hue("4ECB5F", "0B5422"), gold = hue("FFD84A", "E09A10"), danger = hue("F2453D", "A3151D"), quiet = hue("8AA0C4", "55688F"), off = hue("8D8F99", "6A6C76") },
	role = {
		huge = { font = FAT, size = 40, outline = true }, title = { font = FAT, size = 22, outline = true }, button = { font = FAT, size = 18, outline = true },
		number = { font = FAT, size = 26, outline = true }, name = { font = STRONG, size = 16, outline = false }, body = { font = PLAIN, size = 15, outline = false },
		small = { font = STRONG, size = 12, outline = false },
	},
	round = { card = 18, button = 0.18 }, -- the button's as a share of its height
	pad = { small = 6, normal = 10, window = 16, between = 8 }, -- points; ui-kit keeps its own, use these in your screens
	touch = 44, time = { press = 0.08, quick = 0.18, bump = 0.25 },
}

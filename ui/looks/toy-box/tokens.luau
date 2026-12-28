-- Toy Box: a Theme for code/ui-kit. Put it beside Kit.luau and write  local kit = Kit.new(require(kitFolder.tokens))
local hex = Color3.fromHex
local function hue(top: string, bottom: string)
	return { top = hex(top), bottom = hex(bottom) }
end
local function face(file: string, weight: Enum.FontWeight?): Font
	return Font.new("rbxasset://fonts/families/" .. file .. ".json", weight or Enum.FontWeight.Regular)
end
local FAT, STRONG, PLAIN = face("LuckiestGuy"), face("BuilderSans", Enum.FontWeight.ExtraBold), face("BuilderSans", Enum.FontWeight.Medium)

return {
	page = hue("8FD3FF", "4D8FE8"), card = hue("3FA0FF", "1D6FE0"), line = hex("E9F1FF"), text = hex("2A2350"), dim = hex("8EA4D6"), ink = hex("14306A"),
	hue = { main = hue("3FA6FF", "1760C4"), good = hue("35D65F", "137A2A"), gold = hue("FFD000", "B86A00"), danger = hue("F2453D", "A3151D"), quiet = hue("B9C6E8", "8EA4D6"), off = hue("8D8F99", "6A6C76") },
	role = {
		huge = { font = FAT, size = 40, outline = true }, title = { font = FAT, size = 22, outline = true }, button = { font = FAT, size = 18, outline = true },
		number = { font = FAT, size = 26, outline = true }, name = { font = STRONG, size = 16, outline = false }, body = { font = PLAIN, size = 15, outline = false },
		small = { font = STRONG, size = 12, outline = false },
	},
	round = { card = 44, button = 0.28 }, -- the button's as a share of its height
	pad = { small = 6, normal = 10, window = 16, between = 8 }, -- points; ui-kit keeps its own, use these in your screens
	touch = 44, time = { press = 0.08, quick = 0.18, bump = 0.25 },
}

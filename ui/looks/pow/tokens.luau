-- Pow!: a Theme for code/ui-kit. Put it beside Kit.luau and write  local kit = Kit.new(require(kitFolder.tokens))
local hex = Color3.fromHex
local function hue(top: string, bottom: string)
	return { top = hex(top), bottom = hex(bottom) }
end
local function face(file: string, weight: Enum.FontWeight?): Font
	return Font.new("rbxasset://fonts/families/" .. file .. ".json", weight or Enum.FontWeight.Regular)
end
local FAT, STRONG, PLAIN = face("Bangers"), face("BuilderSans", Enum.FontWeight.ExtraBold), face("BuilderSans", Enum.FontWeight.Medium)

return {
	page = hue("FFE14A", "FFB52A"), card = hue("FFF36B", "FFD21F"), line = hex("17122E"), text = hex("17122E"), dim = hex("5A5070"), ink = hex("17122E"),
	hue = { main = hue("2585F5", "0E4FA8"), good = hue("2FC257", "0B5A26"), gold = hue("FF8A1C", "C25A00"), danger = hue("F2453D", "A3151D"), quiet = hue("9A63FA", "5C2FB8"), off = hue("8D8F99", "6A6C76") },
	role = {
		huge = { font = FAT, size = 40, outline = true }, title = { font = FAT, size = 22, outline = true }, button = { font = FAT, size = 18, outline = true },
		number = { font = FAT, size = 26, outline = true }, name = { font = STRONG, size = 16, outline = false }, body = { font = PLAIN, size = 15, outline = false },
		small = { font = STRONG, size = 12, outline = false },
	},
	round = { card = 6, button = 0.05 }, -- the button's as a share of its height
	pad = { small = 6, normal = 10, window = 16, between = 8 }, -- points; ui-kit keeps its own, use these in your screens
	touch = 44, time = { press = 0.08, quick = 0.18, bump = 0.25 },
}

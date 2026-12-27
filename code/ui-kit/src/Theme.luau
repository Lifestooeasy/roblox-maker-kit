--!strict
-- Theme.luau: every colour, font, size and time in one place. All other files ask for a role ("card", "gold", "title"), none of them names a colour.
-- To give your game its own look, change this file and nothing else.
local hex = Color3.fromHex
local function font(file: string, weight: Enum.FontWeight): Font
	return Font.new("rbxasset://fonts/families/" .. file .. ".json", weight)
end

export type Hue = { top: Color3, bottom: Color3 }
export type Role = { font: Font, size: number, outline: boolean }
export type Theme = {
	page: Hue, card: Hue, line: Color3, text: Color3, dim: Color3, ink: Color3,
	hue: { [string]: Hue }, -- of buttons and tiles
	role: { [string]: Role }, -- of texts
	round: { card: number, button: number }, -- the button's as a share of its height
	touch: number, -- no button is smaller than this, in points
	time: { press: number, quick: number, bump: number },
}
local function hue(top: string, bottom: string): Hue
	return { top = hex(top), bottom = hex(bottom) }
end

local FAT, STRONG, PLAIN = font("Montserrat", Enum.FontWeight.Heavy), font("BuilderSans", Enum.FontWeight.ExtraBold), font("BuilderSans", Enum.FontWeight.Medium)
-- points; nothing below 12, or nobody can read it on a phone
local ROLE: { [string]: Role } = {
	huge = { font = FAT, size = 40, outline = true },
	title = { font = FAT, size = 22, outline = true },
	button = { font = FAT, size = 18, outline = true },
	number = { font = FAT, size = 26, outline = true },
	name = { font = STRONG, size = 16, outline = false },
	body = { font = PLAIN, size = 15, outline = false },
	small = { font = STRONG, size = 12, outline = false },
}
local HUES = {
	main = hue("5AA9FF", "2B6BE0"), good = hue("6BDC6E", "2F9E44"), gold = hue("FFD55A", "F0A020"),
	danger = hue("FF7B6B", "D43A2F"), quiet = hue("8A93B8", "5F6890"), off = hue("8D8F99", "6A6C76"),
}

return {
	Day = {
		page = hue("8FD3FF", "4D8FE8"), card = hue("FFFFFF", "E6EEFC"), line = hex("B9C8E8"), text = hex("1E2A4A"), dim = hex("5B688C"), ink = hex("16203A"),
		hue = HUES, role = ROLE, round = { card = 18, button = 0.26 }, touch = 44, time = { press = 0.08, quick = 0.18, bump = 0.25 },
	} :: Theme,
	Night = {
		page = hue("232A45", "10131F"), card = hue("343D61", "262D49"), line = hex("56618F"), text = hex("F3F6FF"), dim = hex("AEB8DA"), ink = hex("0A0D17"),
		hue = HUES, role = ROLE, round = { card = 18, button = 0.26 }, touch = 44, time = { press = 0.08, quick = 0.18, bump = 0.25 },
	} :: Theme,
}

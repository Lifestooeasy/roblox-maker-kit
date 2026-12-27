--!strict
-- Letters.luau: how wide a word is in the fat letters (Montserrat Heavy), without waiting for the engine. So a word is made to fit before it is drawn,
-- and a test can check every word of a game on every phone. The widths were read from the font, as shares of the TextSize.
--   Letters.wide("Shop")                  2.25
--   Letters.fit("Settings", 62, 18)       the TextSize at which it is at most 62 points wide with its outline, and never above 18
local Letters = { OUTLINE = 0.13 }

local WIDE: { [string]: number } = {}
for wide, letters in {
	[0.21] = "'", [0.26] = " !,.", [0.27] = "ijl", [0.32] = "-I", [0.36] = "/1f", [0.38] = "rt", [0.47] = "Jsz", [0.52] = "+235ac?", [0.55] = "6789EFSTevxyL",
	[0.58] = "0Zbdghknopqu", [0.63] = "4CPRXY&", [0.67] = "ABGHKNUV", [0.71] = "DOQ", [0.80] = "Mw%", [0.86] = "m", [1.00] = "W",
} :: { [number]: string } do
	for letter in string.gmatch(letters, ".") do
		WIDE[letter] = wide
	end
end

function Letters.wide(text: string): number
	local wide = 0.0
	for letter in string.gmatch(text, utf8.charpattern) do
		wide += WIDE[letter] or if #letter > 1 then 1 else 0.62 -- a sign it does not know: rather too wide than too narrow
	end
	return wide
end

function Letters.fit(text: string, room: number, most: number): number
	return math.floor(math.min(most, room / (Letters.wide(text) + 2 * Letters.OUTLINE)) * 4) / 4
end

-- 950 -> "950", 1234 -> "1,234", 12480 -> "12.4K": never more than five signs. Cut off, not rounded: it never says more than there is
function Letters.short(value: number): string
	local n = math.floor(math.max(0, value))
	if n < 1000 then
		return tostring(n)
	elseif n < 10000 then
		return string.format("%d,%03d", n // 1000, n % 1000)
	end
	for _, unit in { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } :: { { any } } do
		if n >= unit[1] then
			local x = n / unit[1]
			local text = if x >= 100 then string.format("%.0f", math.floor(x)) else string.format("%.1f", math.floor(x * 10 + 1e-6) / 10)
			return string.gsub(text, "%.0$", "") .. unit[2]
		end
	end
	return tostring(n)
end

return Letters

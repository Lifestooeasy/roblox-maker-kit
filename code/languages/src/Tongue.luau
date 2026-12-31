--!strict
-- Tongue.luau: a text as this player will read it. No Roblox in here; for English every text is what it was. Tongues.luau says whose language it is.
--   Tongue.of("Play")        "Jugar"; the text itself where there is no translation
--   Tongue.bare("ação")      "acao": letters of about the same width, one byte each, also for Cyrillic. For code that measures words by a table of Latin letters
--   Tongue.read(text)        both
--   Tongue.upper("común")    "COMÚN" (string.upper knows no accents)
--   Tongue.number(12500)     "12,500"; in the other languages "12 500", because there a comma begins the tenths
--   Tongue.with(say)         from now on; nil: English
local Tongue = {}

local MOST = 400 -- texts that are kept: clocks and numbers never stop being new
local say: ((string) -> string)? = nil
local kept: { [string]: string } = {}
local many = 0

Tongue.cut = "," -- between the thousands

function Tongue.with(new: ((string) -> string)?)
	say, kept, many = new, {}, 0
	Tongue.cut = if new then " " else ","
end
function Tongue.of(text: string): string
	if not say or not string.find(text, "%a%a") then -- "12 m", "x3" are the same everywhere
		return text
	end
	local there = kept[text]
	if there then
		return there
	end
	local ok, now = pcall(say, text)
	local out = if ok and type(now) == "string" and now ~= "" then now else text
	if many >= MOST then
		kept, many = {}, 0
	end
	kept[text], many = out, many + 1
	return out
end

local PLAIN: { [string]: string } = {}
for base, accents in { a = "áàâãä", c = "ç", e = "éèêë", i = "íìîïı", n = "ñ", o = "óòôõö", u = "úùûü", g = "ğ", s = "şß", A = "ÁÀÂÃÄ", C = "Ç", E = "ÉÈÊË", I = "ÍÌÎÏİ", N = "Ñ", O = "ÓÒÔÕÖ", U = "ÚÙÛÜ", G = "Ğ", S = "Ş", ["!"] = "¡", ["?"] = "¿", [" "] = "\u{A0}" } :: { [string]: string } do
	for _, code in utf8.codes(accents) do
		PLAIN[utf8.char(code)] = base
	end
end
-- Cyrillic: a Latin letter of about the same width stands in for each
for wide, letters in { m = "жмфшщыюъ—–", o = "º", c = "гзстэ", a = "абвдеёийклнопрухцчья", M = "ЖМФШЩЫЮЪ", D = "АБВГДЕЁЗИЙКЛНОПРСТУХЦЧЬЭЯ" } :: { [string]: string } do
	for _, code in utf8.codes(letters) do
		PLAIN[utf8.char(code)] = wide
	end
end
function Tongue.bare(text: string): string
	if not string.find(text, "[\128-\255]") then
		return text
	end
	return (string.gsub(text, "[\194-\244][\128-\191]*", PLAIN))
end
function Tongue.read(text: string): string
	return Tongue.bare(Tongue.of(text))
end
local LARGE: { [string]: string } = { ["ı"] = "I" }
for small, large in { ["áàâãä"] = "ÁÀÂÃÄ", ["ç"] = "Ç", ["éèêë"] = "ÉÈÊË", ["íìîï"] = "ÍÌÎÏ", ["ñ"] = "Ñ", ["óòôõö"] = "ÓÒÔÕÖ", ["úùûü"] = "ÚÙÛÜ", ["ğş"] = "ĞŞ" } :: { [string]: string } do
	local to = {}
	for _, code in utf8.codes(large) do
		table.insert(to, utf8.char(code))
	end
	local i = 0
	for _, code in utf8.codes(small) do
		i += 1
		LARGE[utf8.char(code)] = to[i]
	end
end
LARGE["ё"] = "Ё"
for code = 0x430, 0x44F do
	LARGE[utf8.char(code)] = utf8.char(code - 0x20)
end
function Tongue.upper(text: string): string -- string.upper knows no accents
	return (string.gsub(string.upper(text), "[\194-\244][\128-\191]*", LARGE))
end

function Tongue.number(n: number): string
	local text = string.format("%.0f", math.abs(n))
	local cut = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1" .. Tongue.cut)))
	return (if n < 0 then "-" else "") .. (if #text % 3 == 0 then string.sub(cut, 2) else cut)
end

return Tongue

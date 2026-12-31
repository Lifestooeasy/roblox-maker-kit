--!strict
-- Wording.luau: the rules for what the guide says. Pure, no Roblox.
--   Wording.count("Tap {Play}!") -> 2     words, as one reads them
--   Wording.plain(say) -> "Tap Play!"     without the braces
--   Wording.parts(say) -> { { text, accent } }     what is in {braces} gets the accent colour
--   Wording.read(say, translate?) -> say     in the player's language. A words table takes {..} for a parameter, so its rows have [..] where the line has braces
--   Wording.broken(say, wide, width) -> say     with a line break where two lines are as equal as can be, when one line is wider than `width` (wide: (plain text) -> its width)
--   Wording.wrong(steps) -> words?     the first thing that is wrong with a list of steps, or nil. Stage asks it before it begins, and a game's own check should as well
-- At most MOST words in a line, one accent, GOAL words on the card.
local Wording = { MOST = 8, GOAL = 4 }
local LEADS = { run = true, beside = true, home = true }

function Wording.plain(say: string): string
	return (string.gsub(say, "[{}]", ""))
end
function Wording.read(say: string, translate: ((string) -> string)?): string
	if not translate then
		return say
	end
	local asked = string.gsub(string.gsub(say, "{", "["), "}", "]")
	local told = translate(asked)
	return (string.gsub(string.gsub(told, "%[", "{"), "%]", "}"))
end
function Wording.count(say: string): number
	local n = 0
	for word in string.gmatch(Wording.plain(say), "%S+") do
		if string.find(word, "[%w\128-\255]") then -- a dash alone is no word
			n += 1
		end
	end
	return n
end
function Wording.parts(say: string): { { text: string, accent: boolean } }
	local out, from = {}, 1
	while from <= #say do
		local a, b, inner = string.find(say, "{([^{}]*)}", from)
		if not a or not b then
			break
		end
		if a > from then
			table.insert(out, { text = string.sub(say, from, a - 1), accent = false })
		end
		table.insert(out, { text = inner :: string, accent = true })
		from = b + 1
	end
	if from <= #say then
		table.insert(out, { text = string.sub(say, from), accent = false })
	end
	return out
end
function Wording.broken(say: string, wide: (string) -> number, width: number): string
	local plain = Wording.plain(say)
	if wide(plain) <= width then
		return say
	end
	local best, least, from = say, math.huge, 1
	while true do
		local at = string.find(say, " ", from, true)
		if not at then
			return best
		end
		local a, b = string.sub(say, 1, at - 1), string.sub(say, at + 1)
		local _, open = string.gsub(a, "{", "")
		local _, shut = string.gsub(a, "}", "")
		local worst = math.max(wide(Wording.plain(a)), wide(Wording.plain(b)))
		if open == shut and worst < least then -- never in the middle of the accent
			best, least = a .. "\n" .. b, worst
		end
		from = at + 1
	end
end

local function line(where: string, say: any): string?
	if type(say) ~= "string" or say == "" then
		return `{where}: no words`
	end
	local n = Wording.count(say)
	if n > Wording.MOST then
		return `{where}: {n} words, at most {Wording.MOST}: "{say}"`
	end
	local accents = 0
	for _, p in Wording.parts(say) do
		accents += if p.accent then 1 else 0
		if string.find(p.text, "[{}]") then
			return `{where}: a brace without its other half: "{say}"`
		end
	end
	return if accents > 1 then `{where}: {accents} accents, one is enough: "{say}"` else nil
end
function Wording.wrong(steps: { any }): string?
	local seen: { [string]: boolean }, funnel: { [number]: string } = {}, {}
	for i, step in steps do
		local id = step.id
		if type(id) ~= "string" or id == "" then
			return `step {i} has no id`
		elseif seen[id] then
			return `two steps are called {id}`
		end
		seen[id] = true
		if step.funnel then
			if funnel[step.funnel] then
				return `{id} and {funnel[step.funnel]} have the same funnel number`
			end
			funnel[step.funnel] = id
		end
		local bad = line(id, step.say)
		for n, again in step.again or {} do
			bad = bad or line(`{id}, again {n}`, again)
		end
		for name, other in step.lines or {} do
			bad = bad or line(`{id}, {name}`, other)
		end
		if bad then
			return bad
		elseif type(step.done) ~= "function" and type(step.shows) ~= "number" then
			return `{id} has no done(), and no seconds after which it is over (shows)`
		elseif step.lead and not LEADS[step.lead] then
			return `{id}: lead is run, beside or home, not {step.lead}`
		elseif step.lead and step.lead ~= "home" and not step.at then
			return `{id}: lead {step.lead} needs at()`
		elseif step.goal and (type(step.goal.words) ~= "string" or Wording.count(step.goal.words) > Wording.GOAL) then
			return `{id}: the card holds 1 to {Wording.GOAL} words`
		end
	end
	return nil
end
return Wording

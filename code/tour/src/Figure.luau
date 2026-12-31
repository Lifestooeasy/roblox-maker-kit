--!strict
-- Figure.luau: who the guide is: a table of picture sheets and motions. No pictures: the stand-in (Puppet) is drawn by code and does everything too. Pure, no Roblox.
--   Figure.plan(figure, motion) -> { motion, move, pictures?, own }     which pictures play and how he moves besides (Motion.MOVES). A motion that is missing falls back (INSTEAD), at the end to `idle` or `talk`
--   Figure.cell(figure, plan, t, left?) -> { image, x, y, w, h }?       the picture t seconds after that motion began; left: mirrored. nil: he has no pictures: draw the stand-in
--   Figure.drawn(figure) -> boolean     has he no pictures       Figure.wrong(figure) -> words?     what is wrong with the table
-- A FIGURE: { name, sheets = { [name] = "rbxassetid://..." }, cell = 256, row = 4, foot = 0.04, soft = 0.5, wide = 0.78, colours?,
--             motions = { [motion] = { sheet, cells = { 0, 1 }, rate = 8, once?, board? } } }
--   wide: how much of his box he fills from side to side, of its height
--   cells: counted from 0, row by row; rate: pictures a second; once: stays on the last one     foot: share of a cell that is empty under his feet     soft: how much of the kit's squash and bob is added to his own pictures (1 without pictures)
--   board: { x, y, w, h } in shares of a cell: where the sign is that he holds up (motion `sign`): the picture of the step (`holds`) is laid on it
--   body = { view, model, high }: no pictures at all but a real body that the game makes (Body.luau)
-- MOTIONS the kit asks for, all seen from the front or looking to the RIGHT: idle talk look run wave cheer shock sign sit. Only idle must be there.
export type Motion = { sheet: string, cells: { number }, rate: number, once: boolean?, board: { number }? }
export type Figure = { name: string, sheets: { [string]: string }?, motions: { [string]: Motion }?, cell: number?, row: number?, foot: number?, soft: number?, wide: number?, colours: { [string]: any }?, manner: Manner?, body: any? }
export type Manner = { come: string?, go: string?, run: string?, stuck: { string }? } -- his own way: the motion he comes with (out of the ground: he grows instead of popping up), goes with, runs with; what he does, one after the other, when somebody is stuck (instead of the hop)
export type Plan = { motion: string, move: string, pictures: Motion?, own: boolean }

local Figure = { STANDIN = { name = "Pip", wide = 0.94 } :: Figure }
local INSTEAD = { -- motion -> { pictures of, the kit's own move }: what plays when it is not there
	look = { "idle", "lean" }, run = { "idle", "waddle" }, talk = { "idle", "talk" }, point = { "look", "lean" }, cheer = { "wave", "cheer" }, thumb = { "cheer", "cheer" }, wave = { "talk", "wave" },
	shock = { "talk", "shock" }, oops = { "shock", "shock" }, sign = { "idle", "idle" }, sit = { "idle", "sit" }, sleep = { "sit", "sit" }, hungry = { "sit", "sit" },
	slide = { "run", "slide" }, rise = { "idle", "idle" }, sink = { "rise", "idle" }, flat = { "sit", "sit" }, trip = { "oops", "shock" },
} :: { [string]: { string } }

function Figure.drawn(figure: Figure): boolean
	return figure.sheets == nil or next(figure.sheets) == nil or figure.motions == nil or figure.motions.idle == nil or (figure.sheets[figure.motions.idle.sheet] or "") == ""
end
function Figure.plan(figure: Figure, motion: string): Plan
	local move = nil :: string?
	local at = motion
	if not Figure.drawn(figure) then
		local motions, sheets = figure.motions :: { [string]: Motion }, figure.sheets :: { [string]: string }
		for _ = 1, 6 do
			local m = motions[at]
			if m and (sheets[m.sheet] or "") ~= "" then
				return { motion = at, move = move or at, pictures = m, own = at == motion }
			end
			local other = INSTEAD[at] or { "idle", "idle" }
			move = move or other[2]
			at = other[1]
		end
		return { motion = "idle", move = move or "idle", pictures = motions.idle, own = false }
	end
	local other = INSTEAD[motion]
	return { motion = motion, move = if other then other[2] else "idle", pictures = nil, own = false }
end
function Figure.cell(figure: Figure, plan: Plan, t: number, left: boolean?): { image: string, x: number, y: number, w: number, h: number }?
	local m = plan.pictures
	if not m then
		return nil
	end
	local size, row = figure.cell or 256, figure.row or 4
	local n = math.floor(math.max(0, t) * m.rate)
	local i = m.cells[1 + (if m.once then math.min(n, #m.cells - 1) else n % #m.cells)]
	local x, y = i % row * size, i // row * size
	return { image = (figure.sheets :: { [string]: string })[m.sheet], x = if left then x + size else x, y = y, w = if left then -size else size, h = size }
end
function Figure.wrong(figure: Figure): string?
	if type(figure.name) ~= "string" then
		return "the figure has no name"
	end
	local body = figure.body
	if body and (type(body.view) ~= "function" or type(body.model) ~= "function") then
		return "a body needs view (for the screen) and model (for the world), both functions"
	end
	local motions, sheets = figure.motions or {} :: { [string]: Motion }, figure.sheets or {} :: { [string]: string }
	for name, m in motions do
		if not sheets[m.sheet] then
			return `{name}: there is no sheet "{m.sheet}"`
		elseif #m.cells == 0 or m.rate <= 0 then
			return `{name}: no cells, or no rate`
		end
	end
	return if next(motions) and not motions.idle then "a figure with pictures needs idle" else nil
end
return Figure

--!strict
-- Kit.luau: begin here. A kit is a look (Theme) and all that can be made with it. Nothing uploaded: only Roblox's own objects and fonts.
--   local kit = Kit.new(Theme.Day)
--   kit:screen, kit:button, kit:tile, kit:counter     each in a file of that name, which says what it takes
--   kit:text("title", "Hello", { Parent = body })     roles: Theme.role.  color = another colour
--   kit:card({ Size = size, gap = 8, pad = 12, child1, child2 })
local Make = require("./Make")
local Kit = { button = require("./Button"), tile = require("./Tile"), counter = require("./Counter"), screen = require("./Screen") } :: { [string]: any }
Kit.__index = Kit
local make = Make.make

function Kit.new(theme: any): any
	return setmetatable({ theme = theme }, Kit)
end

function Kit.text(self: any, role: string, words: string, more: { [any]: any }?): any
	local t, o: { [any]: any } = self.theme, more or {}
	local kind = t.role[role]
	assert(kind, `there is no text role "{role}" in the theme`)
	o.TextColor3, o.color = o.color or (if kind.outline then Color3.new(1, 1, 1) else t.text), nil
	o.Name, o.Text, o.FontFace, o.TextSize = o.Name or "Text", words, kind.font, o.TextSize or kind.size
	o.AutomaticSize = o.AutomaticSize or Enum.AutomaticSize.XY
	local label = make("TextLabel", o)
	if kind.outline then -- readable on any background, without a box behind it
		make("UIStroke", { Name = "Outline", Color = t.ink, Thickness = math.max(1.5, kind.size * 0.1), LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = label })
	end
	return label
end

function Kit.card(self: any, o: { [any]: any }): any
	local card = Make.col(o)
	Make.fade(card, self.theme.card)
	Make.corner(card, self.theme.round.card)
	make("UIStroke", { Color = self.theme.line, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card })
	return card
end

return Kit

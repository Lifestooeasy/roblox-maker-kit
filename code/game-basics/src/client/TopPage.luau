--!strict
-- TopPage.luau: shows a list that TopLists.luau has made.      TopPage.open(kit, screen, "Top 10", list, Letters.short)
local TopPage = {}

export type Place = { rank: number, userId: number, name: string, value: number }

function TopPage.open(kit: any, screen: any, title: string, list: { Place }, short: (value: number) -> string): any
	local rows = {}
	for _, place in list do
		local row = Instance.new("Frame")
		row.Name, row.BackgroundTransparency, row.Size = "Place" .. place.rank, 1, UDim2.new(1, 0, 0, 22)
		local name = kit:text("name", `{place.rank}  {place.name}`, { Name = "Who", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5) })
		local value = kit:text("name", short(place.value), { Name = "Value", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5) })
		name.Parent, value.Parent = row, row
		table.insert(rows, row)
	end
	if #rows == 0 then
		table.insert(rows, kit:text("body", "Nobody yet. Be the first!"))
	end
	return screen.popup(title, rows)
end

return TopPage

--!strict
-- Grid.luau: square cells, what stands on them, and what the cells under a piece in the hand say. No Roblox.
--   local grid = Grid.new(2, 30, 30)                        cells of 2 studs, 30 by 30, the middle of the land at 0, 0
--   local cells, fits = Grid.under(grid, x, z, turn, wide, deep, me)     each cell: { c, r, x, z, state }: "free" (green), "taken" (red), "out" (pale)
--   Grid.put(grid, id, x, z, turn, wide, deep)   Grid.take(grid, id)
local Grid = {}

export type Grid = { cell: number, cols: number, rows: number, taken: { [number]: any } }
export type Cell = { c: number, r: number, x: number, z: number, state: string }

function Grid.new(cell: number, cols: number, rows: number): Grid
	return { cell = cell, cols = cols, rows = rows, taken = {} }
end

-- The middle of column c, row r (from 0).
function Grid.middle(g: Grid, c: number, r: number): (number, number)
	return (c + 0.5 - g.cols / 2) * g.cell, (r + 0.5 - g.rows / 2) * g.cell
end

-- A piece of wide x deep studs that stands at x, z, turned by `turn` radians, lies on a cell if the cell's middle is inside it.
-- Also turned at any angle. A hair smaller than it is, so that neighbours that only touch are not in each other's way.
function Grid.under(g: Grid, x: number, z: number, turn: number, wide: number, deep: number, me: any): ({ Cell }, boolean)
	local cos, sin = math.cos(turn), math.sin(turn)
	local reach = math.sqrt(wide * wide + deep * deep) / 2
	local out: { Cell }, fits = {}, true
	for c = math.floor((x - reach) / g.cell + g.cols / 2), math.floor((x + reach) / g.cell + g.cols / 2) do
		for r = math.floor((z - reach) / g.cell + g.rows / 2), math.floor((z + reach) / g.cell + g.rows / 2) do
			local mx, mz = Grid.middle(g, c, r)
			local dx, dz = mx - x, mz - z
			if math.abs(dx * cos - dz * sin) < wide / 2 - 0.01 and math.abs(dx * sin + dz * cos) < deep / 2 - 0.01 then
				local state = "free"
				if c < 0 or r < 0 or c >= g.cols or r >= g.rows then
					state = "out"
				elseif g.taken[r * g.cols + c] ~= nil and g.taken[r * g.cols + c] ~= me then
					state = "taken"
				end
				fits = fits and state == "free"
				table.insert(out, { c = c, r = r, x = mx, z = mz, state = state })
			end
		end
	end
	return out, fits and #out > 0
end

function Grid.take(g: Grid, id: any)
	for at, who in g.taken do
		if who == id then
			g.taken[at] = nil
		end
	end
end

-- false: it does not fit, and nothing has changed.
function Grid.put(g: Grid, id: any, x: number, z: number, turn: number, wide: number, deep: number): boolean
	local cells, fits = Grid.under(g, x, z, turn, wide, deep, id)
	if not fits then
		return false
	end
	Grid.take(g, id)
	for _, cell in cells do
		g.taken[cell.r * g.cols + cell.c] = id
	end
	return true
end

return Grid

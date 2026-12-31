--!strict
-- Thin.luau: a drawing with fewer triangles, for far away. Corners that lie in one cell become one corner; the cells grow until few enough are left.
--   Thin(triangles, most) -> triangles        { a, b, c, color }, as Poly has them in p.triangles
--   local far = Poly.new(3); draw(far); far.triangles = Thin(far.triangles, 60); far:build("TreeFar")
-- Small things vanish first, the outline stays. It shrinks a little, since corners meet in their middle; with a dozen triangles left it is only half as high. It is quick, not clever: a far one drawn by hand looks better.
export type Tri = { a: Vector3, b: Vector3, c: Vector3, color: Color3 }

local function pass(tris: { Tri }, cell: number, lo: Vector3): { Tri }
	local sum, many = {} :: { [number]: Vector3 }, {} :: { [number]: number }
	local keys = table.create(#tris * 3) :: { number }
	local function key(p: Vector3): number
		local q = (p - lo) / cell
		local k = math.floor(q.X + 0.5) + math.floor(q.Y + 0.5) * 4096 + math.floor(q.Z + 0.5) * 4096 * 4096
		sum[k] = (sum[k] or Vector3.zero) + p
		many[k] = (many[k] or 0) + 1
		return k
	end
	for i, t in tris do
		keys[i * 3 - 2], keys[i * 3 - 1], keys[i * 3] = key(t.a), key(t.b), key(t.c)
	end
	local out, seen = {} :: { Tri }, {} :: { [string]: boolean }
	for i, t in tris do
		local p, q, r = keys[i * 3 - 2], keys[i * 3 - 1], keys[i * 3]
		if p ~= q and q ~= r and p ~= r then
			while p > q or p > r do -- the same triangle always begins with the same corner, and keeps its side
				p, q, r = q, r, p
			end
			local name = `{p} {q} {r}`
			local a, b, c = sum[p] / many[p], sum[q] / many[q], sum[r] / many[r]
			if not seen[name] and (b - a):Cross(c - a).Magnitude > 1e-4 then
				seen[name] = true
				table.insert(out, { a = a, b = b, c = c, color = t.color })
			end
		end
	end
	return out
end

return function(tris: { Tri }, most: number): { Tri }
	if #tris <= most then
		return tris
	end
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, t in tris do
		lo, hi = lo:Min(t.a):Min(t.b):Min(t.c), hi:Max(t.a):Max(t.b):Max(t.c)
	end
	local cell, out = (hi - lo).Magnitude / 40, tris
	repeat
		out = pass(tris, cell, lo)
		cell *= if #out > 2 * most then 1.5 else 1.18
	until #out <= most
	return out
end

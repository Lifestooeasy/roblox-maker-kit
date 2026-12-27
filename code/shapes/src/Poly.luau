--!strict
-- Poly.luau: low-poly shapes made by a script: flat facets, one colour each, nothing uploaded. IN A LOCALSCRIPT ONLY (see the README).
-- A Poly collects triangles; build() turns all of them into ONE MeshPart, which stands where they were drawn.
--   local p = Poly.new()                                                  a seed as well: Poly.new(3) crumples and tints in another way
--   p:box(cf, size, paint)                                                12 triangles
--   p:roof(cf, size, paint, gable)                                        a saddle roof, its ridge along X; gable: the paint of its two ends; 8
--   p:ball(cf, radii, paint, detail)                                      detail 0: 20, 1: 80, 2: 320
--   p:turned(cf, { { radius, height }, ... }, sides, paint, crumple)      from its foot to its top: trunk, cone, vase, rock; 2 x sides for each step
--   p:triangle(a, b, c, outwards, paint)                                  for all else
--   local part = p:build("Tree", true)                                    waits a moment. true: a round thing, in case it has to make do with a stand-in
-- paint: a Color3, or a function(middle, normal) that returns one: snow on whatever looks up, a darker foot.
local AssetService = game:GetService("AssetService")

local Poly = { MOST = 20_000 } -- triangles in one mesh: the limit of Roblox
Poly.__index = Poly

type Triangle = { a: Vector3, b: Vector3, c: Vector3, color: Color3 }
export type Paint = Color3 | (middle: Vector3, normal: Vector3) -> Color3
export type Poly = typeof(setmetatable({} :: { triangles: { Triangle }, random: Random, tint: number }, Poly))

function Poly.new(seed: number?): Poly
	return setmetatable({ triangles = {}, random = Random.new(seed or 1), tint = 0.05 }, Poly) -- tint: how much facets of one colour differ
end

function Poly.triangle(self: Poly, a: Vector3, b: Vector3, c: Vector3, outwards: Vector3, paint: Paint)
	local normal = (b - a):Cross(c - a)
	if normal.Magnitude < 1e-6 then
		return -- all three on one line
	elseif normal:Dot(outwards) < 0 then -- Roblox draws only the side from which the corners run counterclockwise
		b, c, normal = c, b, -normal
	end
	local color = if type(paint) == "function" then paint((a + b + c) / 3, normal.Unit) else paint :: Color3
	local by = self.random:NextNumber(-self.tint, self.tint)
	color = color:Lerp(if by > 0 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0), math.abs(by))
	table.insert(self.triangles, { a = a, b = b, c = c, color = color })
end

function Poly.box(self: Poly, cf: CFrame, size: Vector3, paint: Paint)
	local h = size / 2
	for _, axes in { { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }, { Vector3.yAxis, Vector3.zAxis, Vector3.xAxis }, { Vector3.zAxis, Vector3.xAxis, Vector3.yAxis } } do
		for side = -1, 1, 2 do
			local o, u, v = axes[1] * h * side, axes[2] * h, axes[3] * h
			local a, b, c, d = cf * (o - u - v), cf * (o + u - v), cf * (o + u + v), cf * (o - u + v)
			local out = cf:VectorToWorldSpace(axes[1] * side)
			self:triangle(a, b, c, out, paint)
			self:triangle(a, c, d, out, paint)
		end
	end
end

function Poly.roof(self: Poly, cf: CFrame, size: Vector3, paint: Paint, gable: Paint?)
	local x, y, z = size.X / 2, size.Y / 2, size.Z / 2
	local function at(px: number, py: number, pz: number): Vector3
		return cf * Vector3.new(px, py, pz)
	end
	for side = -1, 1, 2 do
		local slope = cf:VectorToWorldSpace(Vector3.new(0, z, side * 2 * y))
		self:triangle(at(-x, -y, side * z), at(x, -y, side * z), at(x, y, 0), slope, paint)
		self:triangle(at(-x, -y, side * z), at(x, y, 0), at(-x, y, 0), slope, paint)
		self:triangle(at(side * x, -y, -z), at(side * x, -y, z), at(side * x, y, 0), cf:VectorToWorldSpace(Vector3.xAxis * side), gable or paint)
	end
	local down = -cf.UpVector
	self:triangle(at(-x, -y, -z), at(x, -y, -z), at(x, -y, z), down, paint)
	self:triangle(at(-x, -y, -z), at(x, -y, z), at(-x, -y, z), down, paint)
end

-- A ball is an icosahedron whose triangles are cut into four, again and again.
local balls: { [number]: { { Vector3 } } } = {}
local function ball(detail: number): { { Vector3 } }
	if balls[detail] then
		return balls[detail]
	end
	local out: { { Vector3 } } = {}
	if detail <= 0 then
		local g = (1 + math.sqrt(5)) / 2
		local ring = {} :: { Vector3 }
		for _, s in { { 1, g }, { -1, g }, { 1, -g }, { -1, -g } } do
			for _, corner in { Vector3.new(0, s[1], s[2]), Vector3.new(s[1], s[2], 0), Vector3.new(s[2], 0, s[1]) } do
				table.insert(ring, corner)
			end
		end
		for i = 1, 12 do -- neighbours are 2 apart, all others further
			for j = i + 1, 12 do
				for k = j + 1, 12 do
					local a, b, c = ring[i], ring[j], ring[k]
					if (a - b).Magnitude < 2.1 and (b - c).Magnitude < 2.1 and (c - a).Magnitude < 2.1 then
						table.insert(out, { a.Unit, b.Unit, c.Unit })
					end
				end
			end
		end
	else
		for _, t in ball(detail - 1) do
			local ab, bc, ca = (t[1] + t[2]).Unit, (t[2] + t[3]).Unit, (t[3] + t[1]).Unit
			for _, small in { { t[1], ab, ca }, { ab, t[2], bc }, { ca, bc, t[3] }, { ab, bc, ca } } do
				table.insert(out, small)
			end
		end
	end
	balls[detail] = out
	return out
end
function Poly.ball(self: Poly, cf: CFrame, radii: Vector3, paint: Paint, detail: number?)
	for _, t in ball(detail or 1) do
		local a, b, c = cf * (t[1] * radii), cf * (t[2] * radii), cf * (t[3] * radii)
		self:triangle(a, b, c, (a + b + c) / 3 - cf.Position, paint)
	end
end

-- A step with radius 0 at the foot and at the top closes it. crumple: 0.1 moves every corner in or out by up to a tenth.
function Poly.turned(self: Poly, cf: CFrame, steps: { { number } }, sides: number, paint: Paint, crumple: number?)
	local rings, by = {} :: { { Vector3 } }, crumple or 0
	for i, step in steps do
		rings[i] = {}
		for j = 1, sides do
			local angle, r = j / sides * math.pi * 2, step[1] * (1 + self.random:NextNumber(-by, by))
			rings[i][j] = Vector3.new(math.cos(angle) * r, step[2], math.sin(angle) * r)
		end
	end
	for i = 1, #steps - 1 do
		local wider, higher = steps[i + 1][1] - steps[i][1], steps[i + 1][2] - steps[i][2]
		for j = 1, sides do
			local k = j % sides + 1
			local a, b, c, d = rings[i][j], rings[i][k], rings[i + 1][j], rings[i + 1][k]
			local middle = (a + b + c + d) / 4
			local out = cf:VectorToWorldSpace(Vector3.new(middle.X, 0, middle.Z).Unit * higher - Vector3.yAxis * wider)
			self:triangle(cf * a, cf * b, cf * d, out, paint)
			self:triangle(cf * a, cf * d, cf * c, out, paint)
		end
	end
end

local function ends(self: Poly): (Vector3, Vector3)
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, t in self.triangles do
		lo, hi = lo:Min(t.a):Min(t.b):Min(t.c), hi:Max(t.a):Max(t.b):Max(t.c)
	end
	return lo, hi
end

local busy = false -- a device has memory for only a few meshes that can still change: they are made one after the other
local function bake(self: Poly, middle: Vector3): any
	local mesh = (AssetService :: any):CreateEditableMesh()
	if not mesh then
		error("no memory for another editable mesh", 0)
	end
	local ok, part = pcall(function(): any
		for _, t in self.triangles do
			local face = mesh:AddTriangle(mesh:AddVertex(t.a - middle), mesh:AddVertex(t.b - middle), mesh:AddVertex(t.c - middle))
			local normal, color = mesh:AddNormal((t.b - t.a):Cross(t.c - t.a).Unit), mesh:AddColor(t.color, 1)
			mesh:SetFaceNormals(face, { normal, normal, normal })
			mesh:SetFaceColors(face, { color, color, color })
		end
		-- a mesh that can no longer change takes far less memory
		local result, content = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(mesh))
		if result ~= Enum.CreateContentResult.Success then
			error(`the mesh was not kept: {result.Name}`, 0)
		end
		return AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
	end)
	mesh:Destroy()
	return if ok then part else error(part, 0)
end

-- A plain box or ball of the same size and of the average colour.
local function plain(self: Poly, round: boolean?): BasePart
	local r, g, b, n = 0, 0, 0, #self.triangles
	for _, t in self.triangles do
		r, g, b = r + t.color.R, g + t.color.G, b + t.color.B
	end
	local part = Instance.new("Part")
	part.Color = Color3.new(r / n, g / n, b / n)
	if round then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, part
	end
	return part
end

-- Never fails because of the device: where there is no mesh to be had, the stand-in comes, with the attribute StandIn = the reason.
function Poly.build(self: Poly, name: string, round: boolean?): BasePart
	assert(#self.triangles > 0, `{name}: nothing has been drawn`)
	assert(#self.triangles <= Poly.MOST, `{name}: {#self.triangles} triangles, more than one mesh takes`)
	local lo, hi = ends(self)
	local middle = (lo + hi) / 2
	while busy do
		task.wait()
	end
	busy = true
	local ok, made = pcall(bake, self, middle)
	busy = false
	local part: BasePart = if ok then made else plain(self, round)
	if ok then
		part.Color = Color3.new(1, 1, 1) -- the colours are in the mesh
	else
		part.Size = hi - lo
		part:SetAttribute("StandIn", tostring(made))
	end
	part.Name, part.CFrame, part.Anchored, part.Material = name, CFrame.new(middle), true, Enum.Material.SmoothPlastic
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	return part
end

return Poly

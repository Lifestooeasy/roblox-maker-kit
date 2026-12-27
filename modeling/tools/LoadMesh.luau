--!strict
-- LoadMesh: builds a MeshPart from a module written by to_luau.py. Run it on the client.
--   local LoadMesh = require(path.to.LoadMesh)
--   local part = LoadMesh(require(path.to.Name), 4)   -- 4 studs tall
--   part.CFrame = CFrame.new(0, 2, 0)
--   part.Parent = workspace
-- In a published game, "Mesh / Image APIs" must be switched on for the experience (see the docs for EditableMesh).
local AssetService = game:GetService("AssetService")

export type Data = { name: string, tris: number, v: { number }, f: { number }, c: { number } }

return function(data: Data, height: number): MeshPart
	local mesh = AssetService:CreateEditableMesh()
	local colourIds: { [number]: number } = {}
	for t = 1, data.tris do
		-- three new corners for every face: nothing is shared, so every face stays flat
		local corners = table.create(3, 0)
		for k = 1, 3 do
			local i = (data.f[(t - 1) * 3 + k] - 1) * 3
			corners[k] = mesh:AddVertex(Vector3.new(data.v[i + 1], data.v[i + 2], data.v[i + 3]) * height)
		end
		local face = mesh:AddTriangle(corners[1], corners[2], corners[3])
		local rgb = data.c[t]
		local colour = colourIds[rgb]
		if not colour then
			colour = mesh:AddColor(Color3.fromRGB(bit32.rshift(rgb, 16), bit32.band(bit32.rshift(rgb, 8), 255), bit32.band(rgb, 255)), 1)
			colourIds[rgb] = colour
		end
		mesh:SetFaceColors(face, { colour, colour, colour })
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh))
	part.Name = data.name
	part.Anchored = true
	return part
end

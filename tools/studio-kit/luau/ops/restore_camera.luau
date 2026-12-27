-- op: restore the camera captured by the first camera op. ARGS = { cf = {12 numbers}, fov, type }
local cam = workspace.CurrentCamera
cam.CFrame = CFrame.new(table.unpack(ARGS.cf))
cam.FieldOfView = ARGS.fov
pcall(function() cam.CameraType = Enum.CameraType[ARGS.type] end)
return HttpService:JSONEncode({ ok = true })

-- op (Client datamodel, during Play): Studio resets the simulated orientation to landscape when Play starts,
-- so a portrait shot must set it again from the Client. ARGS = { orientation = "Portrait" | "LandscapeLeft" | ... }
-- Waits 1 s, then reports the viewport so the driver can verify the orientation took (no silent fallback).
local svc = game:GetService("StudioDeviceSimulatorService")
svc:SetOrientationAsync(Enum.ScreenOrientation[ARGS.orientation])
task.wait(1)
local vp = workspace.CurrentCamera.ViewportSize
return HttpService:JSONEncode({ ok = true, orientation = ARGS.orientation, viewport = { vp.X, vp.Y } })

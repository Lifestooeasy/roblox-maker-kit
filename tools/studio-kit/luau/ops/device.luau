-- op (Edit datamodel only; errors during Play): pick an emulated device. ARGS = { device = id | "none", orientation? }
local svc = game:GetService("StudioDeviceSimulatorService")
if ARGS.device == "none" then
	svc:StopSimulationAsync()
else
	svc:SetDeviceAsync(ARGS.device)
	pcall(function() svc:SetScalingModeAsync(Enum.DeviceSimulatorScalingMode.FitToWindow) end)
	if ARGS.orientation then svc:SetOrientationAsync(Enum.ScreenOrientation[ARGS.orientation]) end
end
task.wait(0.3)
local vp = workspace.CurrentCamera.ViewportSize
return HttpService:JSONEncode({ ok = true, device = ARGS.device, viewport = { vp.X, vp.Y } })

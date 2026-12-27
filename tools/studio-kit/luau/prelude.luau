-- Shared prelude for studio-kit ops (inlined by kit/luau_ops.py). Read-only helpers; creates no instances.
local HttpService = game:GetService("HttpService")
local function resolve(path: string): Instance?
	local parts = string.split(path, ".")
	local cur: Instance? = nil
	local first = table.remove(parts, 1)
	if first == "game" then
		cur = game
	elseif first == "LocalPlayer" then
		cur = game:GetService("Players").LocalPlayer
	elseif first == "workspace" or first == "Workspace" then
		cur = workspace
	else
		local ok, svc = pcall(function() return game:GetService(first) end)
		cur = if ok then svc else game:FindFirstChild(first)
	end
	for _, name in parts do
		if not cur then return nil end
		cur = cur:FindFirstChild(name) or (cur == game and (pcall(function() return game:GetService(name) end) and game:GetService(name)) or nil)
	end
	return cur
end

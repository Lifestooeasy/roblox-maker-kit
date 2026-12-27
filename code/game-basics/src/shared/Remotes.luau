--!strict
-- Remotes.luau: one place for all calls between the devices and the server. Both sides give it the same list:
--   local calls = Remotes.new({
--       buy = { Checks.text(20), Checks.whole(1, 10), most = 5 },     a check for each value that comes along; 5 in a second, 10 if you say nothing
--       toast = {},                                                   from the server to a device nothing has to be checked
--   })
-- server:   calls.buy.on(function(player, what, count) end)     calls.toast.to(player, "Hello")     calls.toast.all("Hello")
-- device:   calls.buy.send("Hat", 1)                            calls.toast.on(function(text) end)
-- What does not fit, or comes too fast, never reaches your function. In Studio the output says so.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Checks = require("./Checks")
local Limit = require("./Limit")
local Remotes = {}

export type Row = { [number]: Checks.Check, most: number? }
export type Call = {
	on: (fn: (...any) -> ()) -> RBXScriptConnection,
	send: (...any) -> (), -- device to server
	to: (player: Player, ...any) -> (), -- server to one device
	all: (...any) -> (), -- server to every device
}

function Remotes.new(rows: { [string]: Row }): { [string]: Call }
	local isServer = RunService:IsServer()
	local folder: Instance
	if isServer then
		folder = Instance.new("Folder")
		folder.Name = "Calls"
		for name in rows do
			local remote = Instance.new("RemoteEvent")
			remote.Name, remote.Parent = name, folder
		end
		folder.Parent = ReplicatedStorage -- last: a device finds all of them or none
	else
		folder = ReplicatedStorage:WaitForChild("Calls")
	end

	local limit = Limit.new(os.clock)
	if isServer then
		Players.PlayerRemoving:Connect(limit.forget)
	end

	local calls: { [string]: Call } = {}
	for name, row in rows do
		local remote = folder:WaitForChild(name) :: RemoteEvent
		calls[name] = {
			on = function(fn)
				if not isServer then
					return remote.OnClientEvent:Connect(fn)
				end
				return remote.OnServerEvent:Connect(function(player: Player, ...: any)
					local values = { ... }
					if not limit.ok(player, name, row.most or 10) then
						return
					end
					local wrong = Checks.wrong(row, values)
					if wrong then
						if RunService:IsStudio() then -- not on a live server: somebody could fill the log with it
							warn(`[Remotes] {name}: value {wrong} does not fit ({tostring(values[wrong])})`)
						end
						return
					end
					fn(player, table.unpack(values, 1, #row)) -- what comes on top of that is dropped
				end)
			end,
			send = function(...)
				remote:FireServer(...)
			end,
			to = function(player, ...)
				remote:FireClient(player, ...)
			end,
			all = function(...)
				remote:FireAllClients(...)
			end,
		}
	end
	return setmetatable(calls, { __index = function(_, name)
		error(`there is no call "{name}" in the list`, 2)
	end }) :: any
end

return Remotes

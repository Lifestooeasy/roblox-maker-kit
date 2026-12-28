--!strict
-- example.server.luau: a Script in ServerScriptService of the starter place. It passes on what one player does, after checking it.
-- The folder `src` lies in ReplicatedStorage under the name "Grab".
local Players, ReplicatedStorage = game:GetService("Players"), game:GetService("ReplicatedStorage")
local Share = require(ReplicatedStorage:WaitForChild("Grab"):WaitForChild("Share") :: ModuleScript) :: any

local remote = Instance.new("UnreliableRemoteEvent") -- for the hand: a lost one does not matter
remote.Name, remote.Parent = "GrabHeld", ReplicatedStorage
local thrown = Instance.new("RemoteEvent") -- for the throw: it must arrive
thrown.Name, thrown.Parent = "GrabThrown", ReplicatedStorage

local gate = Share.gate(Share.RATE + 3)
local function relay(event: any, player: Player, message: unknown)
	local ok = Share.check(message)
	if ok and gate(player, os.clock()) then
		for _, other in Players:GetPlayers() do
			if other ~= player then
				event:FireClient(other, player.UserId, ok)
			end
		end
	end
end
remote.OnServerEvent:Connect(function(player, message)
	relay(remote, player, message)
end)
thrown.OnServerEvent:Connect(function(player, message)
	relay(thrown, player, message)
end)

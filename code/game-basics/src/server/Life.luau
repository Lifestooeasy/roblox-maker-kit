--!strict
-- Life.luau: coming, staying, leaving, and the end of a server. In one place, so that nothing is forgotten. SERVER ONLY.
--   Life.start({
--       saves = saves,
--       ready = function(player, saved) end,       their save is there: show it, give what is open
--       leaving = function(player, saved) end,     the last moment to change the save (nil when it never came)
--       minute = function() end,                   once a minute, before everything is written
--       tell = function(text) end,                 a message for everybody: an update is coming
--   })
-- Devices read player:GetAttribute("Save"): "loading", "ready", "refused" (it could not be opened: say so, and let nobody play on as if they were new).
local Players = game:GetService("Players")
local Life = {}

export type Env = {
	saves: any,
	ready: (player: Player, saved: any) -> (),
	leaving: ((player: Player, saved: any) -> ())?,
	minute: (() -> ())?,
	tell: ((text: string) -> ())?,
}

function Life.start(env: Env)
	local saves = env.saves
	local function try(what: string, fn: any, ...: any) -- one broken function must not keep the others from saving
		if fn then
			local ok, why = pcall(fn, ...)
			if not ok then
				warn(`[Life] {what}: {why}`)
			end
		end
	end

	local function come(player: Player)
		player:SetAttribute("Save", "loading")
		local saved = saves:join(player.UserId) -- waits until it is there
		if saved and player.Parent then
			try("ready", env.ready, player, saved)
		end
		player:SetAttribute("Save", saves:state(player.UserId))
	end
	local gone: { [Player]: boolean } = {}
	local function go(player: Player)
		if not gone[player] then -- the end of a server and leaving can come both
			gone[player] = true
			try("leaving", env.leaving, player, saves:get(player.UserId))
			saves:leave(player.UserId)
		end
	end

	Players.PlayerAdded:Connect(come)
	for _, player in Players:GetPlayers() do -- who was here before this script
		task.spawn(come, player)
	end
	Players.PlayerRemoving:Connect(go)
	game:BindToClose(function() -- Roblox gives 30 seconds
		for _, player in Players:GetPlayers() do
			go(player)
		end
		saves:close()
	end)

	-- You have pressed "Restart Servers" with a delay, or Roblox does repairs. The server knows it some minutes before.
	local restart: any = (game :: any).ServerRestartScheduled
	restart:Connect(function(at: any)
		local function left(): number
			return at.UnixTimestamp - os.time()
		end
		saves:writeAll()
		if env.tell then
			local minutes = math.max(1, math.ceil(left() / 60))
			env.tell(`Update in about {minutes} {if minutes == 1 then "minute" else "minutes"}. All you have is saved.`)
			if left() > 90 then
				task.wait(left() - 60)
				env.tell("Update in about 1 minute. All you have is saved.")
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(60)
			try("minute", env.minute)
			saves:writeAll()
		end
	end)
end

return Life

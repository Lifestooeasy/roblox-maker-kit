--!strict
-- Share.luau: shows other players what one player does with somebody, with few and small messages.
--   * While held: where the point above the head is, at most RATE times a second and only if it moved. The others glide towards it.
--   * The throw: one message with place and speed. Every device works out the same flight and landing by itself (Toss), so nothing else is sent.
-- A message is { id, kind, x, y, z, vx?, vy?, vz? }. No Roblox in here: the same code checks it on the server.
local Share = {}
Share.RATE = 5 -- messages a second while held
Share.LEAST = 0.75 -- studs: a smaller move is not sent
Share.FAR = 4000 -- studs: a place farther out than this is nonsense
Share.SPEED = 80 -- studs a second: faster than any throw

export type Message = { any }

function Share.sender(send: (Message) -> ())
	local last, x, y, z = -math.huge, math.huge, math.huge, math.huge
	return {
		held = function(now: number, id: number, b: any)
			if now - last < 1 / Share.RATE or (math.abs(b.x - x) + math.abs(b.y - y) + math.abs(b.z - z)) < Share.LEAST then
				return
			end
			last, x, y, z = now, b.x, b.y, b.z
			send({ id, "held", math.round(x * 10) / 10, math.round(y * 10) / 10, math.round(z * 10) / 10 })
		end,
		thrown = function(id: number, b: any) -- call right after Toss.let
			x = math.huge
			send({ id, "fly", b.x, b.y, b.z, b.vx, b.vy, b.vz })
		end,
	}
end

-- Never trust what comes over the network: right shape, real numbers, inside the world. Returns the message or nil.
function Share.check(message: unknown): Message?
	if type(message) ~= "table" then
		return nil
	end
	local m = message :: { any }
	local count = if m[2] == "held" then 5 elseif m[2] == "fly" then 8 else 0
	if count == 0 or #m ~= count then
		return nil
	end
	for i = 1, count do
		if i ~= 2 then
			local n = m[i]
			local most = if i == 1 then 1e6 elseif i <= 5 then Share.FAR else Share.SPEED
			if type(n) ~= "number" or n ~= n or math.abs(n) > most then
				return nil
			end
		end
	end
	return m
end

-- On the server: at most `rate` messages a second from each player. Returns a function: may this one pass?
function Share.gate(rate: number)
	local count: { [any]: { t: number, n: number } } = {}
	return function(who: any, now: number): boolean
		local c = count[who]
		if not c or now - c.t >= 1 then
			count[who] = { t = now, n = 1 }
			return true
		end
		c.n += 1
		return c.n <= rate
	end
end

return Share

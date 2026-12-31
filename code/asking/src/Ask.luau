--!strict
-- Ask.luau: a request that gives up after some seconds, and still takes the answer when it comes late. DEVICE. No Roblox in here.
--   local ask = Ask.new(function(...) return remote:InvokeServer(...) end, { late = function(what, ...) end })
--   local ok, a, b = ask("buy", "Hat")        false, "no answer" after 12 seconds; false, "lost" when the call itself failed. Yields
-- InvokeServer waits for ever for an answer that never comes, and the page that asked is locked with it. Giving up means: the page is free again.
-- The server may have done it all the same: so `late` gets the answer that came after all. Take the new state from it, never just try again with something that costs.
local Ask = { SECONDS = 12 }

export type Options = { late: ((what: any, ...any) -> ())?, seconds: number?, delay: any?, cancel: any?, spawn: any? }

function Ask.new(call: (...any) -> ...any, o: Options?): (...any) -> ...any
	local with: Options = o or {}
	local delay, cancel, spawn = with.delay or task.delay, with.cancel or task.cancel, with.spawn or task.spawn
	return function(...: any): ...any
		local args, asks = table.pack(...), coroutine.running()
		local got: any, waits, over = nil, false, false
		local function ends(...: any)
			over, got = true, table.pack(...)
			if waits then
				waits = false
				spawn(asks)
			end
		end
		spawn(function()
			local said = table.pack(pcall(call, table.unpack(args, 1, args.n)))
			if over then
				if said[1] and with.late then
					with.late(args[1], table.unpack(said, 2, said.n))
				end
			elseif said[1] then
				ends(table.unpack(said, 2, said.n))
			else
				ends(false, "lost")
			end
		end)
		if not over then
			local clock = delay(with.seconds or Ask.SECONDS, function()
				if not over then
					ends(false, "no answer")
				end
			end)
			waits = true
			coroutine.yield()
			if got[2] ~= "no answer" then
				cancel(clock)
			end
		end
		return table.unpack(got, 1, got.n)
	end
end

return Ask

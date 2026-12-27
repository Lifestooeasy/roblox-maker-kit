--!strict
-- Saves.luau: the save of every player on this server, from joining to leaving. SERVER ONLY.
-- What it promises:
--   * Nothing is written before a save has been loaded. A failed load is tried again; it never turns into an empty save.
--   * A save that cannot be opened is left alone ("refused").
--   * A save with a problem in it is not written; the last sound one stays.
-- What it does NOT do: lock a save against a second server. For a game with real players use ProfileStore instead of this file (see the README).
local Versions = require("./Versions")

local Saves = {}
Saves.__index = Saves

export type Store = { read: (key: string) -> any, write: (key: string, saved: any) -> () } -- both may yield, and error when it did not work
export type Env = {
	store: Store,
	shape: Versions.Shape,
	wait: (seconds: number) -> any,
	spawn: (fn: () -> ()) -> any,
	log: ((line: string) -> ())?,
}
type Visit = { key: string, state: "loading" | "ready" | "refused", saved: any, changed: boolean, writing: boolean }
export type Saves = typeof(setmetatable({} :: { env: Env, here: { [number]: Visit }, busy: { [string]: number } }, Saves))

local AGAIN = { 1, 3, 10, 30 } -- seconds between tries; the last one repeats
local LAST = 5 -- so many tries for the last write of somebody who has left

function Saves.new(env: Env): Saves
	return setmetatable({ env = env, here = {}, busy = {} }, Saves)
end

local function say(self: Saves, visit: Visit, text: string)
	local log: (string) -> () = self.env.log or function(line)
		print(line)
	end
	log(`[Saves] {visit.key}: {text}`)
end

-- Loads the save. Yields until it is there, refused, or the player has left. Returns it, or nil.
function Saves.join(self: Saves, userId: number): any
	if self.here[userId] then
		return self.here[userId].saved
	end
	local visit: Visit = { key = `player_{userId}`, state = "loading", saved = nil, changed = false, writing = false }
	self.here[userId] = visit
	while self.busy[visit.key] do -- they were here a moment ago, and that save is still on its way
		self.env.wait(0.2)
	end
	local tries = 0
	while self.here[userId] == visit do
		local ok, stored = pcall(self.env.store.read, visit.key)
		if self.here[userId] ~= visit then
			break
		elseif ok then
			local saved, why = Versions.open(self.env.shape, stored)
			visit.saved, visit.state = saved, if saved then "ready" else "refused"
			if why then
				say(self, visit, `not opened, and left as it is: {why}`)
			end
			return saved
		end
		tries += 1
		say(self, visit, `not loaded, trying again: {stored}`)
		self.env.wait(AGAIN[math.min(tries, #AGAIN)])
	end
	return nil
end

-- The save, or nil as long as it is not there. Change it, then call `touch`.
function Saves.get(self: Saves, userId: number): any
	local visit = self.here[userId]
	return visit and visit.saved
end

-- "loading", "ready", "refused" (cannot be opened: say so to the player), or "gone"
function Saves.state(self: Saves, userId: number): string
	local visit = self.here[userId]
	return if visit then visit.state else "gone"
end

function Saves.touch(self: Saves, userId: number)
	local visit = self.here[userId]
	if visit then
		visit.changed = true
	end
end

local function write(self: Saves, visit: Visit): boolean
	while visit.writing do -- one at a time
		self.env.wait(0.2)
	end
	if not visit.saved or not visit.changed then
		return true
	end
	local check = self.env.shape.problem
	local problem = if check then check(visit.saved) else nil
	if problem then
		say(self, visit, `not written, the last sound one stays: {problem}`)
		return true -- trying again would not help
	end
	visit.writing, visit.changed = true, false -- what changes from here on needs another write
	local ok, why = pcall(self.env.store.write :: any, visit.key, Versions.copy(visit.saved))
	visit.writing = false
	if not ok then
		visit.changed = true
		say(self, visit, `not written: {why}`)
	end
	return ok
end

-- Writes all that has changed. Call it about once a minute, and right after somebody has bought something.
function Saves.writeAll(self: Saves)
	for _, visit in table.clone(self.here) do
		write(self, visit)
	end
end

-- They have left: the last write. Does not wait for it.
function Saves.leave(self: Saves, userId: number)
	local visit = self.here[userId]
	if not visit then
		return
	end
	self.here[userId] = nil
	self.busy[visit.key] = (self.busy[visit.key] or 0) + 1
	self.env.spawn(function()
		for try = 1, LAST do
			if write(self, visit) then
				break
			end
			self.env.wait(AGAIN[math.min(try, #AGAIN)])
		end
		local more = self.busy[visit.key] - 1
		self.busy[visit.key] = if more > 0 then more else nil :: any
	end)
end

-- The server stops: everybody leaves. Waits for the last writes, 25 seconds at most (Roblox gives 30). For game:BindToClose.
function Saves.close(self: Saves)
	for userId in table.clone(self.here) do
		self:leave(userId)
	end
	local waited = 0
	while next(self.busy) and waited < 25 do
		self.env.wait(0.2)
		waited += 0.2
	end
end

return Saves

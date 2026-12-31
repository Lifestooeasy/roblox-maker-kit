--!strict
-- Ledger.luau: what of the tour is done and paid, each once, for the server and its save. Pure, no Roblox.
--   local book = Ledger.new(steps, saved, proof?)     steps: the same list as the client's, or only { { id = "roll", thanks = { coins = 50 } } };  saved: the table of the save, { [id]: true }, written into as it is
--     book:finish(id) -> coins?     the client says it did this: what to pay now (0: nothing), or nil: unknown, already paid, or `proof` says no
--     book:has(id) -> boolean     book:left() -> how many are still to do     book:clear()  from the start again (a button for testing)
-- proof(id) -> boolean: the server's own look at whether it can be true. Without it whoever cheats gets at most the coins of all steps, once.
-- A step that is no longer in the list stays in the save and does no harm.
local Ledger = {}
Ledger.__index = Ledger
export type Ledger = typeof(setmetatable({} :: { coins: { [string]: number }, saved: { [string]: boolean }, proof: ((string) -> boolean)? }, Ledger))

function Ledger.new(steps: { any }, saved: { [string]: boolean }, proof: ((string) -> boolean)?): Ledger
	local coins = {}
	for _, step in steps do
		local n = step.thanks and step.thanks.coins or 0
		assert(type(n) == "number" and n >= 0 and n % 1 == 0, `{step.id}: coins are a whole number`)
		coins[step.id] = n
	end
	return setmetatable({ coins = coins, saved = saved, proof = proof }, Ledger)
end
function Ledger.finish(self: Ledger, id: any): number?
	local coins = if type(id) == "string" then self.coins[id] else nil -- it comes from a client: anything can be in it
	if not coins or self.saved[id] or self.proof and not self.proof(id) then
		return nil
	end
	self.saved[id] = true -- before anything is paid: a second call while the first still pays finds it done
	return coins
end
function Ledger.has(self: Ledger, id: string): boolean
	return self.saved[id] == true
end
function Ledger.left(self: Ledger): number
	local n = 0
	for id in self.coins do
		n += if self.saved[id] then 0 else 1
	end
	return n
end
function Ledger.clear(self: Ledger)
	table.clear(self.saved)
end
return Ledger

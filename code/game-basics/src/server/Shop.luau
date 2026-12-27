--!strict
-- Shop.luau: things bought with Robux again and again (developer products). SERVER ONLY.
-- What it promises: a purchase is given once, and never lost. How:
--   1. Roblox reports a purchase. It is written into a list of its own (the ledger) in the data store. Only when that has worked, Roblox hears "done".
--      If it has not, Roblox reports the same purchase again later.
--   2. What is in the ledger and not yet in the save is given. The save remembers the id of the purchase, TOGETHER with the goods: if that save is lost,
--      both are lost, and the next visit gives them again. If it is kept, nothing is given a second time.
--   local shop = Shop.new({ products = Products, saves = saves, ledger = DataStoreService:GetDataStore("Purchases"), wait = task.wait, spawn = task.spawn })
--   shop.listen()                   once, when the server starts
--   shop.joined(player.UserId)      when the save of a player is there: gives what is still open
-- Products: { coins100 = { id = 0, give = function(saved) saved.coins += 100 end } }. The id comes from the Creator Hub; 0 = not on sale yet.
-- `give` changes the save and nothing else. Never rename a product that has been sold: the ledger knows it by its name.
local MarketplaceService = game:GetService("MarketplaceService")
local Shop = {}

export type Product = { id: number, give: (saved: any) -> () }
export type Bought = { id: string, what: string }
export type Env = {
	products: { [string]: Product },
	saves: any, -- get(userId), touch(userId), writeAll()
	ledger: any, -- a data store: GetAsync, UpdateAsync
	wait: (seconds: number) -> any,
	spawn: (fn: () -> ()) -> any,
	given: ((userId: number, what: string) -> ())?, -- say thank you
}
local AGAIN = { 1, 3, 10, 30 } -- seconds between tries

function Shop.new(env: Env)
	local named: { [number]: string } = {}
	for name, product in env.products do
		if product.id ~= 0 then
			assert(not named[product.id], `two products have the id {product.id}: {name} and {named[product.id]}`)
			named[product.id] = name
		end
	end
	local shop = {}

	-- Gives whatever is in the ledger and not in the save.
	local function settle(userId: number, ledger: { Bought })
		local saved = env.saves:get(userId)
		if not saved then
			return -- still loading, or gone: `joined` does it when they are there
		end
		saved.given = saved.given or {}
		local new = false
		for _, bought in ledger do
			local product = env.products[bought.what]
			if saved.given[bought.id] then
				continue
			elseif not product then
				warn(`[Shop] {bought.what} was sold and is no longer in the list: put it back`)
				continue
			end
			saved.given[bought.id] = true -- before giving: whoever asks in between gets nothing twice
			local ok, why = pcall(product.give :: any, saved)
			if ok then
				new = true
				if env.given then
					env.given(userId, bought.what)
				end
			else
				saved.given[bought.id] = nil
				warn(`[Shop] {bought.what} could not be given, the next visit tries again: {why}`)
			end
		end
		if new then
			env.saves:touch(userId)
			env.spawn(function()
				env.saves:writeAll()
			end)
		end
	end

	-- What Roblox reports. true: it is written down, do not report it again.
	function shop.receipt(info: { [string]: any }): boolean
		local what = named[info.ProductId]
		if not what then
			warn(`[Shop] product {info.ProductId} is not in the list; Roblox will ask again`)
			return false
		end
		local ok, ledger = pcall(function()
			return (env.ledger:UpdateAsync(`player_{info.PlayerId}`, function(old: any): any
				local list: { Bought } = old or {}
				for _, bought in list do
					if bought.id == info.PurchaseId then
						return list -- reported before
					end
				end
				table.insert(list, { id = info.PurchaseId, what = what })
				return list
			end))
		end)
		if not ok or not ledger then
			warn(`[Shop] purchase not written down, Roblox will ask again: {ledger}`)
			return false
		end
		settle(info.PlayerId, ledger)
		return true
	end

	function shop.listen()
		(MarketplaceService :: any):BindReceiptHandler(Enum.ReceiptType.DeveloperProduct, function(info: any)
			return if shop.receipt(info) then Enum.ReceiptDecision.Processed else Enum.ReceiptDecision.NotProcessedYet
		end)
	end

	-- Yields. Tries until the ledger has answered or the player has left.
	function shop.joined(userId: number)
		local tries = 0
		while env.saves:get(userId) do
			local ok, ledger = pcall(function()
				return (env.ledger:GetAsync(`player_{userId}`))
			end)
			if ok then
				settle(userId, ledger or {})
				return
			end
			tries += 1
			env.wait(AGAIN[math.min(tries, #AGAIN)])
		end
	end

	return shop
end

return Shop

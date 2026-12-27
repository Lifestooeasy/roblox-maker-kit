local T = require("../tests/harness")
local Live = require("./src/Live")

local function fresh(outside: any): (any, { string })
	local said: { string } = {}
	return Live.new({ pay = { value = 10, least = 1, most = 50 }, on = { value = false } }, function(key)
		if outside.down then
			error("no answer", 0)
		end
		return outside[key]
	end, function(line)
		table.insert(said, line)
	end), said
end

T.it("without a live value the default stands", function()
	local live = fresh({})
	T.eq(#live:refresh(), 0)
	T.eq(live:get("pay"), 10)
end)
T.it("a live value is taken, and named as changed", function()
	local live = fresh({ pay = 20, on = true })
	T.eq(table.concat(live:refresh(), " "), "on pay")
	T.eq(live:get("pay"), 20)
	T.eq(live:get("on"), true)
end)
T.it("nonsense is ignored and said", function()
	for _, bad in { 0, 51, 1e9, 0 / 0, "20", true } :: { any } do
		local live, said = fresh({ pay = bad })
		live:refresh()
		T.eq(live:get("pay"), 10, tostring(bad))
		T.eq(#said, 1)
	end
end)
T.it("in an outage the last good value stays", function()
	local outside: any = { pay = 20 }
	local live = fresh(outside)
	live:refresh()
	outside.down = true
	T.eq(#live:refresh(), 0)
	T.eq(live:get("pay"), 20)
end)
T.it("a wrong key and a number without a range are errors at once", function()
	T.breaks(function()
		(fresh({})):get("pya")
	end)
	T.breaks(function()
		Live.new({ pay = { value = 1 } }, function() end)
	end)
end)
return T.finish

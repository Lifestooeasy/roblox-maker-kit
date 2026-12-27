-- harness.luau: the smallest thing that can be called a test tool.
--   T.it("adds up", function() T.eq(1 + 1, 2) end)     one check with a name
--   return T.finish                                     the last line of every spec
local T = {}
local passed: number, failed: { string } = 0, {}

function T.it(name: string, check: () -> ())
	local ok, why = pcall(check)
	if ok then
		passed += 1
	else
		table.insert(failed, `{name}: {why}`)
	end
end

function T.ok(value: any, message: string?)
	if not value then
		error(message or "expected something true", 2)
	end
end

function T.eq(got: any, wanted: any, message: string?)
	if got ~= wanted then
		error(`expected {tostring(wanted)}, got {tostring(got)}. {message or ""}`, 2)
	end
end

function T.near(got: number, wanted: number, most: number)
	if math.abs(got - wanted) > most then
		error(`expected {wanted} (give or take {most}), got {got}`, 2)
	end
end

-- For the opposite: this has to go wrong. Returns what the error said.
function T.breaks(what: () -> ()): string
	local ok, why = pcall(what)
	if ok then
		error("expected an error, and there was none", 2)
	end
	return tostring(why)
end

-- Prints how it went and returns the number of failures. Begins at zero again for the next spec.
function T.finish(): number
	for _, line in failed do
		print("  FAIL " .. line)
	end
	print(`  {passed} passed, {#failed} failed`)
	local bad = #failed
	passed, failed = 0, {}
	return bad
end

return T

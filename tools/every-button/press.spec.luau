-- lune run press.spec     (from this folder). Every fault the check knows is planted once in example/.
local T = require("../../code/tests/harness")
local Stage = require("../dry-look/stage")
local Press = require("./press")
local process = require("@lune/process")

local function opener(file: string)
	return function()
		local play = Stage.open(file, "start", "phone")
		play.step(1)
		return play
	end
end
local spec = Stage.load("example/faulty.luau")
local function kinds(name: string): string
	local all = {}
	for _, one in Press.one(opener("example/faulty.luau"), `Main.{name}`, spec) do
		table.insert(all, one.kind)
	end
	return table.concat(all, " ")
end
for name, wanted in { Good = "", Dead = "dead", Slow = "dead", Small = "small", Under = "covered", Twice = "twice", Broken = "error" } do
	T.it(`{name}: "{wanted}"`, function()
		T.eq(kinds(name), wanted)
	end)
end
T.it("finds all buttons by itself", function()
	T.eq(#Press.buttons(opener("example/faulty.luau")()), 7)
end)
T.it("a trap that needs two buttons is found by a stranger, not by single taps", function()
	local open = opener("example/trap.luau")
	T.eq(#Press.one(open, "Main.Go") + #Press.one(open, "Main.Help"), 0)
	local stuck = nil
	for seed = 1, 10 do
		stuck = stuck or Press.stranger(open, seed, 20)[1]
	end
	T.eq(stuck and stuck.kind, "stuck")
	T.ok(string.find(stuck.text, "Main.Help > Main.Go", 1, true), stuck.text)
end)
T.it("the same seed presses the same", function()
	local open = opener("example/trap.luau")
	T.eq(Press.stranger(open, 3, 20)[1].text, Press.stranger(open, 3, 20)[1].text)
end)
T.it("the kit's own screens are clean, the broken one is not", function()
	T.ok(process.exec("lune", { "run", "check", "../dry-look/example/scenes.luau", "--strangers", "3" }).ok)
	T.ok(not process.exec("lune", { "run", "check", "example/faulty.luau", "--strangers", "0" }).ok)
end)
process.exit(if T.finish() > 0 then 1 else 0)

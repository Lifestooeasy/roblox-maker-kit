-- lune run tests/compile_ops.luau <file>...  : compile each generated chunk; exits non-zero on a syntax error
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local bad = 0
for _, f in process.args do
	local ok, err = pcall(luau.compile, fs.readFile(f))
	if not ok then bad += 1; print("COMPILE FAIL " .. f .. ": " .. tostring(err)) end
end
print(("compiled %d chunks, %d failed"):format(#process.args, bad))
if bad > 0 then process.exit(1) end

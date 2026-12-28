-- base64.luau: bytes as text, for pictures inside a page.
local ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
return function(bytes: string): buffer
	local out = {}
	for i = 1, #bytes, 3 do
		local a, b, c = string.byte(bytes, i, i + 2)
		local n = a * 65536 + (b or 0) * 256 + (c or 0)
		local function at(shift)
			local k = bit32.rshift(n, shift) % 64 + 1
			return string.sub(ABC, k, k)
		end
		out[#out + 1] = at(18) .. at(12) .. (if b then at(6) else "=") .. (if c then at(0) else "=")
	end
	return buffer.fromstring(table.concat(out))
end

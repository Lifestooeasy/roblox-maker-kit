--!strict
-- Fit.luau: the sums behind a screen that fits every device. Everything is laid out in points for a phone and only ever grows on tablets and computers.
local Fit = {}

-- How much larger than on a phone everything is drawn: 1 to 1.6
function Fit.scale(width: number, height: number): number
	local long, short = math.max(width, height), math.min(width, height)
	return math.clamp(math.min(long / 900, short / 480), 1, 1.6)
end

-- So many tiles of this size stand side by side in this width, at least one.
function Fit.columns(width: number, tile: number, gap: number): number
	return math.max(1, (width + gap) // (tile + gap))
end

return Fit

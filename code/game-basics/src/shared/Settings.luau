--!strict
-- Settings.luau: what a player can set. Both sides use this list: the device draws its page from it, the server checks with it.
--   Settings.put(saved, "music", 0.5)       true when it was allowed; it is in saved.settings then
--   Settings.show(player, saved)            writes them onto the player: player:GetAttribute("Set_music")
-- A setting of your own: one more row. A number goes from 0 to 1 and is shown in percent; true and false as on and off.
local Settings = {}

export type Row = { key: string, text: string, value: any } -- value: for somebody who has never set it
Settings.rows = {
	{ key = "music", text = "Music", value = 0.5 },
	{ key = "sounds", text = "Sounds", value = 1 },
	{ key = "lowDetail", text = "Low detail", value = false },
	{ key = "hideOthers", text = "Hide others", value = false },
} :: { Row }

function Settings.fits(key: any, value: any): boolean
	for _, row in Settings.rows do
		if row.key == key then
			return type(value) == type(row.value) and (type(value) ~= "number" or (value >= 0 and value <= 1))
		end
	end
	return false
end

-- All settings of a player. What is missing, no longer exists or makes no sense is the default again.
function Settings.of(saved: any): { [string]: any }
	local stored, all = if type(saved.settings) == "table" then saved.settings else {}, {}
	for _, row in Settings.rows do
		local mine = stored[row.key]
		all[row.key] = if Settings.fits(row.key, mine) then mine else row.value
	end
	return all
end

function Settings.put(saved: any, key: any, value: any): boolean
	if not Settings.fits(key, value) then
		return false
	end
	local all = Settings.of(saved)
	all[key] = value
	saved.settings = all
	return true
end

function Settings.show(player: Player, saved: any)
	for key, value in Settings.of(saved) do
		player:SetAttribute("Set_" .. key, value)
	end
end

-- For a button that is tapped: on, off, on; or 0, 25, 50, 75, 100 percent, 0.
function Settings.turn(value: any): any
	if type(value) == "boolean" then
		return not value
	end
	return if value >= 1 then 0 else math.min(1, (math.floor(value * 4 + 1e-6) + 1) / 4)
end

function Settings.word(value: any): string
	if type(value) == "boolean" then
		return if value then "On" else "Off"
	end
	return if value == 0 then "Off" else string.format("%d%%", math.round(value * 100))
end

return Settings

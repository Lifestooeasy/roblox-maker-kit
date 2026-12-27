--!strict
-- SettingsPage.luau: a page with a button for each setting. The list comes from Settings.luau, the look from the ui-kit.
--   local page = SettingsPage.new({ kit = kit, screen = screen, settings = Settings, player = player, change = function(key, value) end })
--   page.open()              page.value("music")
-- `change` is called at once, and once for each setting at the beginning: make it louder or quieter there, and tell the server.
local SettingsPage = {}

export type Env = {
	kit: any,
	screen: any,
	settings: any, -- the module Settings.luau
	player: Player,
	change: (key: string, value: any, byHand: boolean) -> (), -- byHand: the player has tapped. Only then tell the server
}

function SettingsPage.new(env: Env)
	local settings, player = env.settings, env.player
	local now: { [string]: any } = {}
	local page = {}
	function page.value(key: string): any
		return now[key]
	end
	local function set(key: string, value: any, byHand: boolean)
		if now[key] ~= value then
			now[key] = value
			env.change(key, value, byHand)
		end
	end
	for _, row in settings.rows do
		local name = "Set_" .. row.key
		local function read()
			local value = player:GetAttribute(name)
			set(row.key, if settings.fits(row.key, value) then value else row.value, false)
		end
		player:GetAttributeChangedSignal(name):Connect(read)
		read()
	end

	function page.open()
		local list = {}
		for _, row in settings.rows do
			local button
			button = env.kit:button({ name = row.key, text = settings.word(now[row.key]), hue = "main", size = UDim2.fromOffset(110, 44), onTap = function()
				set(row.key, settings.turn(now[row.key]), true)
				button.set({ text = settings.word(now[row.key]) })
			end })
			button.root.AnchorPoint, button.root.Position = Vector2.new(1, 0.5), UDim2.fromScale(1, 0.5)
			local line = Instance.new("Frame")
			line.Name, line.BackgroundTransparency, line.Size = row.key, 1, UDim2.new(1, 0, 0, 48)
			local word = env.kit:text("name", row.text, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5) })
			word.Parent, button.root.Parent = line, line
			table.insert(list, line)
		end
		return env.screen.popup("Settings", list)
	end
	return page
end

return SettingsPage

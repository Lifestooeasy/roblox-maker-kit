--!strict
-- Tongues.luau: writes the player's language on every label, also those in the world. DEVICE.
--   Tongues.start({ player.PlayerGui, workspace })
-- The words: a LocalizationTable named "Words" in LocalizationService (a .csv in your Rojo project becomes one). Without it, and for English, nothing runs here.
-- A label with AutoLocalize = false is left alone: names, and what a player typed. SPEAKS: the languages your table has.
local LocalizationService = game:GetService("LocalizationService")
local Tongue = require("./Tongue")

local Tongues = { SPEAKS = { es = true, pt = true, ru = true } :: { [string]: boolean }, code = "en" }
local on = false
local seen: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local stands: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any -- what this wrote there: a translation may look like another English text

local function write(label: any)
	if on and label.AutoLocalize then
		local text = label.Text
		if text ~= stands[label] then
			local now = Tongue.of(text)
			stands[label] = now
			if now ~= text then
				label.Text = now
			end
		end
	end
end
local function meet(one: Instance)
	if (one:IsA("TextLabel") or one:IsA("TextButton")) and not seen[one] then
		seen[one] = true
		one:GetPropertyChangedSignal("Text"):Connect(function()
			write(one)
		end)
		write(one)
	end
end
local function speak() -- the language of now
	local words = LocalizationService:FindFirstChild("Words") :: LocalizationTable?
	local code = LocalizationService.RobloxLocaleId
	local two = string.lower(string.sub(code, 1, 2))
	on = words ~= nil and Tongues.SPEAKS[two] == true
	local says: any = nil
	if on then -- should Roblox have no translator for it, the game is English: nothing here may keep it from starting
		local ok, got = pcall(function()
			return (words :: LocalizationTable):GetTranslator(code)
		end)
		says, on = if ok then got else nil, ok
	end
	Tongues.code = if on then two else "en"
	Tongue.with(if says then function(text: string): string
		return says:Translate(game, text)
	end else nil)
end

function Tongues.start(roots: { Instance })
	local begun = false
	local function anew()
		speak()
		if on and not begun then
			begun = true
			for _, root in roots do
				root.DescendantAdded:Connect(meet)
			end
		end
		if on then
			for _, root in roots do
				for _, one in root:GetDescendants() do
					meet(one)
				end
			end
		end
	end
	anew()
	LocalizationService:GetPropertyChangedSignal("RobloxLocaleId"):Connect(anew)
	LocalizationService.ChildAdded:Connect(anew)
	LocalizationService.ChildRemoved:Connect(anew)
end

return Tongues

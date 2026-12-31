--!strict
-- The smallest game with a tour: one island, a flag, a button, four steps. Everything that a game hands in is here: the steps, the guide, the look, the host.
local KIND = workspace:GetAttribute("Guide") or "drawn" -- "drawn" or "ball" (a 3D body). Change the word here, or set the attribute Guide of Workspace
local Storage, Players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local tour = Storage:WaitForChild("tour")
local Stage, Rehearse, Look = require(tour:WaitForChild("Stage")) :: any, require(tour:WaitForChild("Rehearse")) :: any, require(tour:WaitForChild("Look")) :: any
local Wording, Guides = require(tour:WaitForChild("Wording")) :: any, require(script.Parent:WaitForChild("Guides")) :: any
local make = Look.make
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local flag = workspace:WaitForChild("Flag") :: Model
local foot, cloth = flag:WaitForChild("Foot") :: Part, flag:WaitForChild("Cloth") :: Part

-- ---------- the game: a button that changes the colour of the flag, and stars ----------
local screen = make("ScreenGui", { Name = "Game", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Parent = gui })
local font = Font.fromEnum(Enum.Font.FredokaOne)
local dark = Color3.fromHex("20232E")
local party = make("TextButton", { Name = "Party", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(150, 62), BackgroundColor3 = Color3.fromHex("FF8A1F"), Text = "Party", FontFace = font, TextSize = 26, TextColor3 = Color3.new(1, 1, 1), Parent = screen },
	make("UICorner", { CornerRadius = UDim.new(0, 18) }), make("UIStroke", { Thickness = 3, Color = dark, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }))
local stars = make("TextLabel", { Name = "Stars", Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(120, 38), BackgroundColor3 = Color3.fromHex("FFD23F"), Text = "0 stars", FontFace = font, TextSize = 20, TextColor3 = dark, Parent = screen },
	make("UICorner", { CornerRadius = UDim.new(1, 0) }))
local pressed, owned = false, 0
party.Activated:Connect(function()
	pressed = true
	cloth.Color = Color3.fromHSV(math.random(), 0.6, 1)
end)
local function near(part: BasePart, studs: number): boolean
	local root = player.Character and player.Character.PrimaryPart
	return root ~= nil and (root.Position - part.Position).Magnitude < studs
end

-- ---------- what it hands in ----------
local Steps: { any } = {
	{ id = "hello", funnel = 1, say = "Hi! Nice to {see} you!", act = { say = "wave" }, shows = 4 },
	{ id = "flag", funnel = 2, say = "Come with me to the {flag}!", again = { "The {flag} is over there!" }, goal = { words = "Go to the flag" }, lead = "run", at = function() return { world = flag } end,
		done = function() return near(foot, 14) end, thanks = { words = "You made it!", coins = 1 } },
	{ id = "party", funnel = 3, core = true, say = "Now press the {button}!", again = { "It is the {orange} one!" }, goal = { words = "Press the button" }, opens = { "party" }, at = function() return { ui = party } end,
		done = function() return pressed end, thanks = { words = "Hooray!", coins = 3, burst = "big" } },
	{ id = "bye", funnel = 4, say = "That was all. Have {fun}!", act = { say = "wave" }, shows = 4 },
}
local wrong = Wording.wrong(Steps)
if wrong then
	warn("tour: " .. wrong)
end
local stage = Stage.new({ steps = Steps, figure = if KIND == "ball" then Guides.ball() else Guides.drawn(), look = { accent = Color3.fromHex("D9480F"), spotlight = 1 }, host = {
	finish = function(id: string) -- a real game asks its server here (Ledger), and the server pays
		for _, step in Steps do
			if step.id == id and step.thanks then
				owned += step.thanks.coins
				task.delay(0.9, function()
					stars.Text = `{owned} stars`
				end)
			end
		end
	end,
	taken = function() return { stars, party } end, -- here nobody ever stands
	purse = function() return stars end, -- there the coins fly
	log = function(id: string, what: string, seconds: number) print(`tour {id} {what} {math.floor(seconds * 10) / 10}`) end,
} })
stage:door("party", party) -- the button is not there before its step comes
Rehearse.listen(stage)

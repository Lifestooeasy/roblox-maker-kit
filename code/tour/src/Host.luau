--!strict
-- Host.luau: the functions a game hands in, all of them optional.
--   Host.whole(mine) -> host     what is missing gets an answer that does no harm
--     saved() -> { [id]: true }      finish(id)  tells the server, which pays once      busy() -> a page or a show is on: he waits      tips() -> false: no tour at all
--     signs() -> { BillboardGui }  words in the world that he rather does not cover
--     taken() -> { Rect | GuiObject }  where he may never stand      purse() -> GuiObject | Rect | nil  where coins fly to      picture(name) -> image (Look.picture); it is asked for "coin" too
--     apart() -> { Rect }  buttons that hang in the world : he and his words out there keep off them, the card of the goal goes away while it would lie on one
--     through() -> true: the game hears every finger just now, wherever it comes down (a race): taps go through him, his words and the card, as if they were painted on the glass
--     page() -> any            what page is on: when it is another one and something of it lies where he stands, he is gone at once, without a farewell; left out: he always takes his time. A second value, true: the page has a show of its own, he is gone in the first frame
--     player() -> Rect?        the one who plays as the page shows them, when that is not root(): he stands beside them and says nothing on their face
--     bare() -> boolean        the screen may not go grey now (look.spotlight): a race runs, something is bought
--     presses() -> { Rect | GuiObject }  all buttons that can be pressed now: a finger on one of these ends the grey (it arrives all the same); left out: any finger that something on the screen takes
--     root() -> BasePart?      calm() -> reduced motion      play(sound, pitch?)  hop land leave tap open babble burst coin door flat      log(id, "seen" | "done" | "stuck" | "skipped", seconds)
local Players, GuiService = game:GetService("Players"), game:GetService("GuiService")
local Host = {}

function Host.whole(host: any): any
	local function none() end
	local all = {
		saved = function() return {} end, finish = none, busy = function() return false end, taken = function() return {} end, signs = function() return {} end, apart = function() return {} end, play = none, log = none, tips = function() return true end,
		calm = function() return GuiService.ReducedMotionEnabled end, weak = function() return false end, through = function() return false end, bare = function() return false end, purse = none, page = none, player = none, picture = function(name) return name end,
		root = function()
			local body = Players.LocalPlayer.Character
			return body and body:FindFirstChild("HumanoidRootPart")
		end,
	} :: any
	for k, v in host do
		all[k] = v
	end
	return all
end
return Host

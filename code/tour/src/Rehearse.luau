--!strict
-- Rehearse.luau: one step on its own, with made-up answers: for films and for looking. Nothing is saved, paid or counted.
--   Rehearse.play(stage, id, answers?) -> boolean     the running tour waits meanwhile. It begins within a second, ends with its thanks and returns then (true: it was done). It waits: task.spawn it if you must not
--     answers: { after = 8 (seconds until it is "done"), at = () -> { ui } or { world }, count = () -> (have, of), done = () -> boolean, help = {}, say = "...", big = seconds }     what is missing is the step's own; without `after` and `done` it takes 8 seconds
--   Rehearse.listen(stage) -> BindableEvent?     Studio only: PlayerGui.TourRehearse:Fire("roll", { after = 6 }) from the command bar or a tool; fired without an id: the whole list, one after the other. The attribute `Playing` says which one is on
local Stage = require("./Stage")
local Run = game:GetService("RunService")
local AFTER, MOST, ENDS = 8, 90, 2.4 -- seconds until a step is done; at the very most; for the thanks and his going
local Rehearse = {}

function Rehearse.play(stage: any, id: string, answers: any?): boolean
	local with, own = answers or {}, nil :: any
	for _, step in stage.steps do
		own = if step.id == id then step else own
	end
	if not own then
		error(`the tour has no step {id}`, 2)
	end
	local began, ended = os.clock(), false
	local step = table.clone(own)
	step.ready, step.urgent, step.wish, step.patience = nil, nil, nil, nil
	step.at, step.say, step.help = with.at or own.at, with.say or own.say, with.help or own.help
	step.big = with.big or own.big
	step.goal = own.goal and { words = own.goal.words, picture = own.goal.picture, count = with.count or own.goal.count }
	step.done = with.done or function()
		return not own.shows and os.clock() - began >= (with.after or AFTER)
	end
	local host = table.clone(stage.host)
	host.saved, host.log = function() return {} end, function() end
	host.busy, host.tips = function() return false end, function() return true end
	host.finish = function() ended = true end
	stage:pause(true)
	local asks = stage.doors.o.isOpen
	stage.doors.o.isOpen = function(name: string): boolean -- its buttons are there
		return table.find(own.opens or {}, name) ~= nil or asks(name)
	end
	local alone = Stage.new({ steps = { step }, figure = stage.figure, look = stage.look, host = host, gui = stage.gui, times = { says = math.huge, drop = math.huge } })
	alone.walker.over.AlwaysOnTop = false -- films of Studio leave out what is always on top
	while not ended and os.clock() - began < MOST do
		task.wait()
	end
	task.wait(ENDS)
	alone:destroy()
	stage.doors.o.isOpen = asks
	stage:pause(false)
	return ended
end
function Rehearse.listen(stage: any): BindableEvent?
	if not Run:IsStudio() then
		return nil
	end
	local event = Instance.new("BindableEvent")
	event.Name = "TourRehearse"
	event.Event:Connect(function(id: string?, answers: any?)
		if event:GetAttribute("Playing") then
			return
		end
		for _, step in stage.steps do
			if id == nil or step.id == id then
				event:SetAttribute("Playing", step.id)
				Rehearse.play(stage, step.id, answers)
			end
		end
		event:SetAttribute("Playing", nil)
	end)
	event.Parent = stage.gui
	return event
end
return Rehearse

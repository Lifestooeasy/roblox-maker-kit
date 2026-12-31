--!strict
-- Cast.luau: who of the two comes: Actor (on the screen) or Walker (in the world), and with which orders. Part of Stage: `self` is the stage.
--   Cast.send(self, who, order)     "actor" | "walker": he comes as soon as the other one is gone      Cast.dismiss(self)     nobody       Cast.guide(self) -> the one who is there and can be spoken to, or nil
--   Cast.place(step) -> what its at() says       Cast.kind(step, at) -> who should come, or nil: whoever is there      Cast.picture(self, name) -> what host.picture gives for it
--   Cast.card(given, who, nowhere, heard) -> boolean     may the small card of the goal be there? ONE VOICE: never while words of his are on the screen
--   Cast.orders(self, step, who, large?)     sends him for this step; large: a `big` step is said large first
local Cast = {}

function Cast.send(self: any, who: string, order: any) -- he comes as soon as the other one is gone
	self.who, self.order, self.given = who, order, false
	self[if who == "actor" then "walker" else "actor"]:leave()
end
function Cast.dismiss(self: any)
	self.who, self.order, self.given = nil, nil, false
	self.actor:leave()
	self.walker:leave()
end
function Cast.guide(self: any): any -- the one who is there and can be spoken to
	return if self.given then self[self.who] else nil
end
function Cast.place(step: any): any
	return step and step.at and step.at() or nil
end
function Cast.kind(step: any, at: any): string?
	if at and at.ui or step.lead == "home" or step.lead == "beside" then
		return "actor"
	elseif at and at.world or step.lead == "run" then
		return "walker"
	end
	return nil
end
function Cast.card(given: boolean, who: string?, nowhere: boolean, heard: boolean): boolean -- nowhere: no room for him on the screen;  heard: his words are in sight (Walker.heard)
	return given and (who == "walker" and not heard or who == "actor" and nowhere)
end
function Cast.picture(self: any, name: any): any -- the names of a step become pictures
	if type(name) == "table" and name.both then
		return { both = { self.host.picture(name.both[1]), self.host.picture(name.both[2]) } }
	end
	return if name == nil then nil else self.host.picture(name)
end
function Cast.orders(self: any, step: any, who: string, large: boolean?)
	local order: any = { say = self.words, act = step.act, holds = Cast.picture(self, step.holds), picture = Cast.picture(self, step.picture), mark = step.mark }
	if who == "actor" then
		order.goal = self.goal
		order.target = function()
			local at = Cast.place(step)
			return at and at.ui and self.layers:box(at.ui) or nil
		end
		order.meant = function() -- a button is meant; it may not be to be seen yet
			local at = Cast.place(step)
			return at ~= nil and at.ui ~= nil
		end
		order.near = function() -- beside the button all the same, also when he has a corner (look.corner)
			local at = Cast.place(step)
			return at ~= nil and at.near == true
		end
		order.big = if large then step.big else nil
		Cast.send(self, "actor", order)
		return
	end
	local at = Cast.place(step) or {}
	order.way, order.stand, order.chase, order.close = at.way, at.stand, at.chase, step.close
	order.at = function()
		local now = Cast.place(step)
		return now and now.world
	end
	if large and step.big then
		order.said, order.mark = true, nil
		Cast.send(self, "actor", { say = self.words, act = step.act, picture = order.picture, mark = step.mark, big = step.big, after = function()
			if self.step == step then
				Cast.send(self, "walker", order)
			end
		end })
	else
		Cast.send(self, "walker", order)
	end
end
return Cast

-- lune run tests/test_frame.luau   (from repo root)
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
_G.Vector3 = Vector3
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local src = fs.readFile("luau/frame.luau")
local Frame = luau.load(src, { debugName = "frame", environment = { Vector3 = Vector3 } })()

local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes += 1 else fails += 1; print("FAIL " .. name .. " " .. tostring(detail or "")) end
end
local V = Vector3.new
local box = Frame.boxCorners(V(10, 5, -3), V(1, 0, 0), V(0, 1, 0), V(0, 0, 1), V(8, 4, 2))
local vp = { x = 1280, y = 720 }

for _, view in { "front", "back", "left", "right", "top", "bottom", "threequarter", "iso" } do
	local plan = Frame.fit({ corners = box, view = view, viewport = vp, padding = 0.1 })
	local p = plan.predicted
	check(view .. " inFrame", p.inFrame, view)
	check(view .. " margin>0", p.marginPx and p.marginPx > 0, p.marginPx)
	-- tight: the limiting axis should touch the padded edge (10% of half-screen = 36px vertical / 64px horizontal)
	check(view .. " tight", p.marginPx and p.marginPx < 80, p.marginPx)
	check(view .. " centered", p.centerOffPx and math.abs(p.centerOffPx[1]) < 40 and math.abs(p.centerOffPx[2]) < 40,
		p.centerOffPx and (p.centerOffPx[1] .. "," .. p.centerOffPx[2]))
	-- eye is on the requested side
	check(view .. " eye side", (plan.eye - plan.target).Magnitude > 1, plan.distance)
end

-- front view looks along -look (default look = -Z), so the eye must be at smaller z than the box (look = (0,0,-1))
local front = Frame.fit({ corners = box, view = "front", viewport = vp })
check("front eye at -Z side", front.eye.Z < -3, front.eye)
local top = Frame.fit({ corners = box, view = "top", viewport = vp })
check("top eye above", top.eye.Y > 5 + 2, top.eye)
check("top screen-up is model look", top.up:Dot(V(0, 0, -1)) > 0.99, top.up)

-- ortho: a flat 2D house seen from the front with a 2-degree FOV has ~no perspective distortion
local house = Frame.boxCorners(V(0, 50, 0), V(1, 0, 0), V(0, 1, 0), V(0, 0, 1), V(60, 100, 4))
local o = Frame.fit({ corners = house, view = "front", ortho = true, viewport = { x = 390, y = 844 } })
check("ortho inFrame", o.predicted.inFrame)
check("ortho depthRatio small", o.predicted.depthRatio < 0.01, o.predicted.depthRatio)
local persp = Frame.fit({ corners = house, view = "front", fovDeg = 70, viewport = { x = 390, y = 844 } })
check("perspective depthRatio larger", persp.predicted.depthRatio > o.predicted.depthRatio * 5, persp.predicted.depthRatio)

-- BROKEN INPUT: a camera placed by hand too close must be reported as NOT in frame
local b = Frame.basis(V(0, 0, 1), V(0, 1, 0))
local bad = Frame.measure(box, V(10, 5, -6), b, 70, vp)
check("broken: too-close camera flagged", bad.inFrame == false, bad.inFrame)
-- BROKEN INPUT: camera facing away -> corners behind
local away = Frame.measure(box, V(10, 5, -20), Frame.basis(V(0, 0, -1), V(0, 1, 0)), 70, vp)
check("broken: facing away flagged", away.inFrame == false and away.behind == 8, away.behind)

print(("frame tests: %d passed, %d failed"):format(passes, fails))
if fails > 0 then
	error("frame tests failed")
end

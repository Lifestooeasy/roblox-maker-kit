-- lune run tests/test_gui_checks.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Checks = luau.load(fs.readFile("luau/gui_checks.luau"), { debugName = "gui_checks" })()
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes += 1 else fails += 1; print("FAIL " .. name .. " " .. tostring(detail or "")) end
end
local white, black, yellow = { r = 1, g = 1, b = 1 }, { r = 0, g = 0, b = 0 }, { r = 1, g = 0.85, b = 0.2 }
local ctx = { viewport = { x = 844, y = 390 }, safe = { x = 47, y = 0, w = 750, h = 369 }, touch = true }

-- CLEAN layout: two buttons side by side, a title, an icon; all on-screen, readable, loaded
local clean = {
	{ path = "Menu", class = "Frame", x = 222, y = 45, w = 400, h = 300, visible = true },
	{ path = "Menu.Title", class = "TextLabel", x = 242, y = 55, w = 360, h = 40, visible = true, text = "DEMO GAME",
		textFits = true, textBoundsX = 200, textBoundsY = 36, textPx = 36, textColor = white, bgColor = { r = 0.1, g = 0.2, b = 0.6 },
		ancestors = { Menu = true } },
	{ path = "Menu.Play", class = "TextButton", x = 242, y = 255, w = 170, h = 70, visible = true, interactive = true, text = "PLAY",
		textFits = true, textBoundsX = 80, textBoundsY = 30, textPx = 30, textColor = white, bgColor = yellow, strokeColor = black,
		ancestors = { Menu = true } },
	{ path = "Menu.Shop", class = "TextButton", x = 432, y = 255, w = 170, h = 70, visible = true, interactive = true, text = "SHOP",
		textFits = true, textBoundsX = 50, textBoundsY = 30, textPx = 30, textColor = black, bgColor = yellow, ancestors = { Menu = true } },
	{ path = "Menu.Icon", class = "ImageLabel", x = 400, y = 120, w = 48, h = 48, visible = true, image = "rbxassetid://1", imageLoaded = true,
		ancestors = { Menu = true } },
	{ path = "Hidden", class = "TextButton", x = -500, y = 0, w = 10, h = 10, visible = false, interactive = true, text = "x" },
}
local r = Checks.run(clean, ctx)
check("clean ok", r.ok, r.issueCount)
for _, i in r.issues do print("  unexpected", i.check, i.path) end

-- BROKEN layout: one of every defect
local broken = {
	{ path = "Off", class = "TextButton", x = 900, y = 10, w = 60, h = 60, visible = true, interactive = true },
	{ path = "Edge", class = "Frame", x = 800, y = 10, w = 100, h = 60, visible = true },
	{ path = "Notch", class = "TextButton", x = 5, y = 100, w = 60, h = 60, visible = true, interactive = true },
	{ path = "Tiny", class = "ImageButton", x = 300, y = 300, w = 20, h = 20, visible = true, interactive = true, image = "rbxassetid://2", imageLoaded = true },
	{ path = "A", class = "TextButton", x = 100, y = 200, w = 100, h = 60, visible = true, interactive = true },
	{ path = "B", class = "TextButton", x = 150, y = 220, w = 100, h = 60, visible = true, interactive = true },
	{ path = "Long", class = "TextLabel", x = 400, y = 100, w = 80, h = 20, visible = true, text = "COLLECT YOUR REWARDS NOW", textFits = false, textPx = 14,
		textColor = white, bgColor = black },
	{ path = "Faint", class = "TextLabel", x = 400, y = 150, w = 200, h = 30, visible = true, text = "score", textFits = true, textPx = 20,
		textColor = { r = 1, g = 1, b = 0.8 }, bgColor = yellow },
	{ path = "Small", class = "TextLabel", x = 400, y = 200, w = 200, h = 30, visible = true, text = "tiny print", textFits = true, textPx = 7,
		textColor = white, bgColor = black },
	{ path = "NoImg", class = "ImageLabel", x = 600, y = 200, w = 50, h = 50, visible = true, image = "" },
	{ path = "NotLoaded", class = "ImageLabel", x = 660, y = 200, w = 50, h = 50, visible = true, image = "rbxassetid://3", imageLoaded = false },
	{ path = "Scroll.Item", class = "TextLabel", x = 500, y = 300, w = 100, h = 60, visible = true, text = "", clip = { x = 500, y = 300, w = 100, h = 30 } },
	{ path = "T1", class = "TextLabel", x = 600, y = 300, w = 100, h = 30, visible = true, text = "Wins", textColor = white, bgColor = black },
	{ path = "T2", class = "TextLabel", x = 620, y = 310, w = 100, h = 30, visible = true, text = "Losses", textColor = white, bgColor = black },
}
local b = Checks.run(broken, ctx)
check("broken not ok", not b.ok)
for _, k in { "offscreen", "off_edge", "outside_safe_area", "small_touch_target", "overlap_buttons", "text_truncated",
	"low_contrast", "text_too_small", "missing_image", "image_not_loaded", "clipped_by_parent", "overlap_text" } do
	check("broken detects " .. k, (b.counts[k] or 0) >= 1, k)
end
-- full-bleed backdrop under a ScreenInsets.None gui is exempt from off_edge; the same rect without the flag is flagged
local backdrop = { path = "Backdrop", class = "Frame", x = 0, y = -58, w = 1920, h = 1079, visible = true }
local ctxFull = { viewport = { x = 1920, y = 1080 } }
check("unflagged backdrop is off_edge", (Checks.run({ backdrop }, ctxFull).counts.off_edge or 0) == 1)
backdrop.fullBleed = true
check("fullBleed backdrop not reported", Checks.run({ backdrop }, ctxFull).ok)
local stray = { path = "Stray", class = "Frame", x = 1800, y = 0, w = 300, h = 100, visible = true }
check("non-backdrop off the edge still reported", (Checks.run({ backdrop, stray }, ctxFull).counts.off_edge or 0) == 1)
-- stroke rescues contrast: same faint text with a black outline passes
local stroked = Checks.run({ { path = "S", class = "TextLabel", x = 10, y = 10, w = 200, h = 30, visible = true, text = "score",
	textColor = { r = 1, g = 1, b = 0.8 }, bgColor = yellow, strokeColor = black } }, { viewport = { x = 844, y = 390 } })
check("stroke rescues contrast", stroked.ok, stroked.issueCount)
check("contrast white/black = 21", math.abs(Checks.contrast(white, black) - 21) < 0.01)
print(("gui_checks tests: %d passed, %d failed"):format(passes, fails))
if fails > 0 then error("gui_checks tests failed") end

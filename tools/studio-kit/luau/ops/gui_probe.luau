-- op: numeric GUI probe. ARGS = { root = path (default LocalPlayer.PlayerGui / StarterGui), crop = path?,
--   touch = bool?, minTouchPx?, minTextPx?, minContrast?, logSince = os.clock()-style seconds? , logs = bool }
-- Returns gui_checks result + viewport + optional crop rect + recent console errors. No screenshots needed.
local GuiService = game:GetService("GuiService")
local root = ARGS.root and resolve(ARGS.root)
if not root then
	local lp = game:GetService("Players").LocalPlayer
	root = if lp then lp:FindFirstChildOfClass("PlayerGui") else game:GetService("StarterGui")
end
if not root then return HttpService:JSONEncode({ ok = false, err = "no gui root" }) end
local cam = workspace.CurrentCamera
local vp = { x = cam.ViewportSize.X, y = cam.ViewportSize.Y }
local inset = GuiService:GetGuiInset()
local function c3(c) return { r = c.R, g = c.G, b = c.B } end
local function short(inst) return (string.gsub(inst:GetFullName(), "^.-PlayerGui%.", "")) end
local function layerOf(inst)
	return inst:FindFirstAncestorWhichIsA("LayerCollector")
end
-- Inset mode of a layer: "None" (ScreenInsets.None, or legacy IgnoreGuiInset = true), else the ScreenInsets name
-- ("CoreUISafeInsets" = the default, below the top bar; "DeviceSafeInsets"). Non-ScreenGui layers count as default.
local function insetMode(sg)
	if not (sg and sg:IsA("ScreenGui")) then return "CoreUISafeInsets" end
	if sg.IgnoreGuiInset then return "None" end
	local ok, mode = pcall(function() return sg.ScreenInsets end)
	if ok and mode == Enum.ScreenInsets.None then return "None" end
	if ok and mode == Enum.ScreenInsets.DeviceSafeInsets then return "DeviceSafeInsets" end
	return "CoreUISafeInsets"
end
local function offsetFor(sg)
	-- AbsolutePosition is relative to the ScreenGui; add the top-bar inset unless the gui ignores it
	if insetMode(sg) ~= "None" then return inset.X, inset.Y end
	return 0, 0
end
local function effVisible(inst)
	local p = inst
	while p and p ~= root do
		if p:IsA("GuiObject") and not p.Visible then return false end
		if p:IsA("LayerCollector") and not p.Enabled then return false end
		p = p.Parent
	end
	return true
end
local function bgBehind(inst)
	local p = inst
	while p and p:IsA("GuiObject") do
		if p.BackgroundTransparency < 0.5 then return c3(p.BackgroundColor3) end
		p = p.Parent
	end
	return nil -- over the 3D world or an image: unknown, skip contrast
end
local function strokeOf(inst)
	if inst.TextStrokeTransparency < 0.5 then return c3(inst.TextStrokeColor3) end
	for _, ch in inst:GetChildren() do
		if ch:IsA("UIStroke") and ch.Enabled ~= false and ch.Transparency < 0.5 and ch.Thickness >= 1
			and ch.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
			return c3(ch.Color)
		end
	end
	return nil
end
local nodes, pathOf = {}, {}
local safe
for _, d in root:GetDescendants() do
	if d:IsA("ScreenGui") and d.Enabled and not safe then
		local ok, mode = pcall(function() return d.ScreenInsets end)
		if ok and mode == Enum.ScreenInsets.DeviceSafeInsets then
			local ox, oy = offsetFor(d)
			safe = { x = d.AbsolutePosition.X + ox, y = d.AbsolutePosition.Y + oy, w = d.AbsoluteSize.X, h = d.AbsoluteSize.Y }
		end
	end
	if d:IsA("GuiObject") and not layerOf(d):IsA("SurfaceGui") and not layerOf(d):IsA("BillboardGui") then
		local isText = d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")
		local isImage = d:IsA("ImageLabel") or d:IsA("ImageButton")
		local interactive = d:IsA("GuiButton") or d:IsA("TextBox")
		local drawn = interactive or (isText and d.Text ~= "" and d.TextTransparency < 1)
			or (isImage and d.ImageTransparency < 1) or d.BackgroundTransparency < 1
		if drawn then
			local ox, oy = offsetFor(layerOf(d))
			-- An intentional full-bleed backdrop: a plain (non-interactive) frame as big as its ScreenGui, under a
			-- ScreenGui whose ScreenInsets is None. It may legitimately start above or past the screen edge.
			local layer = layerOf(d)
			local fullBleed = insetMode(layer) == "None" and not interactive and layer:IsA("ScreenGui")
				and d.AbsoluteSize.X >= layer.AbsoluteSize.X - 2 and d.AbsoluteSize.Y >= layer.AbsoluteSize.Y - 2
			local n = { path = short(d), fullBleed = fullBleed, class = d.ClassName, x = d.AbsolutePosition.X + ox, y = d.AbsolutePosition.Y + oy,
				w = d.AbsoluteSize.X, h = d.AbsoluteSize.Y, visible = effVisible(d), interactive = interactive }
			if isText and d.Text ~= "" and d.TextTransparency < 1 then
				n.text = d.Text
				local okF, fits = pcall(function() return d.TextFits end)
				n.textFits = if okF then fits else nil
				n.textBoundsX, n.textBoundsY = d.TextBounds.X, d.TextBounds.Y
				n.textPx = if d.TextScaled then d.TextBounds.Y else d.TextSize
				n.textColor = c3(d.TextColor3)
				n.bgColor = bgBehind(d)
				n.strokeColor = strokeOf(d)
			end
			if isImage and d.ImageTransparency < 1 then
				n.image = d.Image
				local okL, loaded = pcall(function() return d.IsLoaded end)
				if okL then n.imageLoaded = loaded end
			end
			local anc, p = {}, d.Parent
			while p and p ~= root do
				if p:IsA("GuiObject") and p.ClipsDescendants and not n.clip then
					local px, py = offsetFor(layerOf(p))
					n.clip = { x = p.AbsolutePosition.X + px, y = p.AbsolutePosition.Y + py, w = p.AbsoluteSize.X, h = p.AbsoluteSize.Y }
				end
				anc[short(p)] = true
				p = p.Parent
			end
			n.ancestors = anc
			table.insert(nodes, n)
		end
	end
end
local res = Checks.run(nodes, { viewport = vp, safe = safe, touch = ARGS.touch, minTouchPx = ARGS.minTouchPx,
	minTextPx = ARGS.minTextPx, minContrast = ARGS.minContrast, maxIssues = ARGS.maxIssues })
res.viewport = { vp.x, vp.y }
res.inset = { inset.X, inset.Y }
if ARGS.crop then
	local c = resolve(ARGS.crop)
	if c and c:IsA("GuiObject") then
		local ox, oy = offsetFor(layerOf(c))
		res.crop = { c.AbsolutePosition.X + ox, c.AbsolutePosition.Y + oy, c.AbsoluteSize.X, c.AbsoluteSize.Y }
	end
end
if ARGS.logs ~= false then
	local errs, seen = {}, {}
	for _, e in game:GetService("LogService"):GetLogHistory() do
		if (e.messageType == Enum.MessageType.MessageError or (ARGS.warnings and e.messageType == Enum.MessageType.MessageWarning))
			and (not ARGS.logSince or e.timestamp >= ARGS.logSince) and not seen[e.message] then
			seen[e.message] = true
			table.insert(errs, string.sub(e.message, 1, 200))
		end
	end
	res.consoleErrors = { table.unpack(errs, math.max(1, #errs - 9)) }
	if #errs > 0 then res.ok = false end
end
return HttpService:JSONEncode(res)

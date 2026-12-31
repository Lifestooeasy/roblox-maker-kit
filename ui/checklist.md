# Audit before you publish

## By script
Press Play in Studio with a phone chosen in the device emulator, open the screen you want to check, and paste this in the command bar **in the client view**. It only reads. It has not been run inside Studio yet, so treat its first answer with doubt.

```lua
local gui = game.Players.LocalPlayer.PlayerGui
local problems, buttons = 0, {}
local function shown(o)
	while o and o ~= gui do
		if o:IsA("GuiObject") and not o.Visible then return false end
		if o:IsA("ScreenGui") and not o.Enabled then return false end
		o = o.Parent
	end
	return true
end
local function say(o, what)
	problems += 1
	print(what .. ": " .. o:GetFullName())
end
for _, o in gui:GetDescendants() do
	if not o:IsA("GuiObject") or not shown(o) then continue end
	local size = o.AbsoluteSize
	if o:IsA("GuiButton") then
		if size.X < 44 or size.Y < 44 then say(o, "button under 44") end
		if size.X < 400 then table.insert(buttons, o) end -- wider ones are backdrops
	end
	if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" then
		if not o.TextScaled and o.TextSize < 14 then say(o, "text under 14") end
		if not o.TextFits then say(o, "text does not fit") end
	end
end
for i, a in buttons do
	for j = i + 1, #buttons do
		local b = buttons[j]
		local p, q, r, s = a.AbsolutePosition, a.AbsoluteSize, b.AbsolutePosition, b.AbsoluteSize
		if p.X < r.X + s.X and r.X < p.X + q.X and p.Y < r.Y + s.Y and r.Y < p.Y + q.Y then
			say(a, "overlaps " .. b.Name)
		end
	end
end
print(problems .. " problems")
```

Before you trust "0 problems", make one tiny button on purpose and see that it is found. The smallest phone is the run that counts. `TextSize` is read before any `UIScale`, so text on big screens is larger than reported.

## By eye, on each device size (see `phone-first.md`)
- [ ] Can you say in one second which thing is most important?
- [ ] One large button per page
- [ ] Middle of the screen clear during play
- [ ] Nothing under the top bar, the notch, the thumbstick or the jump button
- [ ] No label cut off, also with the longest number and name
- [ ] Buttons are one or two words
- [ ] Every button shows a pressed state and makes a sound
- [ ] Locked or unaffordable things say why
- [ ] Every pop-up has an X in the same place, and only one opens at a time
- [ ] At most one arrow or "do this" hint
- [ ] No button changes its job where the finger rests
- [ ] Prices ignore taps for a moment after appearing
- [ ] Meaning is not shown by colour alone
- [ ] Empty lists say something
- [ ] Menus survive a respawn
- [ ] "Tap" on touch, "Click" with a mouse

## Click like a troublemaker
- [ ] Open each pop-up while another is open
- [ ] Close each one with its X and with Back, then open it again: no old text, timers or double buttons
- [ ] Tap every button twice, fast
- [ ] Tap buttons with a thumb on the stick ([more faults like this](buttons-that-answer.md))
- [ ] Do what the guide does **not** say
- [ ] Respawn with a menu open
- [ ] Play as a brand new player **and** as one with a full save

## If an AI does the checking
- Ask it to find what is **wrong**, not to confirm that it is fine.
- One screen and one element at a time, with a close-up.
- Compare pictures taken at the same size.
- Let it make the smallest fix first, then measure again.

## On a real phone
- [ ] Hold it as a player would: can the thumbs reach the main buttons?
- [ ] Readable at half brightness
- [ ] All icons appear (Studio can show characters a phone does not)

## Someone new
- [ ] Hand it to a person who has never seen it. Say nothing. Note where they hesitate.

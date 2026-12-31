# funnel: where do new players stop?

Give the first session 5 to 12 steps. Then one picture shows at which one people leave. `src/Funnel.luau` is the rules, `funnel.spec.luau` the test.

```lua
local Analytics = game:GetService("AnalyticsService")
local now: Player -- whose turn it is: set it before each call
local funnel = Funnel.new("first1", { "joined", "play", "build", "day2" }, function(kind, name, index)
	pcall(function()
		if kind == "step" then
			Analytics:LogOnboardingFunnelStepEvent(now, index, name)
		else
			Analytics:LogCustomEvent(now, "Did", 1, { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = name })
		end
	end)
end)
```

Reading it afterwards, as plain text: [tools/read-funnel](../../tools/read-funnel/README.md).

**Traps**
- Read both: the funnel says where they stop, "did" says whether they skipped a step or went away.
- A step is something that has happened (a house stands), never a button that was pressed.
- Send nothing from Studio, and no names of players.
- Few players say little: under about a hundred new ones a difference is mostly chance (a rule of thumb).

Tested in the terminal; the sending has not been tried in Studio in this shape. [Docs](https://create.roblox.com/docs/production/analytics/funnel-events)

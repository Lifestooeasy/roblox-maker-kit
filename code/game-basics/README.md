# game-basics: what every game needs

Small modules, each usable alone. Take the file, leave the rest. **Nothing here has been seen in Studio yet**: it was only played in a terminal, with a stand-in for Roblox. Look at each part in Studio before you publish.

`src/shared` goes into ReplicatedStorage, `src/server` into ServerScriptService, `src/client` into StarterPlayerScripts, `src/first` into ReplicatedFirst. **Begin with `demo/`**: a small game with nearly all of it. `rojo build game-basics/demo.project.json -o demo.rbxl` makes a place you can open.

In the examples `saves` is the brick [saves](../saves/README.md), `kit` and `screen` come from the [ui-kit](../ui-kit/README.md), and `saved` is `saves:get(player.UserId)`. Each module makes its own corner in the save, so older saves need no step. The first lines of each file show all it can do.

| File | What it is |
|---|---|
| `demo/`, `demo.project.json` | the small game; `Calls.luau` lists all calls, `Goods.luau` what is sold and given |
| `rules.spec.luau`, `shop.spec.luau`, `play.spec.luau` | the tests |
| `more-roblox.luau` | what the tests need on top of `../tests` |

## 1. Leaderstats
The list at the top right. `Leaderstats.luau`, server:
```lua
local board = Leaderstats.new({ { name = "Coins", from = function(saved) return saved.coins end, short = Letters.short } })
board.show(player, saved) -- when the save is there, and after every change
```
`Letters` is in the ui-kit and writes 12480 as 12.4K. Without `short` the column is a plain number.
**Trap:** the folder must be called `leaderstats`, in small letters. A column with short words is text: check with two players that the order is right. [Docs](https://create.roblox.com/docs/players/leaderboards)

## 2. Settings
Music, sounds, low detail, hide others. `Settings.luau` (both sides) is the list and the check; `SettingsPage.luau` the page; `LowDetail.luau` and `HideOthers.luau` do the work. On the server:
```lua
calls.setting.on(function(player, key, value)
	local saved = saves:get(player.UserId)
	if saved and Settings.put(saved, key, value) then -- false: not in the list, or the wrong kind
		saves:touch(player.UserId)
		Settings.show(player, saved)
	end
end)
```
Call `Settings.show` also when the save has loaded. The device's side is in `demo/Main.client.luau`.
**Trap:** low detail switches off every particle and trail. Give an effect that players must see the attribute `Keep`.

## 3. Calls between device and server
`Remotes.luau`, with `Checks.luau` and `Limit.luau`. One list for both sides, as in `demo/Calls.luau`:
```lua
return Remotes.new({ buy = { Checks.text(20), Checks.whole(1, 10), most = 5 }, toast = {} }) -- 5 in a second
```
Server: `calls.buy.on(function(player, what, count) end)`, `calls.toast.to(player, "Hello")`. Device: `calls.buy.send("Hat", 1)`.
**Trap:** a check says that a value has the right kind, not that it is allowed. Whether somebody can pay, the server must still look up. [Docs](https://create.roblox.com/docs/scripting/events/remote)

## 4. Robux
`Shop.luau` for things bought again and again (products), `Passes.luau` for things bought once.
```lua
local shop = Shop.new({ products = { coins100 = { id = 0, give = function(saved) saved.coins += 100 end } }, saves = saves,
	ledger = DataStoreService:GetDataStore("Purchases"), wait = task.wait, spawn = task.spawn })
shop.listen() -- once. And shop.joined(player.UserId) when a save has loaded
```
Put your own id where the 0 is. Each purchase is written into a list of its own before Roblox hears "done", and the save remembers which ones it has had. So nothing is paid out twice and nothing is lost, even when a save is.
**Traps:** `give` changes only the save and must not wait. Never rename a product that was sold. Only one script may listen. Do not save what a pass gives: free trials end. Ask for the purchase on the device: `MarketplaceService:PromptProductPurchase(player, id)`.
`BindReceiptHandler` is the newer way; the guide still shows `ProcessReceipt`, which can call `shop.receipt(info)` too. [Products](https://create.roblox.com/docs/production/monetization/developer-products), [handler](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService), [passes](https://create.roblox.com/docs/production/monetization/passes)

## 5. Daily reward, codes, playing time
`Daily.luau`, `Codes.luau`, `Playtime.luau`, all on the server:
```lua
local coins, streak = Daily.claim(saved, os.time(), { 50, 75, 100 }) -- nil: had today's
local reward, why = codes.redeem(saved, "welcome", os.time()) -- why: "unknown", "used", "over"
playtime.tick(saved, 60, os.time()) -- once a minute; then playtime.claim(saved, os.time())
```
After each of them: `saves:touch(player.UserId)`. `CodeBox.luau` is the field for typing.
**Traps:** a list of codes in ReplicatedStorage can be read by everybody. A day begins at midnight UTC. Limit the call for codes to one a second, or somebody guesses them.

## 6. Top 10
Roblox shows a Global and a Friends list by itself: write the scores with `TopLists.luau`, then register the store in the Creator Hub. For a list of your own there are `top.global()`, `top.friends(player)` and `TopPage.luau`.
```lua
local top = TopLists.new(DataStoreService:GetOrderedDataStore("TopCoins"))
top.put(player.UserId, saved.coins) -- as often as you like; top.write() once a minute
```
**Traps:** only whole numbers. The docs do not say whether `GetFriendsWhoPlayedAsync` answers on the server: try it in a published place. [Leaderboards](https://create.roblox.com/docs/players/leaderboards), [ordered stores](https://create.roblox.com/docs/reference/engine/classes/OrderedDataStore), [limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)

## 7. Messages, "are you sure?", arrow
On the device:
```lua
messages.toast("Not enough coins", "danger")
messages.sure("Sell the hat?", "Sell", function() calls.sell.send("Hat") end)
Arrow.to(workspace.Goal, "Go here", function() messages.toast("You found it", "good") end)
```
**Trap:** text that another player has typed goes through `Filter.luau` on the server first. No answer means: show nothing. [Docs](https://create.roblox.com/docs/ui/text-filtering)

## 8. Badges, group, friends
Server: `badges.give(player, "firstWin")`, `Group.thank(player, saved, groupId)`, `boost.of(player)` (1.1 with one friend here). Device: `Invite.open("Come and play!")`.
**Trap:** the server remembers whether somebody is in the group. Who joins it now is thanked at the next visit; say so on the button. [Badges](https://create.roblox.com/docs/production/publishing/badges), [invites](https://create.roblox.com/docs/production/promotion/invite-prompts), [rewards for inviting](https://create.roblox.com/docs/production/promotion/referral-system)

## 9. Music and sounds
`Sounds.luau`, on the device. Made with the newer audio objects; Roblox advises against `Sound` and `SoundGroup` for new work.
```lua
local sounds = Sounds.new({ tap = { asset = "" } }) -- "rbxassetid://" and a number
sounds.play("tap")
sounds.volume("music", 0.5) -- from the settings
```
**Trap:** your place needs the right to use a sound, or it stays silent. [Docs](https://create.roblox.com/docs/audio/objects)

## 10. Start and end
`Loading.client.luau` goes away when the game and the save are there. `Life.luau` loads, saves each minute, at leaving and at the end, and tells everybody before an update:
```lua
Life.start({ saves = saves, ready = function(player, saved) board.show(player, saved) end, tell = function(text) calls.toast.all(text) end })
```
**Trap:** the message only comes when you choose a delay under **Restart Servers** in the Creator Hub. [Updates](https://create.roblox.com/docs/projects/update-games), [loading screens](https://create.roblox.com/docs/players/loading-screens)

## 11. Commands for yourself, and keys
`Admin.luau`: type `/coins 100` in the chat. Off until you write `on = true`; then only for the owner of the place, and for everybody in Studio. `Keys.luau`: a key or gamepad button that does something. **Trap:** a phone has no keys, so make a button too. [Chat commands](https://create.roblox.com/docs/reference/engine/classes/TextChatCommand), [input](https://create.roblox.com/docs/input/input-action-system)

## Not tested, not even in the terminal
The message before an update, the chat commands, `Filter.luau`, the loading screen, pressing a key, and whether a sound is heard. The examples on this page were not run one by one; the demo was.

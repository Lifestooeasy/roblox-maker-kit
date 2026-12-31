# Launch checklist

**Must** items block the launch.

## Must

- [ ] Progress saves in a **published** place: play, earn, leave, rejoin. Studio is not enough.
- [ ] Before you sell anything or allow trading: only one server at a time can hold a player's save ([saves](../code/saves/README.md#before-real-players-come))
- [ ] Data store keys contain the user id, so deletion requests can be handled ([right to erasure](https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten))
- [ ] Admin and test commands are off, or limited to your own user ids, checked on the server
- [ ] The server checks every request from the client (price, cooldown, ownership)
- [ ] Every mode played from start to end, console clean
- [ ] Test switches (speed up, give coins, force a result) work only in Studio
- [ ] Leaving in the middle of things breaks nothing
- [ ] Falling out of the world once: all screens are still there afterwards
- [ ] A player who does **not** follow the tutorial can do everything too ([how to test](../design/guide-that-suggests.md))
- [ ] Shapes or pictures made by script: the permission for mesh and image APIs is on for **this** place. In Studio it can look fine and be all boxes online
- [ ] Two or more real players tried it together
- [ ] Phone, tablet and computer screens: all text readable, nothing cut off
- [ ] Content questionnaire answered honestly ([maturity and compliance](https://create.roblox.com/docs/production/promotion/content-maturity))
- [ ] Paid random items: odds shown, restricted players blocked ([reveals](../cinematics/reveals.md#honest-odds))
- [ ] Player-typed text is filtered
- [ ] Every sound, picture, model and font is yours or licensed, and loads for a non-owner
- [ ] Purchases tested: the item arrives, also after a rejoin

## Should

- [ ] Sounds for the main actions
- [ ] A first minute that needs almost no reading
- [ ] No "PHOTO" or "TODO" placeholders, no fake names or fake countdowns
- [ ] Analytics: joined, first step done, returned
- [ ] Time from Play to moving, on a real phone
- [ ] Run your [simulated players](../design/simulated-players.md) once more on the numbers you ship
- [ ] A speed button or slow frames do not change who wins
- [ ] Own icon, 3 or more thumbnails, a clear description
- [ ] A reason to come back tomorrow

## At launch

- [ ] Publish the exact version you tested
- [ ] Join it yourself from the public page, on a phone too
- [ ] Servers with the old version are gone (restart them; best when nobody plays)
- [ ] Watch errors and the numbers the first days ([analytics](https://create.roblox.com/docs/production/analytics))
- [ ] Know how to go back to the previous version
- [ ] Only then a small [ad test](ads.md)

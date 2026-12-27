# Creator Hub: where to click

The [Creator Hub](https://create.roblox.com/dashboard/creations) is the website where your game's settings live. Menus move; these paths were read from Roblox's pages in December 2026 (links below). Buttons that spend Robux or make the game public are for **you** to press, not an AI agent.

## Publish
1. In Studio: **File → Publish**. Give icon, thumbnails, name, genre, description, **Save**.
2. Later: **File → Publish** sends your changes to the same place. **File → Publish As** overwrites another place or adds one: read the name before you click.
3. Make it public: **File → Publish**, answer the content questionnaire honestly. Who may join is set in the Hub under **Publish settings → Manage Audience**.

To reach **all ages** you need more than that (identity check, two-step verification, and a subscription or a refundable fee): read the current list on the [publishing page](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).

## Game pass (bought once)
1. Hub → your game → **Monetization → Passes → Create pass**. Icon (at most 512×512), name, description.
2. Set the price and put it on sale in the pass's sales settings (the [passes page](https://create.roblox.com/docs/production/monetization/passes) does not spell this step out).
3. Id for your script: hover the icon → **⋯ → Copy Asset ID**.

## Developer product (bought again and again)
1. **Monetization → Developer Products → Create developer product**. Icon, name, price, **Save Changes** ([page](https://create.roblox.com/docs/production/monetization/developer-products)).
2. Id: hover → **⋯ → Copy Asset ID**.
3. In the game, hand out the item in `ProcessReceipt` on the server (`../design/money.md`).

## Before you call it done
- [ ] Data stores work in Studio only if allowed: **File → Experience Settings → Security → Enable Studio Access to API Services**. Do this in a test copy: Studio then writes into the same saves as the real game ([data stores](https://create.roblox.com/docs/cloud-services/data-stores))
- [ ] Buy each thing once while testing (purchases made inside Studio are test purchases)
- [ ] Test with a second account: the owner may already own things a new player does not
- [ ] Run a test with two players in Studio's **Test** tab

Lessons from our own launches (may have changed): a pass shows on the game's page as soon as it is for sale, so keep unfinished ones off sale; after changing the genre it was locked for some weeks.

Next: `launch-checklist.md`, `page-and-pictures.md`, `ads.md`.

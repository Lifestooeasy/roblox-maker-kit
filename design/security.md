# Security checklist

Assume somebody can read every client script, call every remote with any values, as often as they like, and move their own character anywhere. Hiding a "secret key" in client code does not work. Read Roblox's [security tactics](https://create.roblox.com/docs/scripting/security/security-tactics).

## Every remote
- [ ] The server checks the **type** of each value
- [ ] Numbers: not NaN (`x ~= x`), not infinite, in range, whole where needed, not negative
- [ ] Strings and tables have a length limit
- [ ] Ids exist in the server's own list
- [ ] The player owns the thing, can afford it, is allowed now, is near enough
- [ ] A cooldown per player
- [ ] No remote that takes an amount of money, a price or a reward from the device

## Money and items
- [ ] Take payment and give the item with no yield in between
- [ ] Two quick requests cannot spend the same coins twice
- [ ] `ProcessReceipt` grants once, saves, then answers
- [ ] Leaving in the middle of a purchase or trade loses and doubles nothing
- [ ] A trade is one step: all or nothing
- [ ] Multipliers cannot stack for ever (reset, then apply)

## Data
- [ ] One server at a time holds a player's save
- [ ] A failed load never overwrites
- [ ] Old save versions are tested

## Game rules
- [ ] Time comes from the server, not the device
- [ ] Touched events and prompts are checked for distance and rate
- [ ] Race or obby results are checked for impossible times
- [ ] Random rolls happen on the server
- [ ] Admin commands check user ids on the server

## Keys and text
- [ ] Outside keys are kept in Roblox's secrets store, never in scripts or a repository
- [ ] Player-written text is filtered

## Also
- Log purchases and rare rolls, so you can answer "where did my item go?"
- Do not load models or scripts you have not read. Free models can hide a back door.
- Test with broken input on purpose: every check should be seen to refuse something.

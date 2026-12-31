# Looks: twelve ways a game can look

Pick **one**. Each folder has two pictures, `look.md` (colours, letters, shapes, buttons, windows, what not to do) and `tokens.luau`, a Theme for [ui-kit](../../code/ui-kit/README.md). Short word descriptions of further directions: [styles.md](../styles.md).

![All twelve](contact.jpg)

| Your game | Look |
|---|---|
| Towns, shops, cooking | [Shop Street](shop-street/look.md) |
| Collecting, pets | [Sticker Book](sticker-book/look.md) |
| Tycoons, unboxing | [Toy Box](toy-box/look.md) |
| Building, farming | [Little Worlds](little-worlds/look.md) |
| Travel, exploring | [Postcards](postcards/look.md) |
| Crafting, puzzles | [Paper Plan](paper-plan/look.md) |
| Minigames, obbies | [Candy Arcade](candy-arcade/look.md) |
| Cosy games, decorating | [Cosy Felt](cosy-felt/look.md) |
| Fights, heroes, races | [Pow!](pow/look.md) |
| Night towns, music, older players | [Neon Night](neon-night/look.md) |
| Races and fights, with code | [Pow! as built](pow-built/look.md) |
| Menus at night, with code | [Neon Night as built](neon-night-built/look.md) |

## Use a look
1. Copy its `tokens.luau` into the `kit` folder of ui-kit.
2. `local kit = Kit.new(require(kitFolder:WaitForChild("tokens")))`
3. That gives colours, letters and corners. Shapes such as stamps or stitches are your own work; Pow! and Neon Night are ready in [built/](built/README.md).

Which game suits which look is our judgement, not a measurement. The pictures are drawings made in a browser, with the [icons](../../icons/README.md) of this kit.

## Make your own, and keep all of them
1. Take real screens of your game: main view, one card, one list, one shop page. Draw every look over **the same** screens; else you compare layouts, not looks.
2. Ten looks, two screens each. Then five screens for the best three.
3. Icons are a layer of their own, so any look can be tried with any icons.
4. Write each down as a recipe: idea in one line, colours, letters, corners, edge, shadow, what not to do. A look without a recipe cannot be repeated.
5. **Keep the ones you did not take.** Each is a start for the next game, and costs nothing any more.

The same goes for maps. Three ways to show a world of islands, each good for something else:

| Map | How | Good for |
|---|---|---|
| All from above | one picture, signs with lines, drag and zoom | many places, quick travel |
| Two pictures side by side | the shared place and one's own | two homes, few places |
| No page at all | the camera flies up, the signs stand in the world | small worlds, a sense of place |

# Design playbook

What these games borrow from successful Roblox games, and the rules for making money from them.

## Picking a meme
- **Trend timing.** Kid memes peak and die in weeks. Aim for a playable first version within 3–5 days of approval; polish after it's live.
- **Copyright check.** Many memes are owned characters (animated series, YouTube channels, brand mascots). Use the *joke* or *format*, not the character, name, voice or music. Rate every idea Low / Medium / High risk. High is never built.
- **Fits a proven genre.** Pair the meme with a format kids already know how to play.

## Proven genres to pair memes with
| Genre | Core loop | Good when the meme is… |
|---|---|---|
| Obby | Jump through stages, checkpoints | a place, a chase, a "don't touch it" joke |
| Simulator | Click/collect → upgrade → sell → rebirth | an object or creature you can collect or grow |
| Tycoon | Buy droppers/buttons, build a base | a business, a factory, "making" something |
| Collect-them-all | Find/hatch variants, complete an index | a meme with many variants or characters |
| Escape / survive | Hide from or escape a chaser | a scary-funny character or sound |
| Tower / round-based minigames | Short rounds, winners get coins | a challenge or dare format |

## Engagement conventions (OK to use)
- Fast first minute: playing within 5 seconds, a reward within 30.
- Clear progression: visible levels, stages, index completion %.
- Rebirth/prestige with a permanent multiplier.
- Daily login rewards and a streak (the streak resets gently: you never lose items).
- Codes posted on the game page and social media for free rewards.
- Leaderboards, badges, and a "show off" item (trail, title, pet).
- Group rewards for joining the Roblox group, and a like/favorite reminder after a good moment (not on join).
- Regular updates tied to the meme's lifecycle; retire or re-theme when the trend dies.

## Monetization (Robux)
**Use:**
- **Game passes:** 2x coins, VIP area/chat tag, extra pet slot, radio/emotes, faster walk.
- **Developer products:** coin packs, skip-a-stage (obbies), rebirth tokens.
- **Cosmetics:** trails, auras, skins, titles.
- **Private servers** priced low.
- **Premium payouts:** engagement-based payouts from Roblox Premium players happen automatically; long sessions help.
- Typical prices: passes 49–399 R$, products 15–149 R$. Keep one cheap entry option.

**Rules (Roblox policy + our own):**
- Paid random items (eggs, crates, spins) **must show odds** before purchase, and follow Roblox's paid random item policy, including regional restrictions.
- Everything you can buy must be clearly labeled with what it is and its price. Use Roblox's standard purchase prompts.
- Free players must be able to finish the main game. Purchases speed things up or add style.
- No fake scarcity: no countdown timers on purchase offers, no "only 2 left" unless it's true.
- No pop-up purchase prompts during gameplay; offers live in a shop button or appear after a natural break (stage complete, round end), at most once per session per offer.
- No punishments you pay to avoid (e.g. losing progress unless you buy).
- Check the experience's content maturity label and questionnaire every release.

## Done checklist for a first release
- [ ] Core loop is fun for 10 minutes with no purchases
- [ ] Data saves (DataStore) and survives rejoining
- [ ] Shop with at least 2 passes and 2 products, IDs in `Config.luau`
- [ ] Daily reward + 3 launch codes
- [ ] Placeholder map (MapBuilder) and 2D art (make_art.py), then Studio art pass
- [ ] Thumbnail, icon and description (no copyrighted art)
- [ ] Tested on phone and tablet layouts (most kid players are on mobile)

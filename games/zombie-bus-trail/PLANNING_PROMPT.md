# Planning prompt: Zombie Bus Trail

Paste everything below the line into a planning AI (Claude, Claude Code, etc.). It produces the full
game design and build plan. The MVP in `games/zombie-bus-trail/` already exists; the plan should
grow it rather than start over.

---

You are the lead game designer and technical planner for a Roblox experience called
**Zombie Bus Trail** (working title). Produce a complete design document and phased build plan
that a team of humans and AI coding assistants can build from without asking follow-up questions.

## The pitch (from the creator)
A zombie apocalypse has hit America. Your survivor group decides the best way to survive is to keep
moving. The whole game happens around **your bus**. You never drive it. Instead you **build the
outside of the bus** (armor, spikes, turrets and more) to protect it from hordes of zombies on the
journey. Inspired by zombie tower-defense games and The Oregon Trail.

- A **starting town of survivors** teaches you how to build the bus and how to collect materials and
  money to buy better materials.
- A **shop** sells materials in levels (tiers).
- A **building system** lets each player decide how to build the bus and place pieces wherever they want.
- **The trail** runs between real major cities in America. The next destination is a random major
  city nearby. On every stretch of road something happens: a **horde** arrives and you stop and defend,
  or you stop at an **abandoned place** (gas station, factory, etc.) and get a chance to collect
  resources or money, or other events.
- The story, detailed mechanics and explanations are yours to design.

## What already exists (read before planning)
The repo `aadi-s-projects/meme-roblox-games` holds the MVP in `games/zombie-bus-trail/`. Read
`AGENTS.md`, `docs/design-playbook.md`, `docs/studio-art-pass.md` and the game's `DESIGN.md` and
`src/` first. The MVP has: the town of Fort Hope with three survivor NPCs and a 5-step tutorial;
scrap piles; a materials shop with tiers; slot-based bus building (sides, front, back, roof);
journeys between real US cities with horde, scavenge, choice and city-arrival events; scripted
zombies (walker, runner, brute); roof turrets; a player weapon; and saving. Base the plan on this
architecture: Luau, Rojo project, server-authoritative logic, code-built placeholder map
(`MapBuilder`) swapped for real models in the Studio art pass.

## Audience and rules
- Players are mostly 9–15 years old, mostly on phones and tablets. Every screen must work on touch.
- Zombies are cartoony and goofy, not gory: no blood, no body parts, no horror jump scares. Aim for
  Roblox's Mild maturity label.
- Follow `docs/design-playbook.md` monetization rules: no dark patterns, no fake timers, no
  pay-to-avoid-punishment, odds shown for any paid random item, free players can finish everything.
- Everything original: no copyrighted characters, music, names or logos. Don't use "Oregon Trail"
  in the game. Real US city names are fine.

## What to produce
1. **Vision and pillars.** One paragraph, plus 3–5 design pillars that settle arguments later.
2. **Story.** The world, why everyone heads where they're heading, the survivor cast (town NPCs,
   roadside characters), how the story is delivered (radio broadcasts, notes found while scavenging,
   NPC dialog), the main goal, an ending or endgame, and the tone. Keep it readable for a 9-year-old.
3. **Core loops.** What the player does every 30 seconds, every 5 minutes, every session and every
   week. Show how town, building, trail and events feed each other.
4. **Systems, each in enough detail to build:**
   - Town and tutorial: NPCs, tutorial steps, what unlocks when, how a new player learns everything
     in under 5 minutes.
   - Economy: currencies (cash, scrap, any others), every source and sink, and expected earnings per
     minute at each stage.
   - Materials and shop: every piece with tier, cost, HP, special effects, unlock requirements.
     Include armor, spikes, turrets, utility pieces (lights, fuel tanks, storage, repair drones,
     etc.) and anything else that makes building interesting.
   - Bus building: slot layout vs. free placement, rotation, rows, roof, bus upgrades (bigger bus,
     more slots, engines), saving layouts, visual feedback, mobile controls.
   - The trail: how cities and routes are picked, leg length, how many stops per leg, difficulty
     scaling by distance, and the overall map (start city to the final destination).
   - Events: a full catalog (hordes, scavenge locations, story choices, traders, ambushes, weather,
     bosses, rescues), each with triggers, outcomes, rewards and odds. Write at least 20 choice events
     with their actual text.
   - Combat: player weapons and upgrades, turret behavior, zombie types (at least 8, with stats and
     behaviors), boss zombies, horde composition by danger level, what happens when the bus is overrun.
   - Progression and retention: levels, unlocks, achievements, daily rewards, codes, leaderboards,
     "furthest miles" records, prestige or new-journey bonuses.
   - Multiplayer: solo buses vs. shared buses with friends (crew roles: builder, gunner, scavenger),
     how parties form, how rewards split, how it works in a 6–8 player server.
   - Monetization within the playbook rules: game passes, developer products and cosmetics with
     prices, and what free players get.
5. **UI/UX.** Every screen and HUD element, with a text wireframe of each. Mobile-first.
6. **Art and audio direction.** Look of the bus, town, roadside places and zombies; color palette;
   what's built in code vs. made in the Studio art pass; sound effects and music cues.
7. **Technical plan.** Module list (server, client, shared) with each module's responsibility,
   remote events and functions, the data model saved per player, how journeys are isolated per
   player or party in one server, performance budgets (max zombies, parts, mobile frame rate), and
   anti-exploit rules.
8. **Balance tables.** Prices, HP, damage, rewards and horde sizes by danger level, in tables.
   Include a rough simulation of how long a free player takes to reach each tier.
9. **Roadmap.** Phases from the current MVP to launch to live updates. For each phase: features,
   what "done" means, a size estimate (S/M/L), and dependencies. Mark what's in the MVP today.
10. **Risks and open questions.** What might not be fun, what might be too hard to build, and what
    the creator (Aadi) needs to decide. List the decisions with your recommendation for each.

## Output format
One Markdown document with the numbered sections above, using tables wherever there are numbers.
Write for a builder: concrete numbers, names and text, not "consider adding" or "could include".
When you make a choice the creator didn't specify, say it's your call and why in one line.

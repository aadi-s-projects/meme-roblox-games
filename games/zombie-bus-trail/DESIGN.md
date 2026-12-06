# Zombie Bus Trail

- **Slug:** `zombie-bus-trail`
- **Approved:** 2026-12-06, Aadi's own idea (not from a daily ideas Issue)
- **Pitch:** Zombie apocalypse. The best idea is to keep moving. The whole game happens around your bus: you don't drive it, you build its outside (armor, spikes, turrets) to survive hordes on a journey between real US cities. Inspired by zombie defense games and old pioneer-trail games.
- **Original take (copyright):** original characters (Mags, Pops, Rook), original town (Fort Hope), real city names only. No "Oregon Trail" name or assets.
- **Genre:** Base building + tower defense + travel roguelite
- **Full plan:** paste `PLANNING_PROMPT.md` into a planning AI to get the full design and roadmap.

## Core loop
- **Every 30 seconds:** shoot zombies from the roof, search crates at a stop, or make a road choice.
- **Every 5 minutes:** reach a city, cash in, buy better pieces, fill broken slots, drive on (or head home).
- **Every session:** push further than your best trip, unlock better tiers by reaching more cities.

## MVP: what's in
- **Fort Hope (town):** spawn, bus depot with a parking plot per player (up to 8), Pops' Trading Post, Mags (mechanic), Rook (scout at the gate), 8 scrap piles (45 s cooldown each, per player).
- **Tutorial (5 steps, checklist on screen):** talk to Mags, collect 3 scrap piles, buy a Wood Barricade, place it with BUILD, talk to Rook to hit the road. An opening radio message sets the story.
- **Shop:** Wood Barricade, Scrap Sheet, Steel Plate, Spiked Plate (thorns, unlocks at 1 city), Reinforced Plate (2 cities), Scrap Turret, Heavy Turret (2 cities). Costs cash + scrap. Robux passes/products show SOON until IDs exist.
- **Bus building:** 24 armor slots (4 columns x 2 rows per side, 2 x 2 on front and back) and 4 roof turret slots. Tap a glowing slot to place, tap a placed piece to take it off (town only). Placing also works at city stops (to fill broken slots).
- **Trip:** starts from the player's random home city. Next city is random among the 3 nearest unvisited cities. 2–4 stops per leg depending on distance. Each stop: Horde (45%), Scavenge (35%) or Choice (20%). First trip always starts with a small horde, then a scavenge.
- **Horde:** walkers, runners (danger 1.4+), brutes (danger 2.2+) spawn around the bus over 25 s and attack the nearest slots. Broken pieces are lost; empty/broken slots let zombies hit the bus itself. Player shoots with the Scrap Blaster; roof turrets auto-fire. Bonus cash when cleared.
- **Scavenge:** gas station, factory, pharmacy, farmhouse or hardware store appears; player is dropped beside the bus with 60 s to search glowing crates while a few zombies wander over. "Climb aboard" at the back of the bus or "Back on the road!" ends it.
- **Choices:** 8 road events (hitchhiker, broken bridge, army checkpoint, radio trader, fallen tree, dead mall, lost dog, dust storm) with odds, costs and rewards; some start a small horde.
- **City:** reward, 40-cash repair for +150 bus HP, shop + build, then "Drive on" or "Head back to Fort Hope".
- **Overrun:** bus HP 0 → lose half the cash earned this trip, go home. Bus is always fully repaired at home; broken pieces stay lost.
- **Saving:** cash, scrap, inventory, bus layout, tutorial, home city, cities reached, best trip. Daily reward with streak, codes `ROADTRIP` and `KEEPMOVING`.
- **Leaderboard:** Cash and Cities.

## Not in the MVP (see the planning prompt)
Co-op buses, more zombie types and bosses, bus upgrades (bigger bus, more slots), weapon upgrades, story arc and ending, sound and music, real 3D models.

## Monetization
| Type | Name | Price | What it does |
|---|---|---|---|
| Game pass | 2x Cash | 149 R$ | Double cash from everything |
| Game pass | 2x Scrap | 149 R$ | Double scrap from everything |
| Product | Cash Bag | 25 R$ | 300 cash |
| Product | Cash Crate | 99 R$ | 1,500 cash |

No paid random items, no pop-up offers. **TODO(Aadi):** create these on the Creator Dashboard and put the IDs in `Config.luau`.

## Testing in Studio
Build the place with `python3 tools/build_place.py games/zombie-bus-trail` and open `games/zombie-bus-trail/build/zombie-bus-trail.rbxlx`, or use `rojo serve`. Studio-only test commands are in `src/server/Dev.luau` (skip the tutorial, depart, kill zombies, pick choices, set bus HP).

## Map and assets
Placeholders are built in code by `Town.luau`, `Bus.luau` and `Trail.luau`. Any object can be replaced by a finished model in `ServerStorage.Models` with the same name.

| Name | What it should look like | Tool | Done |
|---|---|---|---|
| `Body` etc. (Bus) | Classic yellow school bus, roof deck with railings | procedural | [ ] |
| `Wood_*`, `ScrapSheet_*`, `Steel_*`, `Spiked_*`, `Reinforced_*` | Armor panels matching each tier | procedural | [ ] |
| `TurretMk1`, `TurretMk2` | Junk-built roof guns | procedural | [ ] |
| `JunkWall` | Walls of sandbags, tires and car wrecks | procedural | [ ] |
| `TradingPost` | Market stall with awning and shelves of parts | procedural | [ ] |
| `Diner`, `Watchtower`, `Tent`, `ScrapPile` | Survivor camp props | procedural | [ ] |
| `DeadTree`, `WreckedCar` | Roadside props | store / procedural | [ ] |
| `GasStation`, `Factory`, `Pharmacy`, `Farmhouse`, `Hardware` | Abandoned buildings | procedural | [ ] |
| Zombies, NPCs | Cartoony blocky figures (no gore) | mesh | [ ] |

## Status
- [x] MVP code, placeholder map, 2D art
- [x] Starts in Studio with no errors (Fort Hope, tutorial, dialog, HUD)
- [ ] Full trip tested by Aadi (horde, scavenge, choice, city, overrun)
- [ ] Studio art pass
- [ ] Shop wired with real Robux IDs
- [ ] Mobile layout tested
- [ ] Published

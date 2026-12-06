# Huss Huss Hoops

- **Slug:** `huss-huss-hoops`
- **Approved:** 2026-12-01, from `ideas/2026-12-01.md` idea #1 (Aadi, in a Claude session)
- **Meme:** "Huss Huss Huss / In this town everybody goes out partying except me", a Roblox-animated TikTok clip (Nov 13, 2026) of an avatar dribbling alone while everyone else parties. See [meme.com](https://meme.com/memes/huss-huss-huss-in-this-town-everybody-goes-out-partying-except-me) and [Know Your Meme, Nov 2026 nominees](https://knowyourmeme.com/editorials/poll/see-the-winner-of-november-2026s-meme-of-the-month).
- **Original take (copyright):** no clip, audio, avatar, creator name or quoted lines. Our own character (a kid in an orange hoodie), our own town ("Partyville"), and our own breath/bounce SFX, to be recorded. We only use the joke (stuck home dribbling while everyone parties) and the slang "huss".
- **Genre:** Simulator

## Core loop
- **Every 30 seconds:** hold DRIBBLE (or press E / gamepad X). Each bounce earns Huss and pops a "huss! +N". Step on the glowing pad under a hoop for a SWISH bonus (every 10 s).
- **Every 5 minutes:** buy the next ball (more Huss per dribble) or shoes (faster dribbles), unlock the next court (bigger multiplier), or fill the invite bar until the court's party lets you in.
- **Every session:** claim the daily reward, push to the next court, collect party invites, and rebirth when the Stadium party is done.

## Progression
- **Balls (7):** Old → Street → Glow → Disco → Comet → Golden → Galaxy (1 → 200 Huss per dribble).
- **Shoes (5):** Socks → Sneakers → High-Tops → Jet Kicks → Cloud Steppers (2 → 5 dribbles per second).
- **Courts (5):** Driveway (x1, free) → Park (x2) → School Gym (x3) → Rooftop (x5) → Stadium (x8). Bought in order. The street and locked courts pay the base rate.
- **Party invites (5):** dribble N times on a court (100 / 300 / 600 / 1,000 / 1,500) to get invited. The party yard door opens, and dribbling inside pays x1.5. Getting all 5 earns the **Party Animal** title (chat tag, kept forever).
- **Rebirth:** "The party's over... back home alone." Resets Huss, balls, shoes, courts and invites. Keeps trails, titles, codes and the daily streak. +50% Huss forever per rebirth. Cost starts at 3M and grows x2.5 each time.
- Rough pacing for a free player: ~1 hour to reach the Stadium and the first rebirth.
- All numbers are in `src/shared/Config.luau`.

## Monetization
| Type | Name | Price | What it does |
|---|---|---|---|
| Game pass | 2x Huss | 149 R$ | 2x Huss from every dribble, forever |
| Game pass | Auto-Dribble | 199 R$ | Dribbles automatically at your shoe speed (toggle) |
| Game pass | VIP Lounge | 99 R$ | Opens the VIP Party Lounge (+25% Huss there) and a [VIP] chat tag |
| Product | Huss Pack S / M / L | 25 / 75 / 149 R$ | 300 / 1,000 / 2,500 dribbles' worth of Huss. The shop shows the exact amount before buying |
| Product | Rebirth Token | 49 R$ | Rebirth without paying Huss |
| Huss cosmetics | Trails (4) | 2K–1.5M Huss | Show-off trails, no gameplay effect |

No paid random items. No pop-up offers: everything is in the SHOP button (Robux tab) and uses Roblox's standard prompts. Free players can unlock every court, invite and title. **TODO(Aadi):** create the passes/products and put their IDs in `Config.luau`. Items with ID 0 show "SOON" in the shop.

Launch codes (Config.Codes): `HUSSHUSS`, `PARTYTIME`, `DRIBBLE`. They pay in dribbles' worth, so they're useful at any stage.

## Map and assets
Placeholder map is built by `src/server/MapBuilder.luau`. 2D art is drawn by `tools/make_art.py` from `art/art.json`.

How finished models are matched (in ServerStorage.Models): first the exact name, then the name without trailing digits (a `StreetLamp` model is used for `StreetLamp1…21`), then a shared name where listed below (one `Hoop` model is used for every hoop). Pivot models at their center-bottom (groups) or center (single parts), matching the placeholder.

The map is "Partyville" at night. A road runs along X. North of it are the five fenced courts, each with an invite-only party yard behind. South of it are the shop, the VIP lounge and houses that are all partying. Spawn is on the lonely, floodlit driveway.

Checklist for the Studio art pass (`docs/studio-art-pass.md`), one line per object named in MapBuilder:

| MapBuilder name | What it should look like | Tool (procedural / mesh / store / keep placeholder) | Done |
|---|---|---|---|
| `TownGround` | Dark night grass, slightly bumpy | material (generate_material "night lawn grass") | [ ] |
| `MainStreet`, `RoadStripe*`, `Sidewalk1/2` | Asphalt street with yellow dashes, concrete sidewalks with curbs | material + keep placeholder | [ ] |
| `HomeHouse` | Small, quiet suburban house with garage. One dim bluish bedroom window, everything else dark | procedural | [ ] |
| `Mailbox` | Blue mailbox on a wooden post | procedural | [ ] |
| `TownSign` | Wooden welcome sign with neon edging (keep the SurfaceGui text) | procedural (keep the text part) | [ ] |
| `DrivewayFloodPole`, `DrivewayFloodArm`, `DrivewayFloodlight` | One tall lonely floodlight over the driveway hoop, warm cone of light | procedural | [ ] |
| `Hoop` (shared: `<Court>Hoop1/2`, `VipHoop`) | Street basketball hoop: metal pole, glass backboard, orange rim, white net. Faces +X; code rotates it | procedural | [ ] |
| `<Court>Hoop*Pad` | Glowing orange circle decal on the floor | keep placeholder | [ ] |
| `<Court>CourtFloor` (Driveway/Park/Gym/Rooftop/Stadium) | Driveway concrete, park green asphalt, gym wood planks, rooftop teal sport tiles, stadium polished wood | material per court | [ ] |
| `<Court>CenterLine`, `CenterCircle`, `Paint*` | Court markings | keep placeholder | [ ] |
| `<Court>Wall*`, `<Court>YardWall*` | Hedge (Driveway), chain-link fence (Park), brick (Gym), glass railing (Rooftop), stadium panels (Stadium) | procedural | [ ] |
| `<Court>Gate`, `<Court>PartyDoor`, `VipGate` | Glowing force-field barriers (yellow = buy, pink = invite only, gold = VIP). Keep them see-through: the client fades them when open | keep placeholder | [ ] |
| `<Court>GateSign`, `<Court>PartySign`, `ShopSign`, `VipSign`, `GymBanner`, `StadiumScoreboard` | Dark sign boards with neon frames. **Keep the parts** (their text is a SurfaceGui made in code) | keep placeholder | [ ] |
| `<Court>PartyFloor`, `<Court>DanceTile*` | Party yard ground plus a light-up dance floor (the client cycles tile colors) | keep placeholder | [ ] |
| `DJBooth` (shared: `<Court>DJBooth`) | DJ table with two decks, laptop and neon front strip | procedural | [ ] |
| `DrivewayGrill` | Backyard BBQ grill with glowing coals and smoke | procedural | [ ] |
| `StadiumStage` | Concert stage with truss and a big LED screen | procedural | [ ] |
| `Speaker` (shared: `<Court>Speaker1/2`) | Tall party speaker stack with glowing woofers | procedural | [ ] |
| `DiscoBall` (shared: `<Court>DiscoBall`, `VipDiscoBall`) | Mirror disco ball (client spins it) | mesh | [ ] |
| `SnackTable` (shared: `<Court>SnackTable`) | Party table with pizza boxes, chips and soda cups (no brands) | procedural | [ ] |
| `<Court>Balloon*` | Party balloons on strings | keep placeholder | [ ] |
| `Dancer` (shared: `<Court>Dancer*`) | Blocky party guest, arms up, original outfit (client bobs it). Make 2–3 color variants if possible | mesh | [ ] |
| `ParkBench1/2` | Wooden park bench | store (free generic bench) or procedural | [ ] |
| `RooftopBuilding`, `RooftopWindow*` | Mid-rise apartment block with lit neon windows | procedural | [ ] |
| `RooftopRamp`, `RooftopRampRail*` | Metal ramp with yellow safety rails | procedural | [ ] |
| `StadiumBleachers1/2` | Red-and-white bleachers | procedural | [ ] |
| `StadiumLightTower1–4` | Stadium light masts | procedural | [ ] |
| `StadiumScoreboardPost1/2` | Scoreboard supports | keep placeholder | [ ] |
| `ShopStand` | Street sneaker-and-ball stand with a striped awning and shelves of balls and shoes | procedural | [ ] |
| `ShopPad` | Glowing yellow pad ("step here to shop") | keep placeholder | [ ] |
| `VipFloor`, `VipWall*`, `VipCouch1/2` | Gold-trimmed rooftop-style lounge with velvet couches and rope barriers | procedural | [ ] |
| `PartyHouse` (shared: `PartyHouse1–6`) | Suburban house mid-party: every window glowing a different neon color, door open, lawn | procedural | [ ] |
| `StreetLamp` (shared: `StreetLamp1–21`) | Classic street lamp with warm bulb (keep a PointLight on the bulb) | procedural | [ ] |
| `Tree` (shared: `Tree1–16`) | Round leafy tree, dark night tones | store (free generic tree) | [ ] |
| `Car` (shared: `Car1–5`) | Simple parked hatchback, no brand badges (color can stay one model) | procedural | [ ] |
| `Boundary*` | Invisible walls | keep placeholder | [ ] |

The dribbling basketball is made by the client (`src/client/World.luau`), not MapBuilder, so it needs no model. An R15 dribble arm animation is listed in `Assets.Animations`.

2D art: `art/icon.png`, `art/thumbnail.png`, `art/ui/*.png` (huss, shop, ball, shoe, court, trail, gift, ticket, rebirth, invite, vip). Upload IDs go in `src/shared/Assets.luau`. `ui/ball.png` is light grey on purpose: code tints it to each ball's color.

Sounds to add (original or from Roblox's licensed library only, never the meme audio): ball bounce, a breathy "huss" puff, swish, purchase, party music.

## Status
- [x] Core loop
- [x] Data saving
- [x] Placeholder map + 2D art (cloud)
- [ ] Studio art pass: models, materials, uploaded images
- [ ] Shop wired with real IDs
- [x] Daily reward + codes
- [ ] Mobile layout tested
- [ ] Published

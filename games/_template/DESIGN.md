# <Game name>

- **Slug:** `<slug>`
- **Approved:** <date>, from `ideas/<date>.md` idea #<n>
- **Meme:** <what it is, links>
- **Original take (copyright):** <what we changed so nothing is copied>
- **Genre:** <obby / simulator / tycoon / …>

## Core loop
<What the player does every 30 seconds, every 5 minutes, and every session.>

## Progression
<Levels, stages, rebirths, index.>

## Monetization
| Type | Name | Price | What it does |
|---|---|---|---|

## Map and assets
Placeholder map is built by `src/server/MapBuilder.luau`. 2D art is drawn by `tools/make_art.py` from `art/art.json`.
Checklist for the Studio art pass (`docs/studio-art-pass.md`), one line per object named in MapBuilder:

| MapBuilder name | What it should look like | Tool (procedural / mesh / store / keep placeholder) | Done |
|---|---|---|---|

2D art: `art/icon.png`, `art/thumbnail.png`, `art/ui/*.png` → uploaded IDs go in `src/shared/Assets.luau`.

## Status
- [ ] Core loop
- [ ] Data saving
- [ ] Placeholder map + 2D art (cloud)
- [ ] Studio art pass: models, materials, uploaded images
- [ ] Shop wired with real IDs
- [ ] Daily reward + codes
- [ ] Mobile layout tested
- [ ] Published

# Studio art pass

The daily cloud run writes each game's code, a placeholder map (simple colored parts placed by
`MapBuilder.luau`) and flat 2D art (`art/`). This pass, run on a computer with Roblox Studio open,
turns that into the finished look: AI-generated 3D models, materials, real thumbnails, and uploaded
images. It uses the Roblox Studio MCP server, which only works with Studio running locally.

## One-time setup (per computer)
1. Install Roblox Studio and [Claude Code](https://docs.claude.com/en/docs/claude-code/overview).
2. In Studio: **Assistant → … → Manage MCP Servers → Enable Studio as MCP server**, then quick-connect **Claude Code**.
3. Install Rojo: run `rokit install` in this repo, then `rojo plugin install`.

## Running the pass for a game
1. `git pull`, then `git checkout game/<slug>`.
2. In Studio, open the game's place (or a new **Baseplate** place for a new game).
3. `cd games/<slug> && rojo serve`, then click **Connect** in Studio's Rojo plugin.
4. From the repo root, run:
   ```
   claude "Do the Studio art pass for <slug> following docs/studio-art-pass.md"
   ```

## Instructions for the AI doing the pass
Read `AGENTS.md`, the game's `DESIGN.md` (its **Map and assets** checklist is your to-do list) and
`src/server/MapBuilder.luau`. Use the Studio MCP tools.

1. **Check the connection.** `list_roblox_studios`, `get_studio_state`. Confirm the Rojo-synced scripts exist (`search_game_tree`).
2. **Make the models.** For every named object in `MapBuilder` that the checklist marks for a real model:
   - Use `generate_procedural_model` for buildings, platforms, props made of shapes (stays low-poly and fast), or `generate_mesh` for organic/character-like objects. Prompts must describe original designs: never ask for a copyrighted character, logo or brand, even by description.
   - Use `generate_material` for themed surfaces (e.g. "glossy candy ground").
   - Free Creator Store assets are allowed for generic props (trees, rocks) via `search_asset` + `insert_asset`. Only use assets that are free and look original; note each asset ID in DESIGN.md.
   - Put each finished model in `ServerStorage.Models`, named exactly like the `MapBuilder` object it replaces (e.g. `SpawnIsland`). Size and pivot it to match the placeholder. `MapBuilder` will automatically use it.
   - Keep part counts reasonable for phones (aim < 20k parts total, use `RenderFidelity` Automatic on meshes).
3. **Upload 2D art.** Use `upload_image` with raw GitHub URLs of the game's PNGs, e.g. `https://raw.githubusercontent.com/aadi-s-projects/meme-roblox-games/game/<slug>/games/<slug>/art/icon.png`. Put the returned IDs into `src/shared/Assets.luau` (edit the file in the repo, not in Studio: Rojo syncs it).
4. **Playtest.** `start_stop_play` (start_play), walk the main loop with `character_navigation` / input tools, check `get_console_output` for errors, and take `screen_capture` shots from good camera angles. Fix problems in the repo's Luau files. Stop the playtest.
5. **Thumbnails.** Use the best `screen_capture` shots as thumbnail references. If you can save them as files, add them to `art/screenshots/`; otherwise tell Aadi which camera angles to capture.
6. **Save.** `save_place` with a note like `art pass: <summary>`. 3D models live in the place file (ServerStorage.Models), so the place must be saved.
7. **Report.** Commit the repo changes (Assets.luau, DESIGN.md checklist, any fixes) on `game/<slug>` with a pull request or push to the existing one, and comment on the game's implementation Issue with what was made, what's left, and screenshots if you have them. Sign it `— Claude (for Aadi)`.

## What still needs a human
- Publishing the place to Roblox and setting it public.
- Creating game passes / developer products on the Creator Dashboard and pasting their IDs into `Config.luau`.
- Filling out the experience questionnaire (maturity label) and uploading the final icon/thumbnails on the experience's page.

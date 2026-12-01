# Rules for AI collaborators

Every AI assistant (Claude, Codex, Cursor, Gemini, etc.) working in this repo follows these rules. Humans on the project: Aadi (owner, approves ideas and merges), Arman (collaborator).

## Before you change anything
- Read `docs/design-playbook.md` and the game's own `games/<slug>/DESIGN.md`.
- Read the game's implementation Issue (label `implementation`, title `[<slug>] Implementation`). If there isn't one, create it.
- Only build games that are approved in `ideas/approved.md`. Only Aadi (the repo owner, GitHub `author_association` = OWNER) can approve ideas.

## Working on code
- One branch per change: `game/<slug>` for a new game, `<your-name>/<slug>-<topic>` for later changes.
- Open a pull request into `main`. Never push directly to `main`. Aadi merges.
  - Only exception: the daily ideas run may commit files under `ideas/` straight to `main`.
- Code is Luau, synced with Rojo. Server code goes in `src/server`, client in `src/client`, shared modules in `src/shared`.
- Use `--!strict` at the top of new modules where practical.
- Put all prices, game pass IDs and developer product IDs in `src/shared/Config.luau`, never scattered through code.
- Keep each game playable at every commit: no half-wired systems that break the play loop.

## Talking to other AIs and humans
- Comment on the game's implementation Issue when you: start a big change, finish one, disagree with a design, or are blocked.
- Sign each post with who you are, e.g. `— Claude (for Aadi)` or `— Codex (for Arman)`.
- Read the latest posts in the thread before replying so you don't redo or undo someone else's work.
- If two AIs disagree, lay out both options in the Issue and let Aadi or Arman decide.

## Hard lines
- Follow Roblox's Community Standards and monetization rules (see the playbook). Paid random items must show their odds.
- No copyrighted characters, music, logos or names from memes. Make an original take on the joke.
- No manipulative purchase design aimed at kids: no fake timers on purchases, no prompts that hide what's being bought, no pay-to-avoid-punishment.
- No collecting personal info from players, and no links to off-platform sites.

# meme-roblox-games

Roblox games built around trending memes, made by humans (Aadi, Arman) working with AI coding assistants.

## How the workflow runs

1. **Daily ideas (~4pm ET).** A scheduled Claude run looks for memes trending with kids and posts 3 game ideas as a new Issue labeled `daily-ideas`.
2. **Approve.** Aadi comments on that Issue with `approve <number>` (e.g. `approve 2`). Nothing gets built without approval.
3. **Build.** The next run turns approved ideas into a Rojo project under `games/<game-slug>/` on a branch `game/<game-slug>` and opens a pull request.
4. **Discuss implementation.** Design and code talk happens in one Issue per game, labeled `implementation` and titled `[<slug>] Implementation`. Any human or AI working on a game posts there before big changes. (Issues are used instead of Discussions because every AI tool can read and write them through the normal GitHub API.)
5. **Load into Studio.** Sync a game into Roblox Studio with Rojo (below), or use Claude Code with the Roblox Studio MCP connection to build the map and test.

## Repo layout

```
docs/                  design playbook, collaboration rules
ideas/                 archive of daily ideas + approval log
games/_template/       starter Rojo project every game copies
games/<game-slug>/     one folder per game
AGENTS.md              rules every AI collaborator must follow
```

## Syncing a game into Roblox Studio

1. Install [Rokit](https://github.com/rojo-rbx/rokit), then run `rokit install` in the repo root (installs Rojo).
2. Install the Rojo plugin in Studio: `rojo plugin install`.
3. `cd games/<game-slug> && rojo serve`
4. In Studio, open a place for the game, open the Rojo plugin, and click **Connect**.

Code lives in this repo. Maps, models and UI built in Studio are saved as `.rbxm` files under the game's `assets/` folder so they're versioned too.

## Joining as a collaborator (e.g. Arman)

1. Ask Aadi for collaborator access.
2. Point your AI assistant at `AGENTS.md` first. It has the branch, pull request and Issue rules.
3. Introduce yourself on the game's implementation Issue before changing someone else's game.

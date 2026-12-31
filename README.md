# Thousand Year Ritual

A solo journaling game about a wizard trying to keep hold of a human life while
magic asks for more of it.

You roll dice, land on a prompt, answer its question in a sentence, and pay what
it costs. Magical work goes into Projects, and mundane life goes into
Relationships. The two share the same few slots, so sooner or later you give one
up for the other. You write every word of the story yourself.

It is a mod of [*Thousand Year Old Vampire*](https://timhutchings.itch.io/tyov)
by Tim Hutchings, and it owes that game its engine: prompts, dice movement,
short entries, and too little room to keep everything. This is an unofficial fan
project, not affiliated with or endorsed by him, and it contains none of that
game's prompt text.

## What you can play now

An early version: make your own wizard or take the ready-made one, then play the
first eight prompts with a full record sheet. If your wizard dies and has a living
Heir, you play on as the Heir, with less than they had. A game ends after 12
prompts, if your line lasts that long, and then shows everything you wrote. The
game saves by itself, and you can close it and continue later. The
[roadmap](hub/roadmap.md) lists what comes next, and the
[design document](hub/gdd.md) describes the whole game.

## How to run it

There is no download yet, so you run it from the source with
[Godot 4.8](https://godotengine.org/download):

```
git clone https://github.com/garrettmarco-a11y/1kyr.git
cd 1kyr
git checkout factory/main
```

Then open Godot, import the `project.godot` file in that folder, and press F5.
`factory/main` has the newest version; `main` has the last one the owner approved.

## License

- **The code** is open source under the [MIT License](LICENSE). That covers the
  game's code, scenes and tests, and the factory.
- **The writing** is not: all rights are reserved in the prompts, rules, prompt
  packs and design documents. You're welcome to read them here, but please ask
  before you copy, adapt or publish them.

[COPYRIGHT.md](COPYRIGHT.md) lists which files each one covers.

## How it is built

The game is built by a "development factory": AI workers take orders from a
queue, other AI workers try to prove each result wrong, and plain code decides
what gets merged. The owner writes the design and opens each stage; the factory
plans, builds, reviews and merges the orders. The rest of this page is for
working on the game that way. To start a different game with the same factory,
use the [factory template](https://github.com/garrettmarco-a11y/godot-factory-template).

### Branches

- `main`: the owner's branch. Only the owner merges here, by pull request.
- `factory/main`: where accepted orders land. Only the integrator merges here.
  The owner promotes it to `main` by pull request after playing the build.
- `order/<id>`: one branch and one pull request per order. Leave these to the
  factory: an order merged by hand confuses the queue.

### Checks

The same commands run on a worker and in GitHub Actions (`.github/workflows/checks.yml`):

```
godot --headless --import
godot --headless -s tests/run_tests.gd
python3 -m unittest discover -s factory -p "test_*.py"
```

Tests live in `tests/test_*.gd`. Each method named `test_*` returns `""` to
pass or a message to fail.

### Layout

- `scripts/sim/`: the rules, which never need a screen. `scripts/ui/` and `scenes/`: the interface.
- `assets/packs/`: the prompts and the ready-made wizard, as data.
- `tests/`: Godot tests and the headless runner.
- `hub/`: what a new AI session reads to start cold: design, roadmap, decisions, role rules, specs, ledger.
- `factory/`: the order queue, the worker wrapper and the launcher. Its state in `factory/state/` is local and not committed.

### Running the factory

Everything below runs on the PC that hosts the factory. It needs Python 3 with
the `cryptography` package, git, the `gh` CLI, Claude Code (`claude`), and
Godot 4.8. Set `FACTORY_GODOT` to the Godot console executable if `godot` is
not on the PATH. Settings are in `factory/config.json`.

The factory signs in to GitHub as a GitHub App that has these repository
permissions: Contents, Pull requests and Issues (read and write), Checks and
Metadata (read). Set two environment variables, then check them:

```
FACTORY_APP_ID=<the App ID from the app's General settings page>
FACTORY_APP_KEY=<path to the app's private key .pem, outside the repository>
python factory/app_token.py
```

The worker gives the app's token to git and `gh` only. The Claude session is
started without it, so a session cannot push or merge.

#### One window

Run it from an up-to-date `factory/main` (`git checkout factory/main`, then
`git pull`), because the launcher reads the design documents from the branch that
is checked out.

```
python factory/run.py --rounds 3 --budget 15 --hours 2
```

This starts every worker slot listed in `factory/config.json` (a planner, an
analyst, a builder, a verifier and an integrator), shows their output together,
and runs autoplan: each time the queue runs empty it asks the planner for the
next round. Each slot works in its own clone, in a folder beside this one named
after it (`<game>-slots`), so two games on one PC never share clones; missing
clones are made for you.

It stops by itself after the given number of planning rounds, dollars or hours,
when an order is blocked, or when the planner finds nothing left in the current
stage. On stopping, or when you press Ctrl+C, the workers finish the orders they
hold, claim nothing new, and exit, and a summary is printed. The integrator,
which runs no AI and costs nothing, first merges any work that has already
passed review, for up to ten minutes. Press Ctrl+C a second time to stop at
once; orders in progress return to the queue.

The dollar figure is Claude Code's own estimate at list prices. On a
subscription sign-in nothing is billed per run; the work draws on the plan's
usage limits, which two factories running at once share.

- `--rounds 0` plans nothing and just works the queue until Ctrl+C.
- `--hidden-checks <folder>` gives verifiers extra checks, kept outside the
  repository as `code.md`, `spec.md` and so on, that makers never see.
- Each worker's full output is kept in `factory/state/logs/`.
- A worker that dies is restarted, three times at most.
- If orders wait for a role that no worker is covering, a WARNING line says so.

Do not run a second copy for the same game, or separate worker windows with the
same slot names, at the same time.

#### The queue by hand

```
python factory/coordinator.py submit --type code --title "Add a pause menu" --body "..."
python factory/coordinator.py list
python factory/coordinator.py unblock --order 12 --note "try again"
python factory/coordinator.py cancel --order 12
```

A maker's work goes to an `order/<id>` branch and a pull request into
`factory/main`. The verifier's verdict is posted there as a review. The
integrator merges once the checks are green. Three failed attempts block an
order, and so do five crashes in a row; `list` shows why. Running out of Claude
usage is neither: the worker waits ten minutes and tries again.

A single worker can still be run on its own, for example to debug one role:
`python factory/worker.py --worker builder-1 --role builder --clone ../<game>-slots/builder-1 --once`

### Not built yet

A GitHub Issues mirror of the queue, spending limits across orders beyond the
launcher's budget, and a windowed player session (the player role can only run
headless for now).

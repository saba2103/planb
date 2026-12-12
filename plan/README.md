# Building PlanB: the runner

Prompts are written in the PlanB planning project. Here, `plan/runner/run.py` feeds them to agy one after another, checks each result, merges it, and moves on. It stops only when it needs you. Progress shows in the **PlanB build tracker** artifact on claude.ai.

## One-off setup
1. agy is signed in (run `agy` once interactively), with the Figma and Dart MCP servers added (`agy mcp list` shows them).
2. Let agy run the build tools without asking. In `~/.gemini/antigravity-cli/settings.json`, merge in the `permissions.allow` list from `plan/runner/agy-permissions.json`. Headless agy can't ask you, so anything not allowed is skipped, and the runner records what was skipped in the tracker. (If you would rather allow everything, set `"skip_permissions": true` under `settings` in `plan/runner/build.json`. Faster, less safe.)
3. Keep keys in `env/staging.json` (gitignored). The runner checks that the keys a prompt needs are there before starting it.

## Run it
```
cd ~/Documents/Personal/Antigravity/PlanB
caffeinate -i python3 plan/runner/run.py
```
`caffeinate -i` keeps the Mac awake while it works (the lid can't be closed, though). Leave the terminal open. Ctrl-C stops it cleanly; running it again resumes the interrupted prompt in the same agy conversation.

For each prompt the runner:
1. Creates a branch from `main` (e.g. `p05a-home`).
2. Runs `agy -p` with the prompt file, unattended. agy writes its plan and a report to `plan/runner/reports/`.
3. Verifies on its own: `dart format`, `flutter analyze`, `flutter test --coverage`. If that fails, it sends the errors back to the same agy conversation (up to 2 fix rounds).
4. Merges into `main` and records time, tests, coverage, warnings, lines changed and tokens.
5. Goes on to the next prompt, unless a gate stops it.

## When it stops (you get a Mac notification)
| Gate | What you do |
|---|---|
| **Review point** (after P01, P03, P05b, P07b, P09b, P10b) | Try the app, check the review items in the tracker, then `python3 plan/runner/run.py approve P03` and run again |
| **Open decision** (bundle ID, revamp parts, …) | Decide in the planning project, then `run.py decide D01 "app.planb.planner"` |
| **Blocking product question** from agy | Answer it, `run.py answer Q04 "..."`, then `run.py retry P05b` |
| **Missing keys** in env/staging.json | Add them and run again |
| **Failed verification** after 2 fix rounds | Look at `plan/runner/logs/<ID>.log`, then `run.py retry <ID>` (add `--fresh` for a new agy conversation) |

`python3 plan/runner/run.py status` shows where things stand. `run.py run --dry-run` shows what would run next and what would stop it.

## Files
- `plan/prompts/`: one task per file, in order.
- `plan/runner/build.json`: the runner's state (local only, not in git). The planning project reads it to update the tracker.
- `plan/runner/reports/`: agy's plan and report per prompt (in git).
- `plan/runner/logs/`: full agy output per prompt (local only).

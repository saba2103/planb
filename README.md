# PlanB

**Your day. Reverse engineered.**

PlanB (Plan Backwards) is a duration-first daily planner built with Flutter 3.50.3 targeting Android, iOS, and web from a single codebase.

## Quick start

1. Install [FVM](https://fvm.app/) and the pinned SDK (`.fvmrc`):
   ```bash
   fvm install
   ```
2. Copy the example environment config (real `env/*.json` files are gitignored):
   ```bash
   cp env/staging.example.json env/staging.json
   ```
3. Install dependencies and run code generation:
   ```bash
   make get
   make codegen
   ```
4. Run on your target platform:
   ```bash
   make run-web
   make run-ios
   make run-android
   ```

## Common commands

Run `make help` to see all available targets (`get`, `codegen`, `format`, `analyze`, `test`, `check`, `run-android`, `run-ios`, `run-web`, `build-web`).

## Architecture & docs

- `AGENTS.md` — architecture rules and conventions
- `docs/decisions.md` — source of truth for product and stack decisions
- `docs/planb-tech-stack.md` — technical architecture and testing strategy
- `docs/figma-map.md` — Figma screen map
- `docs/build-log.md` — chronological build log

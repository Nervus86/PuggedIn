# Repository Guidelines

## Project Structure & Module Organization

PuggedIn is a WoW Forever recruitment addon. The client loads the root Lua files in the order listed in `PuggedIn.toc`. Keep `Core.lua` first so it initializes the shared `D` table before other modules use it.

- `Scores.lua` handles GearScore data. Keep `Gearscore_Forever` optional.
- `Whisper.lua` handles invite messages, and `Recruit.lua` manages recruitment.
- `History.lua` tracks player encounters and ratings.
- `Minimap.lua` provides minimap controls, and `UI.lua` renders the dashboard.
- `Media/` contains icons and textures. Update `README.md` when controls or commands change.

## Local Development & Testing

No build step is required. The local client links directly to this checkout. Save changes and run `/reload` in WoW. Leave the link intact and skip ZIP creation during development.

With Lua 5.1 tools installed, run this PowerShell command from the repository root to check each module for syntax errors.

```powershell
Get-ChildItem -Filter *.lua | ForEach-Object { luac -p $_.FullName }
```

This checkout has no automated test suite or coverage threshold. Verify changes in WoW Forever.

1. Open and close the dashboard using both `/pgi` and the minimap button.
2. Scan for candidates, apply a role filter, then exclude and restore a candidate.
3. For raid changes, check role capacities for 10, 20, and 40 players. For history changes, verify persistence across `/reload` without clearing saved data.

Report which checks passed and which still need client verification.

## Coding Style & Naming Conventions

Use Lua 5.1-compatible syntax, four-space indentation, and English UI strings. Keep helpers local and expose cross-module functions through `D` using lower camel case, such as `D.classLabel`. Match nearby formatting. No formatter or linter is configured.

## Commit & Pull Request Guidelines

Follow the short, imperative subjects in Git history, such as `Configure CurseForge packaging`. For pull requests, describe the behavior change, link relevant issues, list checks performed, and include screenshots for visible changes.

Preserve uncommitted edits. Leave branching, commits, pull requests, version bumps, tags, pushes, and releases to the maintainer unless explicitly requested.
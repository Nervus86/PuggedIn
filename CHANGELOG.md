# Changelog

## 0.7.0 — Player History

- Automatically records confirmed, connected dungeon and raid companions, even while the dashboard is closed.
- Private SavedVariables history organized by realm, with observed visits, class, last instance and last seen.
- Added the History tab and `/pgi history`, searchable list, sorting, editable 1–5 rating, plain-text comment and confirmed forget action.
- Known candidates display personal rating and visit count; their detailed notes appear in the tooltip. Right-click a known candidate or member to open the editor.
- No new addon messages, chat messages or automatic recruitment decisions are made by history.
- Visit count is not completion count. Live client visibility/range API behavior must be confirmed.

## 0.6.0 — Raid Mode (experimental)

- Added separate Dungeons and Raids recruiting modes, with independently saved activity selections.
- Discovers Raid category and activity IDs from Group Finder where exposed by the client.
- Added customizable 10-, 20- and 40-player raid composition presets, saved per character.
- Added a raid roster view with actual subgroup placement, class colors, local role assignments and cached GearScore.
- Added class filtering, class composition counts, absent-class visibility and average cached group GearScore with coverage.
- Supports raid leader and assistant invitations, actual member counts and pending-seat reservations. Conversion from party to raid is a separate manual action.
- Preserves the planned role of a newly joined player when the client supplies no role.
- Invite templates now accept `{activity}` as an alias of `{dungeon}` for dungeon or raid names. The fixed PuggedIn signature remains.
- Added raid/activity diagnostics to `/pgi debug`.

**Validation:** Lua syntax checks and simulated-client tests passed. Live raid category IDs, activity availability, conversion and other raid-specific API behavior still require validation on WoW Forever.

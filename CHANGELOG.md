# Changelog

## 0.9.0 — Native GearScore & Profile Sharing

- PuggedIn now calculates your GearScore and average equipped item level without GearScore Forever. Use `/pgi profile` to check your score, role, main talent tree and sharing settings.
- **Share is on by default.** PuggedIn can answer direct addon requests with your class, GearScore, item level, role and main talent tree even when the dashboard is closed. Use `/pgi share off` to opt out across your account. Existing preferences are preserved. History, ratings and notes stay private.
- Auto GS checks the GearScore Forever cache first. If a request produces no cache update within 15 seconds, it tries PuggedIn through the same rate-limited queue. When GearScore Forever requests are unavailable, it queries PuggedIn directly.
- Score tooltips identify self-reported PuggedIn profiles. Shared scores expire after one hour. Use `/pgi debug` to check request and reply counts.
- PuggedIn exchanges public version numbers independently of profile sharing. Update notices require reports from at least two distinct characters, ignore development versions and wait until combat ends. Use `/pgi updates off` to silence them.

## 0.8.0 — Candidate Actions and Multi-Role History

- Released the candidate menu, temporary exclusions and multi-role history from the 0.7.6 development build.
- Added an installable ZIP to GitHub Releases with the addon files under a single `PuggedIn/` folder.

## 0.7.6 — Candidate Menu and Dashboard Fix

- Right-click a candidate to open a native whisper, exclude them from the list or view their history when available. Opening a whisper leaves the message for you to write and send.
- Excluded players stay out of subsequent scans, invite recommendations and new GearScore requests until restored or the session ends. Use **Excluded** to restore one player or everyone.
- History now displays every observed role for a player. Changing roles during the same visit does not increase the visit count.
- Fixed a dashboard crash when opening from the minimap. Incomplete updates now report the missing function and module once.

## 0.7.5 — Local Development Build

- Combined the changes documented in 0.7.1 through 0.7.4 for local testing, including Auto Scan, player locations, role detection and the updated history editor.

## 0.7.4 — Auto Scan Countdown

- Player history uses font-independent star textures, saves ratings with a single click, and automatically saves comments while typing. The deletion confirmation remains.
- Added automatic detection of your own selected Group Finder role on WoW Forever, including a manual per-character override and safe handling of multiple/unknown roles.
- Split the recruitment panel and window builders to keep their closure sizes compatible with the WoW Lua client.
- Scan players displays the seconds remaining until the next automatic search, reaches zero, then restarts from the same 15-second scheduler.
- The countdown resets after a manual search, displays paused while automatic scans are suspended, and disappears when Auto Scan is disabled.
- Enabling Auto Scan starts the first search immediately when eligible; subsequent searches become ready every 15 seconds and wait for an actual gameplay key press or world click. Timer-only searches are not attempted.
- Keyboard listening is restricted to the ready state, with normal game input propagation and no triggering while typing, in combat or in another panel.
- Temporary failed, throttled or timed-out searches keep Auto Scan enabled and retry after 15 seconds. Explicit client blocks still stop automatic searches.

## 0.7.3 — Dropdown Arrow Fix

- Replaced unsupported Unicode arrows in the activity and class selectors with graphical dropdown arrows rendered by the native UI, independent of the client font.

## 0.7.2 — Player Location

- Added a dedicated LOCATION column showing the zone reported by Group Finder for each candidate in dungeon and raid recruitment.
- Location refreshes with manual or automatic scans and result updates; unknown locations are clearly marked.
- Expanded the dashboard without reducing the notes or role-icon columns, with a two-line location field and full text in the tooltip.

## 0.7.1 — Auto Scan

- Added a persistent, optional Auto Scan toggle for 15-second Group Finder updates in Dungeon and Raid modes.
- Manual Scan players remains available and resets the automatic refresh timer.
- Pauses when closed, in combat, in another dashboard panel or while the native finder is visible.
- Avoids overlapping searches, preserves filters and scroll position, and disables itself if the client refuses or fails an automatic search. Invitations remain manual.
- Live WoW Forever support for timer-initiated searches still needs verification.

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

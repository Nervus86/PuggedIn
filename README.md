<p align="center">
  <img src="Media/Icon.png" alt="PuggedIn logo" width="112" height="112">
</p>

<h1 align="center">PuggedIn</h1>

<p align="center">
  <strong>Good groups start with the right connections.</strong>
</p>

<p align="center">
  A modern dungeon and raid recruitment addon for World of Warcraft Forever.
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#commands">Commands</a> ·
  <a href="#faq">FAQ</a>
</p>

---

Building a dungeon group or raid should not mean switching between windows, hovering over every player to check their gear, or missing important Group Finder notes.

**PuggedIn** brings player recruitment, party composition, GearScore, item level, player location and listing notes together in a single, purpose-built dashboard. Find the right tank, healer or DPS for your next run, without losing sight of what the group actually needs. Switch between **Dungeons** and **Raids** in the header to recruit for five-player parties or larger groups.

Designed for **WoW Forever**, with optional **GearScore Forever** integration. PuggedIn is a standalone addon, not a patch for another recruitment addon.

## Features

| Feature | What it does |
| --- | --- |
| 🔄 Auto Scan | Optional Group Finder refresh on the next real gameplay key press or world click after each 15-second interval. Manual scanning stays available. |
| ⚡ Automatic GearScore | Shows cached scores immediately and queues missing scores when search results arrive. No need to hover over each player. |
| 📍 Player location | Dedicated zone column from the Group Finder, refreshed with search results. See whether players are already in the dungeon's area without hovering. |
| 📝 Group Finder notes | Displays players' original listing notes directly in the results, with full-note tooltips and plain-text search. |
| 🛡️ Native role icons | Uses World of Warcraft's familiar tank, healer and DPS icons for fast visual recognition. |
| 🔄 Automatic own role | Reads your selected Group Finder role, with a manual override available on your own party or raid card. |
| 👥 Party and raid composition | Tracks party or raid members, assigned roles, open slots and pending invitations. Plan raids for 10, 20 or 40 players with adjustable role targets. |
| ⚔️ Raid roster | Inspect all eight raid subgroups, local role assignments, class counts and average cached GearScore with the number of known scores. |
| 🎯 Smart recruitment | Recommends a candidate for an open role or lets you invite a specific player directly. |
| 🔎 Powerful filters | Filter by class, role, needed roles, minimum level, minimum GearScore and listing notes. Sort by recommendation, score, level or newest listing. |
| 💬 Invite whispers | Optionally send a personalized recruitment message when you manually invite someone, with the PuggedIn signature. |
| ⭐ Player history | Keeps a private history of players observed with you in dungeon and raid instances. Rate each player from 1 to 5, add a personal note, and recognize returning candidates. |
| 📍 Minimap launcher | Open the dashboard with a click, drag the custom blue icon into position, or right-click to access whisper settings. |

## Installation

### Requirements

- World of Warcraft Forever, client version 1.60.1 (interface `16001`).
- **GearScore Forever 1.6.5** is optional but recommended for GearScore and item-level information.
- No dependency on UltimateGroup or Wuber.

### Manual installation

1. Download the PuggedIn release ZIP.
2. Close the game.
3. Extract the `PuggedIn` folder into your game's `Interface/AddOns/` directory.
4. Launch the game and enable **PuggedIn** from the AddOns menu. Enable **GearScore Forever** for additional score coverage.
5. Click the blue **Pi** icon on the minimap or enter `/pgi` in chat.

The installation should look like this:

```text
Interface/
└── AddOns/
    └── PuggedIn/
        ├── PuggedIn.toc
        ├── Core.lua
        ├── Scores.lua
        ├── Whisper.lua
        ├── Recruit.lua
        ├── History.lua
        ├── Minimap.lua
        ├── UI.lua
        └── Media/
            ├── Icon.tga
            ├── Icon.png
            └── Star.tga
```

When updating, replace the addon files with the new release. Your saved settings are stored separately by WoW.

## Quick start

1. **Open PuggedIn** from the minimap or with `/pgi`.
2. Select **Dungeons** or **Raids**, then **choose an activity** using the searchable selector.
3. **Check your composition**. Your own role follows the Group Finder by default. Click your own card to cycle between Auto, Tank, Healer and DPS; click other party cards or raid roster entries to set their recruitment roles. In Raid mode, open **Composition** to adjust your targets.
4. Click **Scan players** to load candidates from Group Finder, or enable **Auto Scan** to refresh on a real gameplay input after 15 seconds.
5. Compare available GearScores, item levels, roles, player zones and notes. Apply filters if needed.
6. Click **Invite** on a candidate or **Invite recommended** to fill an open role.

**Auto Scan** is off by default and is saved across sessions. It starts a search immediately when enabled (or when the existing request/cooldown allows), then refreshes on the next real gameplay key press or world click after each 15-second interval while enabled. A timer alone never sends a search. It uses your selected activity and preserves the current filters. The **Scan players** button shows the remaining seconds until the next scan, reaching zero and waiting for a real input, then restarting after the search. Manual scans reset the timer. Automatic scans pause while the dashboard is closed, in combat, while editing another panel, or when the native Group Finder is visible. While chat or an edit box has focus, input-triggered searches wait. Keyboard input is enabled only with verified propagation, so normal bindings are not consumed; manual scanning remains available if the client cannot support it. Temporary search failures, throttling or timeouts re-arm after 15 seconds without switching Auto Scan off. Only an explicit client block or an unavailable/erroring search API or activity disables it; use **Scan players** or re-enable Auto Scan when the client allows it.

Invitations remain manual. PuggedIn does not automatically invite or whisper to players.

## Your own role

PuggedIn reads the Forever Group Finder role selection through the native role API. A single chosen role is used automatically, without modifying the original game setting. If multiple or no roles are selected, the current assigned group role is used when available; otherwise choose a local role. Click your own party or raid card to cycle Auto → Tank → Healer → DPS → Auto. A manual selection is saved per character until you return to Auto. Existing role assignments for other group members are unaffected.

## Raid recruitment

Select **Raids** in the header. PuggedIn discovers the client's raid category and activity list from Group Finder, separately from dungeons. Raid support in v0.6.0 is experimental until verified against the live WoW Forever client.

- **Composition:** choose 10, 20 or 40 players and set the tank, healer and DPS targets. The counts must add up to the selected size. Presets and custom compositions are saved per character; the suggested maximum is taken from activity metadata when the client provides a supported size.
- **Roster:** review all eight actual raid subgroups. The members' class colors, role icons and available cached GearScores are shown. Click a member to update their *local recruitment role*; PuggedIn does not move players between in-game subgroups or change official role assignments.
- **Class mix:** see class counts, including absent classes (zero). Use the class filter on the candidate list to find a specific class.
- **Average GearScore:** based only on raid members with valid cached scores, with the number of known scores displayed. Unknown scores are not counted as zero.
- **Invite reservations:** incoming invitations reserve a seat for up to 45 seconds. PuggedIn checks planned capacity, actual group size, pending invitations and leader/raid assistant permissions.
- **Convert to raid:** start by inviting players into a party. When you need more than five players, the party leader must click **Convert to raid** (if supported by the client). No automatic conversion or invitations occur.

The raid search still recruits solo candidates, not existing groups. If the client does not expose a raid category or usable activities, PuggedIn reports this instead of searching an unrelated category. Use `/pgi debug` to print the detected category, activity count and roster diagnostics.

## Player history (v0.7.0)

Good groups are worth remembering. The **History** tab collects characters observed with you in a dungeon or raid instance — even while the PuggedIn window is closed.

- See character names, class, number of observed visits together, last instance and recency.
- Choose a personal rating from **1 to 5**, or leave the player unrated. Write or edit a private comment (up to 500 bytes). Ratings save on click and comments save while you type; there is no Save button.
- Search by name, class, instance or comment, and sort by last played, personal rating, visit count or name.
- Recognize previously encountered players in recruitment results: their rating and visit count appear below their name. Hover over the row to read your comment, or right-click to open the editor.
- Right-click a known party or raid member to edit their history. Use **Forget** and its confirmation to delete a record; it will not be recreated during the same visit.

History is stored in WoW SavedVariables, shared by your characters on the same reported realm. It is not uploaded, sent to other players, used to automatically exclude candidates or included in invite whispers.

A visit is recorded only when the client confirms that a connected group member is visible or in group range while you are inside a dungeon or raid. Merely sending an invitation, grouping in town or finding a candidate does not create history. A continuous observed instance visit counts once per character; this is not a dungeon-completion counter. Players whom the client never exposes as nearby may be missing, and history begins when the addon is installed.

## GearScore without the guesswork

PuggedIn checks GearScore Forever's existing cache as soon as candidates appear. Missing or stale scores are queried automatically in the background while the dashboard is open, prioritizing visible candidates. Incoming validated scores update the list without any mouse interaction.

| Display | Meaning |
| --- | --- |
| Yellow score | Cached score obtained through inspection. |
| Teal score with an asterisk | Score reported through a compatible player's addon. |
| Queued / waiting | An automatic score request is pending. |
| No reply / unavailable / refused | A score could not be retrieved. This does **not** mean the player has zero GearScore. |

Hovering over a row shows the score source, age, available item level and delivery status. Hovering never triggers a request.

If GearScore Forever is unavailable or sharing there is disabled, PuggedIn queries compatible PuggedIn users directly. Otherwise it tries PuggedIn after 15 seconds without a cache update. Both requests use the same queue. A fresh GearScore Forever record takes priority. PuggedIn keeps peer scores in memory for up to one hour. Scores are self-reported and may be unavailable.

Requests are rate-limited (one every two seconds, no more than 24 per minute, with a normal ten-minute per-character cooldown after the last attempt). They pause when the window is hidden, in combat or when the search results expire. Turn off **Auto GS** to stop outgoing queries.

### Profile sharing and updates

**Share** defaults to **ON**. PuggedIn answers direct requests with your class, locally calculated GearScore, average equipped item level, role and dominant talent tree, even when the dashboard is closed. Use `/pgi share off` to disable profile sharing across your account. Your choice persists across reloads.

Check your own values with `/pgi profile`. A tie or unreadable talent layout yields an unknown specialization. Shared roles and specs appear in score tooltips and do not change invite decisions. History, ratings and notes stay private.

Direct PuggedIn requests and replies carry the public addon version even when profile sharing is off. There is no separate broadcast. Development versions are omitted. An update notice requires at least two distinct characters in the same session within 24 hours and at least one third of newer-version reporters using that version or higher. Notices wait until combat ends and appear once per session, at most once per day per account for the same version. They reflect versions seen in game. Check CurseForge or Wago for availability.

## Player location

The **LOCATION** column shows each candidate's reported zone (for example, Eastern Plaguelands or Orgrimmar). It updates with manual or automatic Group Finder scans and result-update events. A missing location is shown as an em dash. The zone comes from the game client; it is not a GPS position, exact distance or proof that a player is inside the dungeon. Full location text is available in the candidate tooltip.

## Group Finder notes matter

A player might be looking for a quest run, a specific boss, a full clear or a particular loot arrangement. PuggedIn gives those notes their own column instead of hiding them behind a tooltip.

- Hover over a row to read the complete note.
- Use **Find notes** to search readable comments.
- Notes protected by the game's Kstring mechanism are passed unchanged to the native renderer. These rows remain visible during a note search because the addon cannot read the protected text.

## Invite messages

Make invitations more personal without typing the same message repeatedly.

Open **Whisper settings** from the sidebar, right-click the minimap icon or enter `/pgi whisper`. Edit the message and preview it. Every recruitment whisper includes the fixed signature `(via PuggedIn)`.

**Default template**

> Hey {name}! I'm putting together a group for {dungeon}. Would you like to join as {role}? (via PuggedIn)

| Placeholder | Replaced with |
| --- | --- |
| `{name}` | The candidate's character name |
| `{dungeon}` | Selected dungeon or raid (backward-compatible placeholder) |
| `{activity}` | Same as `{dungeon}`; convenient for raid recruitment |
| `{role}` | The role for which the candidate is being invited |
| `{addon}` | PuggedIn |

Invite whispers are enabled by default. From v0.5.2, the signature is automatically appended to every non-empty recruitment whisper and cannot be disabled separately. Disable **Whisper on invite** to send the group invitation alone. A whisper is attempted only after a manual group invitation is requested without a synchronous rejection. It is not sent by scanning or score lookups, and no separate advertising messages are sent. There is a five-minute per-character whisper cooldown and a 255-byte message limit. The game may still refuse delivery.

## Minimap controls

| Action | Result |
| --- | --- |
| Left-click | Open or close PuggedIn |
| Right-click | Open invite whisper settings |
| Drag | Reposition the minimap icon |
| `/pgi minimap` | Hide or restore the icon |

The icon's position and visibility are saved between sessions.

## Commands

| Command | Description |
| --- | --- |
| `/pgi` or `/puggedin` | Open or close the dashboard |
| `/pgi whisper` | Open invite whisper settings |
| `/pgi minimap` | Toggle the minimap icon |
| `/pgi raid` or `/pgi dungeon` | Open the dashboard and select the recruitment mode |
| `/pgi composition` | Open the raid composition planner in Raid mode |
| `/pgi roster` | Open the raid subgroup roster in Raid mode |
| `/pgi history` | Open your private player history |
| `/pgi debug` or `/pgi status` | Print GearScore, Group Finder category and roster diagnostics |
| `/pgi retry` | Resume a paused GearScore queue without bypassing cooldowns |
| `/pgi profile` | Preview your profile, sharing settings and protocol status |
| `/pgi share on` / `off` | Enable or disable PuggedIn profile replies |
| `/pgi updates on` / `off` | Enable or silence update notices |

## FAQ

**Why do some players have no GearScore?**  
They may not have a recent cached score, may not use a compatible addon with sharing enabled, or may not respond to addon messages. Unknown is not the same as zero.

**Can I use PuggedIn without GearScore Forever?**  
Yes. Recruitment, party management, notes, role filters and the minimap launcher still work. GearScore and item level may be unavailable.

**Does PuggedIn send invitations or whispers automatically?**  
No automatic invitations are sent. A recruitment whisper can accompany a manually initiated invitation if the option is enabled. Automatic GearScore requests are separate, rate-limited addon messages.

**Does it replace the entire Group Finder?**  
Not yet. PuggedIn focuses on finding solo candidates for dungeon and raid groups. Creating or managing your own Group Finder listing, recruiting existing groups, raid lockout verification, subgroup reassignment and loot management are not implemented. Refresh manually or use Auto Scan when supported by the client.

**Does it work with retail WoW, Classic or other servers?**  
PuggedIn targets WoW Forever. Compatibility with other clients or servers has not been established.

## Development status and feedback

PuggedIn is currently in early development. The Lua modules have been syntax-checked and exercised in a simulated WoW client, including raid category discovery, 10/20/40-player capacities, subgroup display, role plans, raid conversion and invite permissions. The history module has also been tested for instance observations, visit deduplication, persistence, the local editor and closed-window tracking. Actual raid category availability, proximity signals and API behavior still require confirmation on WoW Forever; gear availability and protected note rendering also depend on the client.

Bug reports and feature requests are welcome. When reporting an issue, include:

- PuggedIn version and client version
- Steps to reproduce the issue
- Relevant screenshot or Lua error, if available
- Output of `/pgi debug` for GearScore or raid recruitment problems

To display Lua errors in the client, run `/console scriptErrors 1`.

## License

PuggedIn's source code is released under the [MIT License](LICENSE).

PuggedIn is an independent community project. It is not affiliated with or endorsed by Blizzard Entertainment, the World of Warcraft Forever team, GearScore Forever, or LinkedIn. World of Warcraft and its in-game assets belong to their respective owners.

---

<p align="center"><strong>Find your people. Fill your group. Get into the instance.</strong></p>

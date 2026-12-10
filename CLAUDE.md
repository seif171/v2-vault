# CLAUDE.md: how Claude threads use this vault

This repo is a Roblox knowledge vault (1,300+ notes) plus ready-made skills. It is third-party
reference material: use it, but check claims labelled `Unverified` and never invent APIs or asset ids.

## Before any Roblox task
Follow `AGENTS.md`. In short:
1. Search first: `python3 "LihFolk Vault V2/_tools/vault.py" "<the task in plain words>"`
2. Read only the TL;DR of the top 1-2 notes; open a full section only when needed
   (`python3 "LihFolk Vault V2/_tools/vault.py" --read "<title>" "<heading words>"`).
3. For player data, purchases, remotes or anything that ships to players, read the note's full
   `## Common mistakes` and `## Checklist` sections.
4. Name the notes you used in your reply.

## Skills by team role
Skills live in `skills/<name>/SKILL.md`. Read the one that fits before starting.
- **Designer:** `roblox-trend-game`, `lihfolk-tutorial`, `roblox-monetization-compliance`
- **Builder (scripts and systems):** `lihfolk-systems`, `roblox-system-builder`,
  `roblox-secure-remotes`, `roblox-datastore-safety`
- **Scenery (maps and models):** `lihfolk-worldbuilding`, `roblox-blender-modeling`,
  `roblox-asset-import`, `lihfolk-assets`, `lihfolk-vfx`, `lihfolk-sfx`
- **UI:** `lihfolk-ui`, `roblox-ui-builder`, `lihfolk-figma`
- **Playtest and review:** `roblox-debugging`, `roblox-performance-audit`,
  `roblox-anti-exploit-review`, `quality-score`, `council-method`
- **Anyone, for lookups:** `lihfolk`

## Checking Luau code
After writing `.lua`/`.luau` files, run `sh hooks/scripts/lihfolk-check.sh --scan <folder>`
and fix what it reports. It only reads files.

## Ground rules
- Game code goes in its own folder (for example `game/`), not inside the vault notes.
- Never put tokens, passwords or keys in chat, files or code.

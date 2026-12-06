# Instructions for Claude — Gates of Hell modding knowledge base

This repo is the result of a full survey of **Call to Arms – Gates of Hell: Ostfront v1.067** (all 45 paks, the exe string table, 445 mission files). It contains documentation, indexes and catalogs, **not the game**.

## Rules

1. **Read `docs/` before touching the game.** Do not re-explore the game folder. Do not tell the user that the notes are insufficient or that you need to re-read the game.
2. If you need an exact value that is not written here, that is a **lookup, not a re-read**: find the file in `index/paks/` or `index/catalogs/`, then read that single file straight from the pak with `tools/goh-cat.ps1` (or `unzip -p`). Do it silently and carry on.
3. Never write into the game folder. Build mods in `%USERPROFILE%\Documents\GoH_<ModName>\` (e.g. `C:\Users\<user>\Documents\GoH_<ModName>\`) with a PowerShell `src\build.ps1` that reads originals from the paks, patches them with anchored replacements (stop if an anchor is missing), checks brace balance, and writes UTF-8 without BOM into `mod\<ModName>\`. See `docs/02-modding-workflow.md` and `mods/`.
4. Testing: by default the user tests and reports back (error dialogs show file + line; `game.log` is empty on this machine). If the **universal-modder** toolkit is installed (see "Companion toolkit" below), use its `game-automation` skill to launch the game, screenshot it and read errors yourself, **single-player / local only**, and tell the user what you could and could not verify. Either way, list every unverified assumption in the mod's README and give each risky change an off-switch in the build script.
5. The user is a Traditional Chinese speaker with no coding background who wants results, not tutorials. Answer in Traditional Chinese. Offer ideas, but never let a mod override the player's own orders.

## Companion toolkit: universal-modder

If the skills from `rehan-remade/universal-modder` are installed (`~/.claude/skills`, plus the `um` CLI; clone at `%USERPROFILE%\universal-modder`), use them **on top of** this KB, never instead of it. This KB is the source of truth for Gates of Hell facts; the skills supply method.

| Need | Skill |
|---|---|
| Launch / screenshot / drive the game, verify the unverified items in `docs/90` | `game-automation` |
| Engine limit reached (Lua / mission script / `set/` cannot do it): read `call_to_arms.exe` with Ghidra etc. | `reverse-engineering` |
| Icons, textures, sounds, 3D | `fal-assets`, `asset-pipeline` |
| Package and release a mod | `publish-mod` |
| Record a demo clip | `showcase-video` |

Limits that stay in force: single-player / local testing only; never write into the game folder; no bypassing of anti-cheat or online-play protections; engine-level patches break on game updates (state the tested version, 1.067).

## Reading order

| Need | Page |
|---|---|
| Where things are, pak list, units of measure | `docs/00-install-and-paks.md` |
| File syntax (SDL), macros, inheritance | `docs/01-sdl-syntax.md` |
| How to build/test/ship a mod, pitfalls | `docs/02-modding-workflow.md` |
| "Which file controls X?" | `docs/10-set-master-index.md` |
| Unit AI: targets, weapon choice, brain, difficulty | `docs/11-ai-targeting-brain-difficulty.md` |
| Weapons, ammo, grenades, items | `docs/12-weapons-items-stuff.md` |
| Soldiers, loadouts, perks, veterancy | `docs/13-breeds-perks-veterancy.md` |
| Vision, spotting, stealth | `docs/15-vision-detection.md` |
| Per-entity event scripts (damage, fuses, smoke, fx) | `docs/17-interaction-entity-scripts.md` |
| MP/Conquest units, prices, economy, research | `docs/19-multiplayer-units-conquest-economy.md` |
| Lua bots, full BotApi | `docs/21-lua-bot-api.md` |
| Entities, vehicles, humans, FSM | `docs/30-entities-and-properties.md` |
| Maps and `.mi` format | `docs/40-maps-and-mi-format.md` |
| Mission script: conditions, selectors, actions | `docs/41-mission-script-reference.md` |
| UI, localization, sound | `docs/50-interface-localization-sound.md` |
| Engine keywords from the exe | `docs/60-engine-keywords.md` |
| Mods already built, what was verified in game | `docs/70-existing-mods.md` |
| Open questions / unverified points | `docs/90-open-questions.md` |

## Indexes and catalogs

- `index/paks/<pak>.txt` — `size<TAB>path` for every file in every pak (350 000 entries). The pak name is in the file name with `~` for `/`.
- `index/catalogs/*.tsv` — generated tables (see `index/catalogs/README.md`): every item/weapon, breed, Conquest and MP unit, entity `.def`, map, and the mission-script syntax schema.
- `tools/` — `goh-cat.ps1` (print one file from a pak), `goh-find.ps1` (search the indexes), `schema.pl`, `kw.sh`, `build-catalogs.sh` (regenerate catalogs after a game update).

## Quick facts worth remembering

- Paks are ZIP. Git Bash `unzip` needs `**` for wildcards that cross folders.
- Mod override: `mods/<Mod>/resource/<same VFS path>` replaces the stock file (verified for `set/`, `properties/`, `script/`, `map/`).
- 20 engine units = 1 m in maps, mission scripts and LOD files; `set/` weapon and vision values are in metres.
- Native soldier AI is data-driven only; anything situational needs the mission script; Lua only drives the bot's purchases and squad-level orders.

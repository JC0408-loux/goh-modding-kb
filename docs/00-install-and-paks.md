# 00 — Install layout, paks, versions

Game: **Call to Arms – Gates of Hell: Ostfront** (Steam app 400750), engine **GEM2** (Best Way / Digitalmindsoft).
Surveyed version: **1.067** (exe FileVersion 1.0.6.7, Steam buildid 25492057, surveyed 2026-11-15).
Install root (this machine): `C:\Program Files (x86)\Steam\steamapps\common\Call to Arms - Gates of Hell`

## Top level

| Path | What it is |
|---|---|
| `binaries/x64/call_to_arms.exe` | Game. `call_to_arms_ed.exe` = map/mission **editor**, `call_to_arms_server.exe` = dedicated server, `call_to_arms_workshop.exe` = Steam Workshop uploader. `announcements.set` here is the main-menu news list. |
| `resource/` | All game data, in `.pak` files (plain **ZIP** archives, zip64 for the big ones). |
| `localizations/` | `default.pak` (English `.pot` templates), `ch.pak` (Chinese `.po`), `ch_video.pak` (localized videos). |
| `mods/` | Local mods go here. Ships with `template/` (mod skeleton + readme) and `tools/` (3ds Max exporter plug-ins, `map_editor(eng).pdf`, `mission_editor(eng).pdf`). |
| User data | `Documents\my games\gates of hell\` → `profiles/<id>/options.set` (settings, enabled mods, difficulty), `log/game.log` (empty on this machine, the game does not write it). |

## Every pak (path, #files, what is inside)

All paths below are relative to `resource/`. Inside a pak the paths start at the pak's own root folder; the engine mounts every pak into one virtual file system (VFS) rooted at `resource/` — e.g. `gamelogic.pak` contains `set/…` and `script/…`, so the VFS path is `/set/target/ammo.set`.

| Pak | Files | Contents (VFS root folders) |
|---|---|---|
| `gamelogic.pak` (13 MB) | 8 969 | **`set/`** (all gameplay rules: weapons, breeds, AI targeting, difficulty, vision, conquest economy, MP unit lists…) and **`script/multiplayer/`** (Lua bot AI). The single most important pak for gameplay mods. See docs 10–21. |
| `properties.pak` (74 MB) | 1 792 | **`properties/`**: entity class templates `*.ext` / `*.inc` (human, tank, car, cannon, stuff…), `human_fsm/` (soldier state machine), `animation/` (1 606 `.anm`), `selection/`, `shadow/`. See doc 30/31. |
| `entity/entity.pak` | 2 919 | `entity/` misc entities: `fx/` (detonation, hit, smoke, weapon flashes…), `service/` (helpers, killzones, MP spawn helpers, pointers), `particle/`, `-fauna/`, `mapping_assets/`, `misc/`. |
| `entity/-vehicle.pak` (5.5 GB) | 113 317 | `entity/-vehicle/` every vehicle, tank, cannon, aircraft, ship, train: `.def` (definition), `.mdl` (skeleton/model tree), `.ply` (mesh), `.vol` (collision volumes), `.anm`, `.mtl`. |
| `entity/humanskin.pak` | 23 485 | `entity/humanskin/[germans]`, `[soviets]`, `[united_states]`, `[united_kingdom]`, `[finnish]`, `[civilians]`, plus base `human/`, `human_for_cover/`, `fps_view/`. One folder per soldier skin (`.def` + `.mdl` + `.ply`). |
| `entity/inventory.pak` | 12 391 | `entity/inventory/` world models of items: `-weapon`, `-ammo`, `-gear_wearable` (helmets, backpacks), `-stuff`, `-tools`, `-medical`. |
| `entity/construction.pak` (2 GB) | 93 523 | `entity/construction/` buildings, fortifications, sandbags, fences, bridges, trenches, props. |
| `entity/flora.pak` | 1 758 | `entity/flora/` trees, bushes. |
| `entity/landscape.pak` (5 GB) | 6 196 | `entity/landscape/` rocks, cliffs, terrain decals, ground detail objects. |
| `map/multi.pak` (10 GB) | 2 013 | `map/multi/<mapname>/` all multiplayer + Conquest maps. Conquest maps are `dcg_*`. Shared mission script `map/multi/dcg_script.inc`, `dcg_vars.inc` and other `.inc`. See doc 40/41. |
| `map/single.pak` | 229 | `map/single/` campaign missions (base game) + tutorial. |
| `dlc1.pak`, `dlc2.pak`, `dlc3.pak`, `dlc5.pak` | 482/109/504/42 | DLC **maps and missions only** (`map/…`, mission videos, `.set` mission configs). No gameplay `set/` overrides — DLC units live in the base paks and are gated by `set/registry/dlc.reg`. |
| `interface/interface.pak` | 2 078 | `interface/` UI: `.set` layouts, `.xml`, fonts, cursors, icons (`.tga/.dds`), html/js for web panels. |
| `interface/pages.pak` | 1 467 | Menu page art. |
| `interface/scene.pak` | 33 334 | In-game HUD art: unit icons, portraits, minimap icons (`.tga` + `.ebm` atlas files). |
| `sound/*.pak` (7) | — | `.wav` + `.set` sound definition tables: `sound` (ui/human/common), `weapon`, `vehicle`, `detonation`, `talk` (voice lines, 12 470 wav), `mission`, `world` (ambience). |
| `music.pak`, `video.pak` | 113 / 53 | Music (`wav/mp3`), videos (`.avi`). |
| `texture/…` (14 paks, ~45 GB) | — | `.dds` textures only (`common/_vehicle.pak` is 27 GB). `texture/texture.pak` holds wound/decal `.mtl` and misc. |
| `shader.pak` | 5 795 | HLSL sources and compiled shaders. Not relevant for gameplay mods. |

Full per-pak file listings (path + size) are in `index/paks/`. Use them to find any asset or file without opening the game.

## File type cheat sheet

| Ext | Format | Meaning |
|---|---|---|
| `.set`, `.inc`, `.ext`, `.def`, `.dl`, `.reg`, `.pattern`, `.presets`, `.fsm`, `.mi`, `.info`, `.mdl`, `.mtl`, and extension-less files under `set/stuff`, `set/breed`… | **SDL text** (see doc 01) | Game data. `.inc` = include fragment, `.ext` = entity class extension, `.def` = entity definition, `.mi` = mission, `.dl` = difficulty level, `.reg` = registry. |
| `.grenade`, `.ammo`, `.weapon`, `.mine`, `.hand`, `.bzc` … | SDL text | Under `set/stuff/`, the **extension is the item's type tag**: file `f1.grenade` defines the inventory item named `"f1 grenade"`. |
| `.lua` | Lua 5.x | Multiplayer / Conquest **bot** scripts only (`script/multiplayer/`). |
| `.po` / `.pot` | gettext | Localization strings. |
| `.ply`, `.anm`, `.vol`, `.ebm`, `.net`, `.grs`, `.omask` | binary | mesh, animation, collision volume, bitmap atlas, map pathing network, grass map, object mask. |
| `.dds`, `.tga` | image | textures / UI art. |

## Units of measure (verified in game files)

- **Distances in SDL set files** (weapon range, throw range, vision): **metres**.
- **Distances in maps / mission scripts / LOD files**: engine units, **20 units = 1 m** (stated in `set/level_of_detail.inc`). Mission-script `{distance N}` and waypoint/zone coordinates use these units… except `see_actors {distance {meters N}}`, which is in metres.
- Speeds in chassis blocks: km/h. Times: seconds. Angles: degrees.

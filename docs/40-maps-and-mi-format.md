# 40 — Maps and mission files

## Where maps live

| VFS path | Pak | Content |
|---|---|---|
| `map/multi/<map>/` | `map/multi.pak` | 151 multiplayer maps (`1v1_*`, `2v2_*`, `3v3_*`, `4v4_*`), `0_frontlines`, and **34 Conquest maps `dcg_*`** |
| `map/multi/*.inc`, `pattern.info` | `map/multi.pak` | Shared mission script for each mode: **`dcg_script.inc`** (476 K, Conquest triggers), **`dcg_functions.inc`** (96 K), **`dcg_vars.inc`**; `bz_*` (battle zones), `am_*` (ammunition/domination), `ev_*` (evacuation/last stand) `_triggers.inc` / `_events.inc` / `_vars.inc` |
| `map/single/…` | `map/single.pak` | base campaign missions, tutorial |
| `map/…` in `dlc1/2/3/5.pak` | | DLC missions and maps (Talvisota, Scorched Earth, Liberation, Airborne, Finest Hour…) |

Conquest map list (`dcg_`): a_kalinin, a_runway, black_sea_coast, d_uran, d_vyazma, dubovka, f_barrikady, f_bridges_of_lysovo, f_bykovo, f_factory, f_lazurnyi, frozen_highlands, glushkovo, hills, hilltop, hungarian_swamps, narofominsk, niemen, olkhovatka, pinsk, radekhiv, radusha_airfield, raseiniai, rasputitsa, ruetzen, rzhev, shaforovo, shiryayevo, stalingrad_outskirts, velikiyeluki, wasteland (+ DLC maps such as dcg_dunkirk, dcg_bergen_radar, dcg_vlissingen_breach, dcg_westkapelle in the DLC paks). The pool actually used is `set/dynamic_campaign/map_points.set`.
Full list of every map and its mission files: `index/catalogs/maps.tsv`.

## Files in a map folder

| File | Meaning |
|---|---|
| `map` (no extension), `map.net`, `map.ply`, `map.grs`, `*.omask`, `*.dds`, minimap `png/dds` | binary terrain: heightmap/landscape, pathing network, terrain mesh, grass, object masks, textures |
| `.materials` | SDL list of terrain materials |
| `<gamemode>.mi` | the **mission**: entities + helpers + triggers for that game mode. Names: `campaign_capture_the_flag.mi` (Conquest), `battle_zones.mi`, `ammunition.mi`, `evacuation.mi`, `frontlines.mi`; single player `0.mi` / named. |
| `<gamemode>.info` | `{game {maxPlayers 8} {texMod camo|winter…} {mapSelection 1} {landscape wood}}` – lobby info, season texmod, Conquest map-selection group |
| `*.set`, `*.mod` (single/DLC) | mission-specific settings |

## `.mi` structure (SDL, written by the editor)

```
{mission
  {Entity "flag_point_campaign_1" 0x802f          ; entity name + hex id (MID in hex | 0x8000)
     {Position x y z} {xform zl 108.1}            ; engine units (20 = 1 m); rotation
     {Extender "map_point" {name f1} {zone {radius 0} {zoneId "fpc1"}} {phase 0} {order 1} {show All} {visor MapPoint} {allow {enableCapture} {enableRelease}}}
     {Player 0} {MID 48} {Tags "a" "b"} {Placer …} {Inventory …} {Brain …} {Link …}
  }
  {Human "" 0x800c  {Position …} {Player 0} {MID 8} {Cover {sector x y {type "squat_lie"} {wall x1 y1 x2 y2} {row 0} {link 0x1ca}}} {FsmState "squat"}}
  …
  {Helpers
     {event "dcg"} {event "flag1"} …               ; every event used by triggers must be declared here
     {zone "poly" {position x y z} {Name "fpc3"} {Point dx dy} …}   ; polygon zone, points relative to position
     {zone "circle" … {radius r}}
     {reinforcements {scoreTotal 0} {scoreCurrent 0}}
     {vars      (include "../dcg_vars.inc") }      ; {"name"} per variable (integers)
     {functions (include "../dcg_functions.inc") } ; {"fname" <actions…>} callable with the "call" action
     {triggers  {"local/trigger" …} (include "../dcg_script.inc") }
     {waypoints {"0" {position x y z} {radius 800} {commands <actions executed by units arriving>} {link …}} …}
  }
  {Players {count 17} {diplomacy <17×17 matrix, 1 = allied>}}
  {Environment …} {Fog 0} {EntityManager {Enabled}}
}
```

Facts verified on `dcg_hills/campaign_capture_the_flag.mi` (807 K, 36 001 lines; 753 `Entity`, 285 `Human` blocks):
- **`{Human "" …}` blocks with `{Cover {sector … {type "squat_lie" | "snipe_cover" | …}}}` are pre-authored cover points.** `actor_to_cover` can only use such authored covers; there is no dynamic cover generation.
- Conquest flags are entities `flag_point_campaign_N` with `{Extender "map_point" {name fN} {zone {zoneId "fpcN"}} {order N}}`; capture zones are polygon zones `fpc1…fpc5`; the whole playable area is zone `gamezone`; the built-in zone `global` covers everything.
- Player 0 = neutral/world; players 1–16 = lobby slots (in Conquest the human army and the bot). Diplomacy matrix decides enemies.
- Spawn areas are entities/waypoints tagged `spawn_a`, `a1…a4`, `b1…b4`.
- Entity kinds at top level: `Entity` (anything), `Human` (soldier or cover dummy), `Link` (towing/boarding links). Sub-blocks: `Position`, `xform`, `Player`, `MID`, `Tags`, `Inventory {box {item …}}`, `Brain`, `Placer`, `Extender`, `Constrain`, `Volume`, `Able`, `FsmState`, `NameId`, `TexMod`, `Health`, `Veterancy`, `Impregnability`, `Score`, `Skin`.

## How Conquest maps use the shared script
Each `dcg_*/campaign_capture_the_flag.mi` has its own entities, zones, waypoints and a few local triggers (environment selection per season), then textually includes the three shared files. Therefore **one edit to `map/multi/dcg_script.inc` changes behaviour on every Conquest map**, while adding zones/waypoints requires patching every map's `.mi`.

Shared variables (`dcg_vars.inc`): `ai_air_on arrows arty1..5_rnd attacker_retreat_requested bot_army bot_difficulty bot_retreat_active bots_spawnside dcg_on def_team defender_retreat_requested display enemyid flags flag1..flag5 gameover_command_called gameover_request_player_loss gameover_request_player_win garrison_end garrison_ready gun1..5_tele id_1st_enemy id_1st_player id_defenderbot inf1..5_tele music_hero music_intense music_rnd player_spawn_name prep_inform user_is_defender user_nation user_team tank1..5_tele tier2 winner_decided`. Lua bots write several of them (doc 21).

Shared triggers (`dcg_script.inc`, 81 triggers): `parachute`, `music/*`, `random_cmp_def*`, `cmp_def_*` (pre-placed defender composition), `balance_cmp_def`, `sandbag_mg_cmp_def`, `dcg/init`, `dcg/nation_init`, `dcg/enemyai_teamid`, `dcg/player_nation`, `dcg/players_units`, `dcg/def_team`, `dcg/ai_air_*` + `dcg/ai_airstrike*`, `dcg/warning_air`, `dcg/warning_mines`, `minimap/1..4`, `minimap/arrows`, **AI helpers** `ai/ai_untow`, `ai/bail_portables`, `ai/ai_unhold`, `ai/tank_alt_fight`, `ai/recrew_portables`, `ai/recrew_tank`, **`ai/ai_flag_smoke`** (bots throw smoke toward the player's units near a flag), `ai/chance_ai_pursue`, `ai/ai_tnt_hedgehogs`, `ai/ai_tnt_do`, Lua bridges `lua/bot_tags`, `lua/clean`, `lua/alert_clear`, `lua/at_flag_ignore`, `lua/in_transit_act`, `lua/ignore_incheck`, `clean-saved-tags`, `dcg/user_error`, `dcg/def/show|display_a|display_b`, `dcg2/init`, `dcg2/botdefend/*` (setup, start2flags, start3flags, default_spawns, cartank_to_set, garrison_tagging/ready/to_cover), `dcg2/userdefend/prep_end`, `dcg2/victory/*`.
Tags the stock script uses on units: `_user` (player-owned), `_animal`, `smk_`, `ai_smoke`, `smk_target`, `_lua_mi`, `repairing`, `flag`, `_mi_temp1`.

## Modding maps
- Override any map file at the same path: `mods/<Mod>/resource/map/multi/<map>/<mode>.mi`. Verified working for `.mi`, `dcg_script.inc`, `dcg_vars.inc`.
- Programmatic patching pattern (used by SquadAI): read the original from `map/multi.pak`, insert zones before `{reinforcements`, events after `{Helpers`, append variables to `dcg_vars.inc` and triggers to `dcg_script.inc`, check brace balance, write to the mod.
- New maps need the editor (`call_to_arms_ed.exe`); `mods/template/resource/map/multi/Conquest_Template/` contains `dcg_new_template_additions.txt` and `dcg_new_waypoints_template.inc` for making new Conquest maps.

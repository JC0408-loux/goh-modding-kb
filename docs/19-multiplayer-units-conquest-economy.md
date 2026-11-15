# 19 — Multiplayer / Conquest: game modes, unit rosters, prices, campaign economy

Files: `set/multiplayer/` (103 files), `set/dynamic_campaign.set` (legacy copy of the values), `set/dynamic_campaign/` (the live Conquest economy), Lua bots in `script/multiplayer/` (doc 21).
"Conquest" = dynamic campaign = internal game mode **`campaign_capture_the_flag`** (abbrev. **dcg**). Maps: `map/multi/dcg_*` (doc 40).

## `set/multiplayer/` layout

| Path | Content |
|---|---|
| `armies/<ger|rus|usa|eng|fin>.set` | `{army {id N} {title "mp/army/ger"} {icon …}}` |
| `games/<mode>.set` | Game mode definitions: `campaign_capture_the_flag` (Conquest), `frontlines`, `battle_zones`, `ammunition`, `evacuation`, `cooperative`; `gamemode.template` documents every field. |
| `games/presets/*.inc` | Lobby presets (`preset_early/mid/late`, `frontlines_*`, `laststand_*`, `presets_battlezones`) built from macros in `global_parameters/` (`budget.inc`, `unitlimits.inc`, `bots_generic.inc`, per-mode attacker/defender budgets, timers). |
| `units/common.set` | includes `roster_early/mid/late.set` (regular MP). `units/campaign_capture_the_flag.set` → `roster_conquest.set`. |
| `units/<era>/inf_<nation>.set`, `units_<nation>.set`, `units/settings.set`, `settings_inf.set` | Regular MP rosters per era. |
| `units/conquest/…` | Conquest rosters (same structure, own `settings.set` macros). |
| `units/unit_roster_readme.md` | Developer notes for the **Lua bot roster tags** (base/class/roles/posture/effects/grade/availability) – see doc 21. |
| `preload` | list of entities/sounds to preload in MP. |
| `training_preset.set` | tutorial lobby settings. |

## Game mode file (`games/campaign_capture_the_flag.set`)
- `{game {order -1} {parameters "points_table_player=…;points_table_ai=…;flag_capture_time=75;flag_release_time=25;flag_capture_factor=0…"} {settings …} {teamSettings …}}`.
- Settings: `difficulty multiplayer`, `scoreFinal 1000`, `preparationTime 1200` (s before the bot attacks when the player defends), `impregnableTimeout 10` (spawn protection), `friendlyFire 1`, `enableBots 1`, `randomSpawnPoints 1`, `floraRespawn 0`.
- Points tables: fraction of flags held / points per second; comment table maps rate → time to 1000 points (0.277 = 60 min, 0.555 = 30 min).
- `bot_state` macro: unitset `"conquest"`, budget with `%mpStart/%mpFinish`, buy-menu buttons `inf1 inf2 empl vehicles tanks`.
- Other modes use `{parameters}` keys such as `flag_time`, `score_flag`, `teamsize_cp_factor` (frontlines).
- Mode-conditional SDL anywhere in the game: `(mod "gameclass:campaign_capture_the_flag" …)`.

Global lobby parameters: unit limits string `officer=2;flamer=3;sniper=5;squad_1=5;…;limit10=10` (group name = max alive), budget `growTime 2400` with a 20-step `growTable`, payback table by CP, bot handicaps per difficulty (`easy: cp 0.80, mpStart 1.10, mpFinish 0.8, payback 0.8, unitScore 1.2`; `normal: 0.90/1.10/0.90/0.90`).

## Unit definitions

Two layers:

1. **Soldier price list** `inf_<nation>.set`: one line per breed
   `{"mp/ger/mid/officer" ("inf_officer" side(ger) cost(60.0))}`. The macro (from `settings_inf.set`) sets `{basic} {breed} {cost}` plus `tags`, **`cp`** (command points), **`cw`** (flag capture weight), `score_factor`. Classes: `inf_tankman` (cp 1, cw 0.5), `inf_medic` (cp 2), `inf_officer` (cp 2, **cw 20**), `inf_sniper`, `inf_tier0 … inf_tier4`, `inf_tier2_lite`.
   Rule-of-thumb prices are in comments at the top of each file and in `units/prices.txt` (k98 8, mp40 10, g43 13, stg44 20, mg34/42 belt 40, flamer 50–60, engineer 50, sniper 150…).
2. **Purchasable units** `units_<nation>.set`: squads and vehicles.
   - Infantry squad: `("squad_with3types_conquest" side(ger) period(mid) min_stage(1) max_stage(5) name(squad_sicherung_con) c1(nco:1) c2(nco_asst:1) c3(rifleman_1:7))` → creates unit `"squad_sicherung_con(ger)"` with `{content "mp/ger/mid/nco mp/ger/mid/nco_asst mp/ger/mid/rifleman_1 ×7"}`, cost 0 + `squad_cost_factor 1` (= sum of soldier prices), `{button "inf1"}`. Macros exist for 1–10 soldier types.
   - Vehicle/gun: `{"75mm_pak40" ("vehicle" side(ger) period(mid) min_stage(5) max_stage(99) cw(1) cp(21) crew(artilleryman:4)) {cost 480}}`; `vehicle2/3/4` for mixed crews; `squad_vehicleN` = squad delivered in a transport (`vehicle(blitz3_6)`); `emplacement`; `supply_ap` / `supply_fp` add ammo/fuel costs.
   - Fields (documented at top of `settings.set`): `cost` (MP), `cp`, `cw`, `score_factor`/`sc()` (score for killing it), `charge {delay} {interval}` / `cd()` `ci()` (spawn countdown, re-buy cooldown), `g()` group for shared limits/cooldowns, `b()`/`button` (`inf1` squads, `inf2` singles, `empl`, `vehicles`, `tanks`, `doctrine`), `level`, `research_stage` / `research_stage_max` (Conquest tech stage window in which **bots** may buy it), `squad_cost_factor`, `round_multiple 5.0`, `tags` (`conquest conquestonly <side> <period> …` plus user-filter tags `artillery heavyart cannon light medium heavy infantry supply`).
   - `{content "<vehicle or *> ( crew breeds )"}`: `*` = the entity named like the unit.
   - Examples (ger, Conquest): Pak 40 480 MP / 21 CP; Tiger I E 1280 MP / 45 CP / cw 8; Opel Blitz 20 MP / 2 CP.

Catalogs: `index/catalogs/conquest_units.tsv`, `index/catalogs/mp_units.tsv`.

## Conquest economy (`set/dynamic_campaign/`)

Player-chosen at campaign start: **resources** (`resources_low/standard/high/very_high.set`) × **duration** (`duration_short/normal/long/very_long/unlimited.set`). `values.set` documents every key. `map_points.set` lists the map pool per region. `unit_research_<nation>.set` = the research tree.

`resources_standard.set` (key values):
- CP: `GlobalMaxCP 550`, `StageCP 60 80 100 120 140` (five reinforcement stages), `SpecialCP 50` (air/artillery tab), `EmplacementCP 50`; in-battle budget `Start "0:500"`, `PointsPerSecond 0.25`, `Limit 500`.
- Resources: **MP** start 900, win gain `1:200 4:250 6:300 8:350 10:400 12:600 14:800` (gamesPlayed:gain), lose 100; **SP** (support points) start 3, +1 per win; **AP** (ammo points) start 1000; **RP** (research) start 6, +3 win / +2 loss. `MapRewards` per battle type (`Airfield, Ammodepot, Bonus, Factory, Research`).
- `PaybackFactor 0.4` (MP refunded for losses), `SellFactor 0.6`, `ScavengedVehicleSellFactor 0.6`.
- Bots: `StartMP 1.00 … attackerMultiplier 1.00`, CP `Base "0:500"`, defence levels 1–3 (`DefenseBudgetPlayer 0.01/0.025/0.05`, unlocked at 0/4/8 games), `RiskFactor Low/Standard/High` → `BotVeterancy 0/1/2`, `Rewards 1.0/1.25/1.5`.
- `ResupplyCost`: humans `NewItem 1 AP`, `Weight 1 AP` per kg, `Mechanic 0.25 AP`; vehicles fuel 0.25 AP/l, resupply 0.15 AP, broken components body 40 % MP, turret/engine 20 %, track 10 %.

`duration_normal.set`: `FlagCount "2:5 … 3:5 …"` per game number (active flags : flags on map), bot `ResearchStages "0:1 1:1 2:2 … 27:15"` (gamesPlayed:stage), `MapSelection`, `MapBorder`.

Research tree (`unit_research_ger.set`): `{"unit_name" requires "prereq1 prereq2" costs N position X Y}`; tech nodes `{tech "reinforcement_stage_2…5" …}`, `{tech "defense_level_1…3"}`; off-map support nodes (`conquest_bf109`, `105mm_lefh18_artillery_barrage`, `80mm_sgrw34_mortar_barrage`, smoke barrage…).

## Modding recipes
- **Change a unit's price / CP / squad composition**: copy the `units_<nation>.set` or `inf_<nation>.set` into the mod and edit the line.
- **Add a new Conquest squad**: add the breed files (doc 13), add a soldier price line per new breed, add a `squad_withNtypes_conquest` line, add a research-tree node, and (for the bot to buy it) a roster entry in `script/multiplayer/units/<nation>/conquest.<nation>.lua` (doc 21). Unit display names/icons need localization keys and interface icons (doc 50).
- **More CP / money**: `resources_*.set` (`StageCP`, `GlobalMaxCP`, `Budget`, `StartVal`).
- **Flag capture speed**: `flag_capture_time` / `flag_release_time` in the game-mode `{parameters}`; per-unit weight `cw`.

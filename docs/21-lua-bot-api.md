# 21 — Lua: bot AI and the complete `BotApi` (`script/multiplayer/`)

Lua exists **only** for the computer opponent ("bot") in multiplayer modes and Conquest. One Lua state per bot player. Lua can buy units, give each *squad* a high-level order, read flags/squads, query army composition and exchange integer variables with the mission script. It can **not** address individual soldiers, inventories, positions, or the human player's units' orders.
Console switch seen in exe: `dev_enableBotAi`. `print()` output goes to the game console/log.

## Files (43 Lua files, 11 481 lines)

| File | Role |
|---|---|
| `bot.main.lua` | Entry point. Maps `BotApi.Instance.gameMode` → script: `campaign_capture_the_flag`→`modes/conquest`, `battle_zones`/`ammunition`→`modes/battlezones`, `evacuation`→`modes/laststand`, `frontlines`→`modes/frontlines`; `require("resource/script/multiplayer/modes/<x>")`, then calls global `initialize()` if defined. |
| `modes/utility.lua` | Shared: purchase iterator `PIter`, weighted random `GetRandomItem(items, getRate)`, flag helpers (`GetFlagOwner`, `CalculateFlagStatistics`, `getDefaultFlagPriority`, `PrepareFlags`), spawn loop (`TrySpawnUnit`, `GetNextUnitToSpawn`, `UpdateUnitToSpawn`, cooldown timers), `OnGameStartUtility(suffix)` (loads `units/<army>/<suffix>.<army>.lua`, seeds RNG), `SetSquadOrder(order, squad, delayMs)` (repeats an order every `delay`), `OnGameStop`. Globals: `spawnPoint`, `spawnSide` ("a"/"b"), `team`, `enemyTeam`, `teamSize`, `printDebug`. |
| `modes/conquest.lua` | Conquest director: requires the modules below and subscribes `OnGameStart / OnGameQuant / OnGameSpawn / OnWaypoint / OnPrepTimeOver / WinnerDecided`. |
| `modes/conquest/runtime_config.lua` | **All tuning tables** `ConquestConfig.*`: `StartSpawnTime`, `SpawnCooldownTime`, `UnitSpawnWaitTime`, `OrderRotationPeriod`, `AttackerWaves`, `AttackerWavePatterns`, `AttackerDynamicWaveOff`, `CompletedPurchaseIdleTime`, `DefenderOpening`, `DefenderCounterattack`, `PurchasePressure`, `PurchaseForces`, `PurchaseProfiles`, `PurchaseScoring`, `CombatPressureWeights`, `AssaultWeights`, `PlayerDefenseWeights`, `AttackerFailure`. |
| `modes/conquest/runtime_state.lua`, `runtime_context.lua` | mutable state `ConquestState` (e.g. `botDefender`, `garrisonSquads`); `ConquestContext.SetBotRole()`, `SetVarsInMissionScript()`. |
| `purchase*.lua` | what to buy: `purchase_profiles` (force type rolls: infantry / armoured / probe lanes and budgets), `purchase_scoring` (classifies roster entries by `base/class/roles/posture/effects/grade/availability`), `purchase_pressure` (scales purchase count with risk, difficulty, player CP), `purchase` (`GetUnitToSpawn`, garrison spawn points). |
| `waves.lua`, `attacker_pressure.lua`, `attacker_wave_off.lua`, `attacker_failure.lua`, `defender_counterattack.lua`, `battle_result.lua` | attack waves, cooldowns, when the attacker gives up (`BotApi.Commands:GameOver(winner)`), counter-attacks on lost flags. |
| `scene.lua`, `scene_memory.lua`, `combat_pressure.lua` | battlefield composition snapshots via `QueryScene`. |
| `orders.lua`, `orders_flags.lua` | squad orders and flag target choice. |
| `modes/battlezones.lua`, `frontlines.lua`, `laststand.lua` | bots for the other modes. |
| `units/<nation>/<conquest|early|mid|late>.<nation>.lua` | **Bot purchase rosters**: `Purchases["conquest.ger"] = { {Repeat = 0, Units = { {availability="1.3", base={"Infantry","Squad"}, class={}, grade="Grade1", posture={"Defensive"}, roles={"Line"}, effects={}, mobility={"Motorized"}, unit="squad_osttruppen_con(ger)"}, … }} }`. `unit` must be a unit name from `set/multiplayer/units/**` (doc 19). |
| `scene_query_readme.md`, `units/unit_roster_readme.md` | developer docs (summarised below). |

## Complete BotApi (names taken from the exe's Lua binding table)

`BotApi.Instance` (read-only): `hostId`, `playerId`, `team`, `enemyTeam`, `army` ("ger", "rus", "fin", "usa", "eng"), `difficulty` ("easy", "normal", "hard", "heroic"), `spawnPointName` (e.g. "a1"), `ownTeamSize`, `gameMode`, `unitMode`. Engine also binds `IsMultiplayer`, `IsCooperative`, `TeamSize`, `HumansInTeam`, `Relation`.

`BotApi.Commands`:
- `:CaptureFlag(squadId, flagNameOrWaypoint)` – go there and attack/capture (also used as "move to waypoint").
- `:SeekAndDestroy(squadId)`
- `:Spawn(unitName, maxSquadSize)` → bool, `:SpawnAt(unitName, maxSquadSize, spawnPointIndex)`
- `:CanSpawn()`, `:IsUnitAvailable(unitName)`, `:TimeToSpawnUnit(unitName)` (ms), `:Income(playerId)`
- `:GameOver(winner)`, `:SayChat(text)` (bound, unused by stock scripts)

`BotApi.Events`: `:Subscribe(event, fn)`, `:Unsubscribe`, `:SetQuantTimer(fn, ms)` → handle, `:KillQuantTimer(h)`, `:SetTimer`, `:KillTimer`.
Event ids: `Init`, `Done`, `GameStart`, `PrepTimeOver`, `WinnerDecided` (args.winner), `GameEnd`, `Quant` (regular tick), `NonQuant`, `GameSpawn` (args.squadId – a bot squad spawned), `Waypoint` (args.squadId reached its waypoint).

`BotApi.Scene`:
- `.Flags` – list of `{name, occupant (team id or neutral), owner, phase, lane, order}`
- `.Waypoints` – list of waypoint names usable with `CaptureFlag`; `.Squads` – list of this bot's squad ids; `.Vars`
- `:GetVar(name)` / `:SetVar(name, int)` – **shared integer variables with the mission script** (mission side reads them with `cmp_i` conditions on `"name$"`-style vars, see doc 41)
- `:IsSquadExists(squadId)`, `:IsSquadTagged(squadId, "tag")` – tags are set by mission script `tag_add` on the squad's entities
- `:QueryScene(propList, intervalSeconds)` → `{ {playerId, {count1, count2, …}}, … }` counts of living entities per player having each prop.

`BotApi.Conquest`: `Attacking` (bot is attacker), `DefenderBotId`, `FirstPlayerId`, `FirstEnemyId`, `SwappedSides`, `Risk`, `RiskBotResources`, `RiskBotVeterancy`, `LootingPhase`, `OperationDay`, `MapRewards`, `ArmyResources`, `ArmyScore`, `ArmyCP`, `ArmyCPLimit`, `ArmySquads`, `PlayerSpawnPoint`.

## Lua ↔ mission script contract (Conquest)

Variables the bot sets at game start (`runtime_context.lua`): `user_is_defender` (1 if the human defends), `bot_army` (rus 1, ger 2, fin 3, usa 4, eng 5), `bot_difficulty` (easy 1 … heroic 4), `bots_spawnside` (a 1, b 2), `player_spawn_name` (a1..a4 → 1..4, b1..b4 → 5..8), `enemyid`, `id_1st_enemy`, `id_defenderbot`, `id_1st_player`. Later: `prep_inform` = 1 when preparation time ends, plus winner/retreat/garrison flags (`battle_result.lua`, `waves.lua`).
Squad tags the bot respects (`orders.lua`): `_lua_mi` (squad is being driven by the mission script → Lua leaves it alone), `repairing`, `_lua_alert` (→ `SeekAndDestroy`), `_lua_ignore` (random seek or nothing).

## Scene-query props (`scene_query_readme.md`)
One `sq_*` prop per entity `.def`, used by `QueryScene`: infantry by breed `{tags}` (`soldier`, `crew`, `soldier_pzscheck`, `soldier_pzfaust`, `soldier_atr`, `soldier_atr_grenade`, `soldier_bazooka`); `sq_mg`, `sq_autocannon`, `sq_at_light`, `sq_at_gun`, `sq_flame`, `sq_he_medium`, `sq_he_large`, `sq_engineer`, `sq_ammo_supply`, `sq_armor_light|medium|heavy|super_heavy`. Derived totals in `scene.lua`: `Infantry`, `ATInfantry`, `Armor`, `HE`, `DirectFireThreat`…

## Roster tag schema (`unit_roster_readme.md`)
`availability` (string weight "0.9"–"1.6", higher = rarer; replaces old `priority`), `base` (`Squad|Single` + `Infantry`, `Cannon`, `Vehicle`, `Tank`, `SPG`), `class` (`Light|Medium|Heavy`), `roles` (`Line Assault Recon AntiTank MG Mortar InfantryGun FieldGun Artillery AirDefense Breakthrough Transport Unarmed Supply`), `posture` (`Flexible Offensive Defensive`), `effects` (`VsInfantry VsVehicle VsArmor` – only when unusually good), `mobility` (`Motorized Mechanized`), `identity` (`Guards NKVD Partisan`…), `grade` (`Grade1`–`Grade4`, quality within its own pool). Classifier buckets: InfantryLine, Assault, Recon, InfantryAT, MachineGun, DirectFire, AntiArmor, Armor, IndirectFire, AirDefense.

## How to mod Lua (verified by the SquadAI mod)
- Override path: `mods/<Mod>/resource/script/multiplayer/...` (same relative path replaces the stock file).
- Safest pattern: read the stock file from `gamelogic.pak`, append code at the end (e.g. a second `Quant` subscriber that publishes flag ownership via `SetVar`), write to the mod. `BotApi.Events:Subscribe` accepts several handlers per event.
- To make the bot buy a new unit: add a roster row in `units/<nation>/conquest.<nation>.lua`.
- To change wave pacing/aggression: edit `runtime_config.lua` tables.
- Anything per-soldier must be done in the mission script; use `SetVar` to pass decisions down and squad tags (`_lua_mi`) to stop Lua from re-ordering squads.

# 60 — Engine vocabulary from `call_to_arms.exe` (v1.067)

The exe's string table was dumped and filtered. It tells which keywords the engine actually understands, which is the fastest way to check whether a field name is real before using it in a mod.

- `index/catalogs/exe_identifiers.txt` — 6 964 lower-case identifiers / path-like tokens found in the exe (file keywords, state names, command names, sound/interface keys). **If a keyword is not in this list, the engine almost certainly does not know it.** (Presence does not prove the keyword is valid in a particular block.)
- `index/catalogs/exe_console_vars.txt` — 554 console variables (`g_*` gameplay, `v_*` debug visualisation, `dbg_*`, `r_*` render, `mp_*`, `dev_*`).

## Confirmed keyword sets (each taken from one engine module's string block)

| Area | Module | Keywords |
|---|---|---|
| Ammo selection | `eTargetSelectAmmo` | file `/set/target/ammo.set`, root `select_ammo`, target states `in_cover`, `in_bush`; flags `enable_for_ai`, `enable_for_user`, `enable_for_human_user`, `check_grenade`, `ready_for_shot`, `charging` (+ `ground`, `volume`, `disable` used in data) |
| Target selection | `eTargetSelector`, `eTargetSelectTerm` | file `/set/target/select.set`; `unit`, `class`, `threating`, `invisible`, `out_of_range`, `in_ik_range`, `in_range`, `time_to_aim`, `ignore`, `sort`, `select`, `attacking`, `weapon`, `distance` |
| Human brain | `eActorBrainOrder`, `eHumanBrain` | consts `bomb/detect_explosives`, `bomb/detect_grenades`, `bomb/danger_zone`, `fight/distance`, `weapon/change_time`; vehicle `crush/min_danger_zone_time`, `crush/min_danger_zone_length`; fire modes `fire/back`, `fire/free`, `fire/hold`; `squad/control`; properties `advance_ratio`, `retreat_ratio`, `no_advance`, `no_retreat`, `auto_medic`, `motion_required`, `officer`, `kamikaze` |
| Human behaviour states (internal, not configurable) | brain | `start_cover_battle`, `enemy_detected`, `enemy_unseen`, `hide_check`, `move_open`, `cover_horizontal`, `cover_vertical`, `board_cannon`, `stop_advance`, `stop_detour`, `stop_fight`, `move_like_commander`, `move_follow`, `follow_commander`, `reload_if_low`, `face_enemy`, `aim_target`, `hand_fight`, `find_enemy`, `change_cover`, `to_cover`, `battle_generic`, `wait_attack`, `want_attack`, `detour`, `rush_ahead`, `rush_back`, `update_cover`, `injured_to_cover`, `injured_crawl`, `restore_cover`, `restore_position`, `restore_order`, `avoid_obstacle`, `avoid_burn`, `avoid_crush`, `avoid_grenade` (`eAvoidGrenade::Hide`, `::ThrowGrenadeBack`), `retreat_out_of_world`, `cover_expired`, `take_new_weapon_from_ground`, `mount_weapon`, `fix_inventory`, `lookout`, `afraid` |
| Weapons | `eWeaponShooter*` | root kinds `weapon_bullet`, `weapon_flame`, `weapon_throwing`, `weapon_bombing`, `weapon_launcher`; item named `"thrower hand"`; throwing events `onThrow`, `onThrowActivate` |
| Difficulty | `eSceneDifficulty` | `translate_damage`, `burst`, `firing_timeout`, `grenade_timeout`, `health_increase`, `vehicle_health`, `vehicle_burst`, `recoil_zoom`, `vehicle_recoil`, `mounted_mgun`, `cover_mgun_accuracy`, `cover_mgun_burst`, `cover_mgun_delay`, `ai_damage`, `cover_damage` … |
| Selector states | scene | `swimming`, `lying`, `standing`, `squatting`, `in_cover` (+ `cover_type`), `idle_low_health`, `hold_strap` |
| `actor_fire` | scene commands | `burst_mode` (`smart`? `once`, `short`, `long`), `only_weapon`, `place`, `cheating`, `mgun` |
| Breed | `eHumanBreed` | `behaviour`, `hero`, `no_inventory`, `portrait`, `field_icon`, `icon`, `icon_priority` |
| UI actions | interface | `actions/attack`, `actions/attack_ground`, `actions/attack_melee`, `actions/throw_ap_grenade`, `actions/throw_at_grenade`, `actions/throw_sk_grenade`, `actions/bazooka_shot`, `actions/heal`, `actions/repair`, `actions/rotate`, `actions/drop`, `actions/examine`, `actions/emit` |
| Entity-script actions | `eAction_*` | full list in doc 17 |
| Lua binding | bot API | full list in doc 21 |

## Engine modules that exist (names of `.cpp` files, 540 total)
AI-relevant: `eActorBrain`, `eActorBrainOrder`, `eActorBrainState`, `eActorCover`, `eCoverBase`, `eCoverCache`, `eActorSensor`, `eActorSensorDetect`, `eActorVision`, `eActorVisor`, `eActorUnmasking`, `eActorSquad`, `eActorSquadFormation`, `eActorFSM`, `eActorWeaponry`, `eActorVitality`, `eActorTalkScanner`, `eHuman`, `eHumanBrain`, `eHumanBreed`, `eHumanAbilities`, `eHumanFight`, `eHumanFsm{Lie,Look,Squat,Split}`, `eOrder`, `eOrderComplex`, `eOrderMovement`, `eOrderItem`, `eOrderFortify`, `eOrderBoard`, `eOrderEmit`, `eOrderAttackAir`, `eTarget`, `eTargetSelector`, `eTargetSelectTerm`, `eTargetSelectAmmo`, `eWeapon`, `eWeaponAimer`, `eWeaponAmmo`, `eWeaponDamageCurve`, `eWeaponShooter{Bullet,Throwing,Bomb}`, `eScene`, `eSceneApi`, `eSceneCommands`, `eSceneDifficulty`, `eSceneSignal`, `eSceneEnvironment*`.

## Console variables of interest (not verified in game)
- AI debug views: `dbg_ai`, `v_aiAccess`, `v_aiAttackRate`, `v_aiAttackers`, `v_aiMorale`, `v_aiRecon`, `v_aiRetreat`, `v_aiSearchPoints`, `v_squad`, `v_squadNames`, `v_targetClass`, `v_targetSelector`, `v_aimTarget`, `v_aimPoint`, `v_aimTraces`.
- Grenades: `v_aimGrenade`, `v_grenadeMap`, `v_visualizeGrenadeTrace`, `v_throwTrajectories`.
- Cover: `v_coverCache`, `v_coverRanges`, `v_coverScores`, `v_coverWall`, `g_coverGridSize`, `g_coverTerrainEnemy`, `g_coverTerrainReject` – the engine keeps a cover cache/grid and scores covers, including terrain cover (`terrain_lie` type). How much of this works without authored cover points is unverified.
- Targeting: `g_targetingRange`, `g_targetingRangeAttack`, `g_autoLockTarget`, `g_newTargetPrediction`.
- Bots/Lua: `dev_enableBotAi`, `dev_luaPrintTarget`.
- Misc gameplay: `g_fogHumanUnfogRadius`, `g_damageSpeed`, `g_entityManagerMin/MaxWaitTime`, `g_maxRecruitCount`, `v_showControlledUnits`.
The console opens with `` ` `` in the editor (per the editor manual); availability in the retail game is unverified.

## Game version markers
`1.067` string in the exe; mod.info fields `MinGameVersion` / `MaxGameVersion`; build path `D:\BUILDS\PROJECT_2\goh\GEM\source_work\`.

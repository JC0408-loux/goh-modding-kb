# 10 — `set/` master index (every file and folder in `gamelogic.pak/set`)

Use this page to find *which file controls what*. Deeper pages: 11 (AI), 12 (weapons/items), 13 (breeds), 15 (vision), 17 (entity scripts), 19 (MP/Conquest).

## Root files

| File | Root block | What it controls |
|---|---|---|
| `ballistics.set` | `{ballistics {curve "name" {rangeFraction dmgMultiplier}…}}` | Human-damage falloff curves: `bullet`, `bullet_sniper`, `autorifle`, `assaultrifle`, `bullet_mg`, `bullet_hmg`, `bullet_smg`, `bullet_pistol`, `shotgun`, `gun_autocannon`, `gun_std`. Referenced by weapon `{curve}`. |
| `blast.inc` | macros | Explosion strength formulae `he_level_1…8`, `he_level_2_offmap`, `rocket_level_2…7`, `wp`, `smoke_blast` (args `weight`, `filler`, `cal`). |
| `damage.set` | `{damage}` | `blast_to_health_scale` (blast energy → health fraction: 0.2→0.08, 0.5→0.15, 1→0.2, 2→0.25, 3→0.3, 10→0.5, 100→0.7; result ×125 × difficulty `translate_damage`), `energy_per_blastwave 5` (blast vs armour durability), `energy_per_health 0.025`, `brinell_hardness_multiplier`. |
| `component.set` | `{components {category "name" {hp N}{hp_broken N}}}` | Vehicle component HP: `tank_light/medium/heavy` 250/325/400, `turret_*` 150/200/250, `engine_*` 125/200/250, `gun_*` 150/200/225, `track_*` 100/120/200, `body_car` 150, `engine_car` 125, `wheel` 100, `cannon_light/medium` 150/200, airborne/train/marine parts. `armor_damage_modifier 0.1`. |
| `damage_report.set` | | Which "component damaged" message appears for tanks/armoured cars. |
| `material.set` | `{materials {"steel" …}}` | Per-material ricochet chance by angle, friction, `steelEquivalent`, bullet-hole decals by calibre. |
| `colliders.set` | `{Colliders}` | Physics collision groups (`human`, `grenade`, `vehicle`, `tank.heavy`, `particle`…, 32-id limit) and who collides with whom. |
| `PATHER.SET` | `{Pathers {Profile "human" …}}` | Pathfinding profiles: terrain speed factors (`ground 1`, `forest 0.75`, `slope 0.5`, `swamp 0.65`, `shallow_water 0.6`, `water 0.4`, `no_pass_human 0`), max slope table, radius; profiles for human, animal, horse, each vehicle size. |
| `entitymanager.set` | `{entitymanager {group …}}` | Clean-up limits: corpses (MP 50 / SP 200), wrecks (30/60), debris, dropped items (100/200), mines 9999, shell holes. `{remove dissolve|instant}`. |
| `squads.set`, `formation.set` | | Squad member spacing; legacy formation template. |
| `detect.set`, `unmasking.set` | | Reveal time after firing; stealth disguise profiles (doc 11). |
| `small_firearms_accuracy.inc` | macros | `velocity` (×0.70), `fire rate`, `reload time`, `human health`, `armor health`, accuracy macros per class (`accuracy_rifle` … `accuracy_hmg`) and spread curves (`rifle_range`, `smg_range`, `mg_range`…); recoil/sway macros. |
| `level_of_detail*.set` + `.inc` | `{levelofdetail}` | Draw distances per `lodclass` for RTS / direct control / zoom / cut-scenes. **20 units = 1 m.** Grass distance. |
| `tp_control.set` + `third_person/*.inc` | `{third_person_control}` | Direct-control camera, zoom levels, sights per vehicle (`{"tiger1e" inherit "vehicle …"}`) and for humans (`third_person/human.inc` `"default"`). |
| `interface.set` | `{interface}` | HUD details: selection colours, inventory cell size, aim cursors, vehicle/crew/squad/weapon view panels, direct-control range & penetration indicators, hit marker. |
| `talk.set` + `talk/` | `{talks}` | Voice line system. Engine events → phrase folders: `ally die`, `explosion`, `kill_enemy`, `i am rambo`, `throwing_grenade`, `attack`, `executing_order`, `selection`, `aimed_shot`, `bazooka_shot`, `bullet missed`, `ill_take_it/ammo/grenades`, `cover`, `wounded`, `bleeding_out`, `retreat`, `in_battle`, `idle`, `alert_tank/at_gun/mgun/airborne`, `repair begin`, tank/cannon equivalents. Condition talks in `talk/<human|tank|cannon>/*.set` (`{immediate} {priority} {timeout t dev} {condition {in_action} | {health_level 0.25 {enemy_ratio 2}} | {seen enemy tank …}}`). Voices per language (`rus 1–8`, `ger 1–8`, `usa`, `eng`, `fin`…). |
| `registry.reg` + `registry/` | `{registry}` | See below. |
| `dynamic_campaign.set` + `dynamic_campaign/` | | Conquest economy (doc 19). |
| `textures.set`, `grass.set` + `grass/`, `library.set`, `market.set`, `fxmanager.set`, `emoticons.set`, `enumerator.set`, `benchmark.set`, `tips.set` + `tip/`, `tutorials.set` | | Editor texture presets; grass patterns per region; unit-library scene lights; (legacy) market; fx count/time limits (tracks 1000 / 30 s); chat emoticons; loading tips; tutorial videos. |

## Folders

| Folder | Files | Purpose |
|---|---|---|
| `ability/` | 20 | Skill level tables (doc 13). |
| `blow/` | 13 | Melee attacks: `{blow {tags "bayonet" "basic"} {distance far} {self {enable_items "rifle_stab_melee"} {animation …}} {opponent {orientation front|back} {movement stand squat} {damage 300} {knock_down_chance} {knock_down_time}}}`. Bayonet 300 front / 500 back; also butt, fists, knife, sword, leg (vs lying). |
| `breed/` | 5 127 | Soldier templates (doc 13). |
| `curves/tonemapping/*.bzc` | 25 | Tone-mapping curves referenced by environments. |
| `difficulty/` | 7 | Difficulty levels (doc 11). |
| `dynamic_campaign/` | 16 | Conquest resources/duration/research/map pool (doc 19). |
| `environment/` | 609 | Weather/lighting presets `{environment {light …} {wind} {haze} {sky} {sea_settings} {thunder} {sound} {dof} {glow}…}`. Subfolders: `dynamic_campaign/<season or map>/<clear|cloudy|…>/<morning|midday|evening>_N.set` (Conquest picks from these), `goh/multi`, `goh/single`, `goh/west`. Haze `start/end` in engine units. Mission script action `environment` switches presets. |
| `grass/` | 3 | Grass model sets per theatre. |
| `interaction_entity/` | 52 | Entity event scripts (doc 17). |
| `interaction_terrain/` | 16 | `terrains.set` (terrain type → fx set, physics material, allowed pathing tags), `effects.set` + `effects/*.inc` (impact fx per surface), `textures.set`. |
| `multiplayer/` | 103 | Game modes, unit rosters (doc 19). |
| `panel_control/` | 5 | The command-panel button grid: `right_main`, `right_attack`, `right_emplacement`, `right_special`, `right_useitem`. Entries `{<button id> {position col row} {condition "human|vehicle|tank|cannon|single|multiple|commander|disabled"}}`. Button ids include `attack`, `attack_ground`, `attack_melee`, `throw_ap_grenade`, `throw_at_grenade`, `throw_sk_grenade`, `bazooka_shot`, `aimed_shot`, `suppression_fire`, `heal`, `repair`, `mine_ap`, `mine_at`, `mine_detection`, `put_dynamite`, `wirecutter`, `foxhole`, `barricade`, `barbwire`, `hedgehog`, `mortar_pit`, `tank_cover`, `medic_rally`, `gc_cp_state_fire/move/pose/weapon/speed/smoke_decoy/…`, `gc_cp_squad_control`. |
| `registry/` | 19 | `command.reg` (the **list of mission-script commands**, doc 41), `unit.reg` (vehicle HUD views), `hitpoints.reg` (AI threat scoring `{HitPoints}`/`{AttackRate}` per prop, e.g. `"grenade fg" {Human 1}{Tank 0.2}`), `dlc.reg` (which entities/items need which DLC app id), `obstacles.reg` (crush/obstacle cost classes), `camera.reg` (RTS camera: viewAngle 25, distance 1600, fov 45; zoom presets), `editor.reg` + `entitybrowser.reg`, `library.reg` (in-game unit encyclopedia folders), `localization.reg`, `steam.reg`, `resource_syncer.reg`, UI skins. |
| `stuff/` | 2 805 | Items and weapons (doc 12). |
| `talk/` | 23 | Voice line conditions (see `talk.set`). |
| `target/` | 23 | AI target and ammo selection (doc 11). |
| `third_person/` | 13 | Direct-control cameras/sights. |
| `tip/` | 6 | Contextual hint conditions. |
| `vision/` | 5 | Vision (doc 15). |

## Damage model in one place

1. **Bullets vs humans**: weapon `healthDamage` × ballistic curve(distance) × difficulty (`ai_damage`, side `health` multiplier, `cover_damage`, `crawl_damage 0.75`) × hit zone (head 1.3, limbs 0.8; `properties/human.ext`). Human HP 100 × tier perk (150–500 %).
2. **Blast vs humans**: each `{damage blastwave {energy E} {area inner outer}}` layer; energy falls off between inner and outer radius; stance/cover multiply the *distance* (`blast_crawl 1.5`, `blast_cover 1.5`, prepared 2.0, squat 1.15); result → `blast_to_health_scale` × 125 × `translate_damage`. Extra scripted damage in `interaction_entity/human.inc` (grenade `min_energy 0.8` → 85).
3. **Shells vs armour**: `projectileDamageTable` (mm by distance) vs armour thickness from the vehicle `.def`/`.ext` with slope/overmatch tables; on penetration the component loses `minimumDamageModifier` HP (pools in `component.set`), over-penetration scaled by `armor_damage_modifier 0.1`.
4. **Blast vs vehicles**: blast energy × `energy_per_blastwave 5` against volume blast durability.
5. **Melee**: `set/blow` damage × melee `strength` level.
6. **Fire**: `{fire radius r time t heating h}` actions, `inflammation_time` per entity, avoidance skill `fire` resistance.

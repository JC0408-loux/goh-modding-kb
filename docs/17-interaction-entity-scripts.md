# 17 — Entity event scripts (`set/interaction_entity/`, `set/interaction_terrain/`)

This is the engine's **per-entity event scripting language**: what an entity does when it spawns, is hit, burns, breaks, fires, is thrown… Damage to humans, grenade fuses, smoke, vehicle destruction, crew bailing, sounds and fx all live here. It is data (SDL), not Lua.

Root: `set/interaction_entity/entity.set` → `{entities (include …)}` in this order: `vehicle/animation-defines`, `debug`, `generic` (65 K, base behaviours and shared macros), `dummy`, `explosive`, `grenade`, `flora`, `fauna`, `human` (+`human_idle`), `weapons-defines`, `icon`, `tank/sound-defines`, `vehicle/vehicle-main`, `vehicle/car-main`, `vehicle/moto`, `tank/tank-main`, `tank/tank-specifics` (118 K, per-tank quirks), `cannon`, `airborne`, `marine`, `railway`, `dogs`, `skirmish`, `stuff`, `multiplayer`, `muzzle`, `shell`, `construction/*` (post, fence, target, shed, dummy, generic, windows, parts, foxhole, sandbag, staged, special, building, burning, bridge, placement). `tank/tank-damage.inc`, `tank/damage-{light,medium,heavy,armoredcar}.inc` are included from tank-main.

## Structure

```
{"grenade fg"                 ; selector = prop/tag query: applies to every entity whose {props} contain ALL listed words
    {on spawn        ...}     ; engine event (bare word)
    {on "onThrow"    ...}     ; named event (quoted): raised by the engine for some names, or by {call "name"}
    {on contact overload ...} ; "overload" replaces handlers inherited from less specific selectors; otherwise handlers accumulate
    (define "macro" ...)      ; normal SDL macros work inside
}
```
Selectors go from generic to specific (`"grenade"` → `"grenade fg"` → `"m24"`): all matching blocks apply. Entity names (the `.def` folder name) are also props, so `{"pwm_l" …}` targets one entity.

### Engine events (bare words, with stock usage counts)
`spawn` 543, `fire` 141 (weapon fired), `contact` 86 (physical touch; who touched = "effector"), `animation_event` 55, `break_armor` 49 / `break_armor_again`, `break` 47, `bullet_hit` 44, `animation_end` 39, `ik` 37, `ground_hit` 33, `blast` 33 / `blast_hit` 27 / `blast_wreaked`, `move` 23, `pierce` 22, `repair` 20, `operatable` 17, `engine` 16, `accelerate`, `brake`, `turn`, `terrain_fx`, `terrain_pp`, `destroy`, `overlap`, `grounded`, `swim`, `crew`, `board`, `blow` (melee), `movement_mode_changed`.
Named events raised by the engine for items: `"onThrow"`, `"onThrowActivate"`, `"activate"`, `"in_hole"`, `"undermine"`; conventions used by stock scripts: `"add_weapon_sound"`, `"add_movement_sound"`, `"explosion"`, `"die"`, `"burn"`, `"cut_parts"`, `"reload"`, hatch events.
Handler modifiers: `overload`, `sync` (run synchronised in MP), `opponent` (melee target side).

### Conditions — `{if [not] <cond> … else <cond> … else …}`
`tagged "x"` 359, `rand 0.5` 323, `work` (component working), `volume "body"` / `volume_any "head face"` / `volume_armored`, `stuff "shell fg"` (the hitting item has these tags), `component "engine"`, `effector "tank"` (the other entity has prop), `terrain_fx "water"`, `min_energy 0.8` (blast/hit energy), `name "x"`, `rain`, `chassis`, `operatable`, `burned`, `can_crush`, `effector_velocity N`, `velocity N`, `contact_velocity N`, `dead`, `able "x"`, `linked`, `broken`, `impregnable`, `cannon_state`, `bone`, `water_level`, `under_water`, `min_speed`, `min_mass`, `destroyed`, `stuff_activated`, `stuff_filled`, `mined`, `cover_type`, `prop`, `material "steel"`, `crew_in_place`, `user_control`, `senseless`, `lying`, `swimming`, `in_cover`, `difficulty "easy"`, `season`, `sunlight`, `altitude`, `hit_side front|back`, `friendly_fire`, `fogged`, `personage`, `explosive_amount`.

### Actions (complete engine list, `eAction_*` classes)
- **Flow**: `call "ev"`, `call_synced "ev"`, `delay s ["name"] {…}`, `delay_ex`, `delay_effect`, `kill_delay "name"`, `if`, `inherited` (run the parent handler), `set`, `rt_func`, `log`.
- **Spawn/remove**: `spawn "entity" ["bone"] [offset x y z] [random_position r] {…}`, `spawn_human`, `delete`, `hide 1`, `die`, `inactive`, `kick_entity_manager`, `mark_for_persistence`.
- **Damage**: `health_damage_count N {effects …}`, `health_damage_pierce {effects…} {explosive_treshold N} {table …}`, `health_damage_blast`, `health_damage_blow`, `vehicle_health_damage_pierce/blast`, `blastwave`, `explosive`, `bullet_detonate`, `stuff_detonate`, `explode_inventory`, `fire radius r time t heating h [effector follow]`, `burn`, `set_heater`, `smoke`, `component[s] "x" break|repair…`, `damage_report`, `kill_crew`, `kill_flags`, `knockdown t r`.
- **Physics**: `impulse up|forward v … com`, `gravity`, `linear_damping`, `constrain_velocity`, `physics_work 0/1`, `fall_down`, `land`, `throw_off`, `throw_on_ground`, `throw_human`, `tear "piece" bone "b" {…}`, `pillar_fall/up`, `scale`.
- **Volumes/abilities**: `volumes ["name"] enable|disable contact|bullet|blast|touch|select|all`, `volume`, `restore_volume_states`, `able "x" 0/1`, `tags add|remove "x"`, `auto_operatable`, `change_obstacle`, `movement_limit`, `movement_type`.
- **Visuals/sound**: `add_view "fx" "id" "bone"`, `view start|stop|pause|show|hide "id"`, `tex_mod`, `tex_morph`, `mtl_enable_skin`, `use_local_light`, `update_shadow`, `update_visibility_patch`, `ani_play "anim" [norestart]`, `ani_stop`, `ani_wind`, `set_idle_animation`, `set_skeleton`, `animate_place`, `bone …`, `ik_enable`, `link_sound "id" "path"`, `play_sound "id" [loop]`, `start_sound "path"`, `stop_sound`, `talk "phrase"`.
- **Crew/links**: `crew_emit`, `crew_enable`, `crew_throw_off`, `with_linked_entity {…}`, `with_effector {…}`, `for_each_link`, `for_each_volume`, `unlink`, `unlink_trailer`, `link_grenade_to_nearest_human`, `break_window_in_hole`, `take_off`, `drop_orders`, `reset_manual_control`, `weapon_work`, `chassis_work`, `clear_inventory`, `signal hit 5` (raises a scene signal mission scripts can react to), `stat_notify`, `player`, `set_flag`.

## What is where (most-used hooks)

| Topic | File / selector | Notes |
|---|---|---|
| Human damage, death, crush, knockdown, flinch, burning | `human.inc` `{"human"}` | `("human_health" c(N))` = `health_damage_count (1.429 × N)`. Contact damage: tank crush 500, vehicle 200, moto 5–200 by speed, wire 20, knife 1000. Bullet hits → `"process_bullet_hit"` → `health_damage_pierce` with `explosive_treshold 70`. Grenade blast `min_energy 0.80` → 85 dmg. `(mod "mp")` clears burning on spawn. |
| Grenade fuse, markers, bounce, detonation on bullet/blast | `grenade.inc` `{"grenade"}`, `{"grenade fg"}`, `{"grenade contact"}`, `{"grenade fire"}`, `{"grenade magnetic"}`, `{"grenade timed"}`, `{"grenade dynamite"}` | fg: warning marker at 1.5 s and 3.5 s after throw. Molotov ground fire: radius 2.5 for 7 s + 1.5 for 20 s. |
| Smoke grenades | `grenade.inc` `{"grenade smoke"}` | activates 3 s after landing, spawns `smoke_volume_cylinder` entities (the actual line-of-sight blockers) in a 3×3 grid 110 units apart, lasts 85 s (`("smoke_time" args total fade)`: rdg1 114, nbk39 144, nbks/svkkr 60). WP variants add fire. `"grenade smoke paradrop_ammo <nation>"` spawns ammo crates. |
| Mines, charges, goliath | `explosive.inc` | |
| Shell impact fx / craters | `shell.inc`, `interaction_terrain/` | |
| Tank/vehicle damage states, cook-off, crew bail-out | `tank/tank-main.inc`, `tank/tank-damage.inc`, `vehicle/vehicle-main.inc`, `vehicle/car-main.inc` | per-component events `break`, `break_armor`, `"_burn"`, `"_explosion"`, hatch events |
| Gun crews, reload sounds, shell ejection | `cannon.inc`, `weapons-defines.inc`, `muzzle.inc` | `"add_weapon_sound"` (538 handlers) |
| Buildings, sandbags, foxholes, fences | `construction/*.inc` | staged destruction, crush fx |
| Trees/bushes | `flora.inc` | |
| MP helpers (spawn markers, flags) | `multiplayer.inc`, `skirmish.inc`, `icon.inc` | |

## `set/interaction_terrain/` (16 files)
Terrain-side fx: what a detonation/bullet/track does on each ground type. `effects/effects-defines.inc` + one file per surface (`ground air bridge grass ice mud road sand snow water…`) choose crater decals, dust/splash entities and sounds by explosion `sizeN` tag and item tags (`grenade`, `shell`, `bullet`…).

## Modding recipes
- **Change grenade fuse warning / smoke duration / molotov burn**: copy `grenade.inc` into the mod and edit the delays (it is one file; the mod copy replaces the stock one).
- **Change how much a hit hurts a soldier**: `human.inc` handlers + `set/damage.set` + difficulty.
- **Add behaviour to one entity**: append a `{"entity_name" {on spawn …}}` block to a copied `.inc` (later, more specific blocks stack on generic ones; use `overload` to replace).
- Files are large and interdependent; always patch a copy read from the pak with anchored replacements rather than hand-writing the whole file.

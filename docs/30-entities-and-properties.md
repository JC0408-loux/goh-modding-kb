# 30 — Entities: `.def` files, property templates, humans, vehicles, items, buildings

Every object in a mission is an **entity**. An entity = folder `entity/<…>/<name>/` containing `<name>.def` (SDL definition) + `<name>.mdl` (bone/model tree, SDL text) + `.ply` meshes + `.vol` collision volumes + optional `.anm`, `.mtl`, and sometimes a local `.ext`.
**The entity's name is the `.def` file name**, unique across all entity paks; folders are only organisation. Find any entity with `index/paks/*.txt` (search `/<name>.def`). Catalog of all `.def`: `index/catalogs/entities.tsv`.

A `.def` is short: it includes a class template from `properties.pak` and overrides.

```
{game_entity                                   ; or {actor …} / {human …}
  (include "/properties/tank.ext")             ; class template
  (include "/properties/selection/vehicle_big.inc" scale(0.9))
  {props "heavy" "vision_lev05" "detect_tank_heavy" "sq_armor_heavy" …}
  {extension "tiger1e.mdl"}
  (include "tiger1e.ext")                      ; local armour table
  {targetclass "tank_heavy"} {targetSelector "tank_heavy"} {collider "tank.heavy"} {PatherId "tiger"}
  …
}
```

## Property templates (`properties.pak/properties/`)

| Template | For | Key content |
|---|---|---|
| `human.ext` (+ `human_fsm.ext`, `abm.inc`) | soldiers | see "Humans" below |
| `vehicle.ext` | base of every vehicle | props `steel vehicle`, hearing visor, `InformRange 50 75`, inventory box 9×15, `brain_vehicle` macro, fuel defaults (200 l), macros for guns/barrels/tracks (`"gun" repair(s) thickness(mm)`, `"tracks"`, `"wheel"`, `"ammo"`, `"fuel"`, `"transmission"`, `"shield"`, `"shield_tear"`), volume `select`/`ram` |
| `tank_unarmed.ext` → `tank.ext`, `tank_assaultgun.ext` | tanks | `tank.ext`: props `with_gun turret detect_tank_medium`, `targetClass "tank_medium" "ap fg bullet"`, turret/gun repair times, `RestoreIKTime 4` |
| `tank_crew.ext` | crew layouts | macros `crew_1_human … crew_10_human` (+`_extended`, `_2` variants), `seat_human place() bone() door() animation()`, `seat_on_armor`, `gunner_visible`, `commander_visible`, `crew_open` |
| `armor.ext`, `cannon_armor.ext` | armour classes | `set_armor` (blast threshold koef 0.5, pierce 0.8 × thickness), `basic_armor` (all standard volume groups), tier macros such as `tank_heavy_tier1`, `armor_medium_cannon` |
| `mobility.inc` | movement | `mobility_tank speed() reverse() traverse() weight() power() track() fuel() type() range()`, `mobility_tank_slow`, `mobility_car`, `mobility_btr`, `mobility_cannon`, `flight_model`, `mobility_train`, boats; `turret_light/medium/heavy power_traverse()` |
| `car.ext`, `car_crew.ext`, `armoredcar.ext`, `halftrack.ext`, `moto.ext`, `bicycle.ext` | wheeled | `car.ext`: props `car engine wheeled turn_over`, `targetClass "car"`, `targetSelector "car_bullet"`, visors `vehicle_main` + `human_peripheral`, box 9×10; crew macros `crew_human`, `passenger_4…12_human` |
| `cannon.ext`, `cannon_crew.ext`, `cannon_mgun.ext` | towed guns, MG nests, mortars | `targetClass "cannon_small" "ap fg"`, visor `cannon_main`, box 9×6 with 3 repair kits, `RestoreIKTime 10`, `{perks {blastwave_modifier 20.0}}`; crew macros `crew_wheeled_cannon_2…6`, `crew_carried_cannon` |
| `airborne.ext`, `marine.ext`, `railway.ext`, `searchlight.ext`, `animal.ext` | other actors | |
| `stuff.ext` → `stuff_small.ext` → `stuff_weapon.ext`; `stuff_grenade.ext`, `stuff_mine.ext`, `stuff_grenade_mine.ext`, `stuff_dynamite.ext`, `stuff_bomb.ext`, `stuff_flag.ext`, `stuff_small_bag.ext`, `ammo_box.ext`, `barrel.ext`, `knife.ext` | dropped items | props `stuff collectable`, collider `stuff`, `{extender "stuff" {item "k98"}}` links to the `set/stuff` item; grenades: `simulatorId "grenade"`, props `grenade steel`, collider `grenade` |
| `construction*.inc`, `building.inc`, `building_roof.inc`, `bridge.inc`, `trench.inc`, `wire.inc`, `post.inc`, `hedgerow.inc`, `burning.inc`, `resupply.inc`, `light.inc` | static objects | |
| `tree.inc`, `tree_large.inc`, `bush.inc`, `*_rock.inc`, `cliff.inc`, `crater.inc`, `lump.inc`, `snow_clump.inc`, `straw.ext` | nature | |
| `piece.ext`, `big_part.inc`, `small_part*.inc`, `human_part.ext`, `railway_part.inc` | debris | |
| `selection/*.inc` | selection ring shape/size per class (`human.inc`, `vehicle_big.inc`, `cannon*.inc`) | |
| `shadow/*.inc`, `texmod.inc`, `seasons.inc` | blob shadows, season texture switching | |
| `animation/` | 1 606 `.anm` – all human animations: `locomotion`, `idle`, `cover_stand*`, `cover_crouch*`, `death`, `flinch`, `throw`, `vault`, `weapon`, `build`, `paratroopers`, vehicle-specific poses, `cinematics`, `idle_mission` | |

## Common `.def` keywords

`{props "a" "b"}` (free-form tags: material `steel wood flesh sand`, class `human vehicle tank cannon car construction`, vision class `vision_levNN[_can]`, detect class `detect_*`, scene-query `sq_*`, behaviour flags), `{able "x" "-y"}` (abilities; `-` removes), `{targetClass "…"}`, `{targetSelector "…"}`, `{collider "…"}` (→ `set/colliders.set`), `{obstacleID}`, `{PatherID}` (→ `set/PATHER.SET`), `{lodclass}` (→ LOD files), `{mass kg}`, `{simulatorId}`, `{volume "name" {thickness mm {front} {rear} {top} {bottom}} {component "x"} {tags …} {able {bullet 0} {contact 0} {holed} …}}`, `{component "engine" {RepairTime s}}`, `{sensor {visor "main" {vision "tank_range_210"} {bone}}}`, `{Weaponry {place "gun" {weapon "88mm_kwk36" filling "bulletger_88_l56 apcbche" 1} {gunner "gunner"} {charger "charger"} ("abm_dymamic" zeroing(3.0) dispersion(0.20))} {place "mgun1" {type "hull|coaxial|aa"} {weapon "mg34_tank" filled} {ai_in_manual}}}`, `{extender "inventory" {box {item "…" N}}}`, `{extender "smokescreen" {cooldown 5} {itemTags "grenade nbks"}}`, `{extender "shield" {on}}`, `{extender "cannon" {animation …} {move {workers …}} {attack {workers …}} {trailing …}}`, `{boarder {anm "driver" {forward {begin "…"} {end "…"}} …}}`, `{placer {place "driver" …}}`, `{Chassis ("mobility_tank" …)}`, `{bone "turret" …}`, `{brain "…"}`, `{extender "talk" {talker "human|cannon|tank"}}`, `{perks …}`.

## Humans

Base entity `entity/humanskin/human/human.def` → `/properties/human.ext`. Each **skin** (`entity/humanskin/[germans]/…/ger_heer_44_rfl_1.def`) is just `{game_entity {extension "x.mdl"}{RimLight}}`; a soldier = base human + skin (from breed) + breed perks/inventory.

`human.ext` highlights:
- `{extender "vitality"`: Health max 100, regen 1/s; Stamina max 100, regen per movement mode and load (stay/walk +3, normal +2, fast −3 per s; load breakpoints 0/25/50/75 kg); hit-zone damage (head/face 1.3, body 1.0, limbs 0.8; direct-control head 1.75; `hardcore` head 3.0).
- `{extender "resources"` max 10, income 0.1/s (build points). `{extender "inventory"`: box 8×12 weight 100, `hand_left`, `hand_right`, armour slots head / body / accessories.
- `{Sensor`: visors `eyes` (`human`), `peripheral` (`human_peripheral`), `hearing` (`noise_detection`), `telescope`; `AttackZone 2.5`, `InformRange 80 100`.
- `{Chassis "foot"`: speeds km/h — Crawl slow/normal/fast 3.5/4.5/6; Swim 2/3/5; Run: Sneak 5, Spot 6, Walk 4, Slow 8, **Normal 13**, **Fast 18**, Bow 16; strafe table; `Injured 0.85`.
- Volumes: body, head, face, hand1/2 l/r, foot1/2 l/r (thickness 2).
- `{mass 70}`, obstacle/pather/collider `human`, `{able "crew" "fight" "minimap" "personage"}`, `{props "flesh" "human" "nocover" "collectable"}`, `targetClass "human"`, `targetSelector "human"`.
- `{brain "human" …}` (doc 11). `{Weaponry {place "hand_right" … ("abm_human")} {ManualAccuracy 1.00} {ManualAccuracyZoom 1.50}}` – `abm_human`: accuracy by motion (max linear 15 km/h → ×0.4, angular 25°/s → ×0.4, disorder 0.5 s, order 1.0 s).

### Human FSM (`properties/human_fsm/`)
`request.inc` lists every **request** (the vocabulary used by weapons' `{states}`, items' fsm files and the engine) with priorities: `dead` 50, `throwoff` 48, `knock-down` 47, `kick` 46, `hold-item/hold-bazooka/board` 45, pick/drop/`throw`/`switch-weapon` 43, posture `up/down/squat/swim` 40, `reload` 35, `unload` 34, cover moves `look-out/peep-*/squat-hide/squat-cover`, `grenade-lie`/`grenade-cover` 32, `move`/`rotate`/`rush` 30, `recoil` 30, `snipe` 29, `fire`/`fire-bazooka`/`fire-rgrenade` 25, `aim`/`aim-thrower`/`aim-bazooka`/`aim-rgrenade` 20, `revive`/`repair`/`heal-*` 5, `animation`/`idle` 0.
States per file: `stand.inc` (stand, idle, aim, fire, recoil, bolt, reload, throw, belt/pistol/item ops), `walk.inc`, `squat.inc` (incl. repair, revive, hide), `lie.inc` (crawl, lie aim/fire/throw), `look.inc` (cover peek/lean: `peep_%0`, `look_%0_fire`, `look_%0_throw_begin`), `snipe.inc`, `bazooka_stand.inc`, `swim.inc`, `inventory.inc`, `board.inc`, `special.inc` (rush, **grenade alert**: `stand_to_grenade_lie` → `lie_grenade`, `stand_to_grenade_cover` → `squat_grenade`, healing), `die.inc` (knock_down, dying, dead, corpse drag, throwoff). `subset.inc` enables/disables request groups by what is held (`with_item`, `with_weapon`, `with_bazooka`, `on_board`); `switch.inc` state linking for walking.
Mission-script selector `state` words that map to this: `standing`, `squatting`, `lying`, `swimming`, `in_cover`, `linked`, `user_control`, `operatable`, `inactive`, `dead`.

## Vehicles (`entity/-vehicle/<nation>/<class>/<name>/`)
Nations: `germany ussr usa eng finland generic placeholder`. Classes: `tank_light`, `tank_medium`, `tank_heavy`, `btr` (armoured cars / halftracks), `car`, `cannon` (all towed guns, MGs, mortars, AA), `airborne`, `marine`, `trailer`, `special`, `train`.
Example Tiger I E: props `heavy vision_lev05 detect_tank_heavy sq_armor_heavy`, visor `tank_range_210`, crew `crew_5_human_extended` + 4 rider seats, inventory 34 APCBCHE / 46 HE / 2 APCR / 9 HEAT + 4500 MG rounds + 6 smoke grenades, gun `88mm_kwk36`, coaxial + hull `mg34_tank`, mass 57 t, `mobility_tank speed(38) reverse(12) traverse(23) power(600) fuel(540) range(80)`, armour in `tiger1e.ext` (`{volume "body1" {thickness 62 {front 102} {top 62} {rear 25} {bottom 25}}}` …, ammo/fuel/transmission volumes, track thickness 30).
Example Pak 40: `/properties/cannon.ext`, props `wheeled vision_lev03_can trailer detect_atgun sq_at_gun`, `targetclass "cannon_big"`, gun shield 8 mm, `crew_wheeled_cannon_4`, `{extender "cannon" {move {workers … minWorkers 2}} {attack …} {trailing …}}`.

## Items in the world (`entity/inventory/`)
`-weapon/-small_arms/<name>`, `-weapon/-grenades/…`, `-ammo`, `-gear_wearable` (5 930 files: helmets, caps, backpacks), `-stuff`, `-tools`, `-medical`. Def: `{actor (include "/properties/stuff_weapon.ext") {extension "k98.mdl"} {props "k98 wood_stock"} {extender "stuff" {item "k98"}}}`.

## Other entity paks
- `entity/entity.pak` → `fx/` (detonation, hit, smoke, weapon), `service/` (helpers incl. `smoke_volume_cylinder` – the invisible volume that blocks vision for smoke: `{volume "body" {cylinder 60 300} {able clear {visible}}}`; killzones; `-multiplayer` flags/spawn markers; `damage`, `obstacles`, `pointer`, `minimap_helpers`), `particle/`, `-fauna/`, `mapping_assets/`.
- `entity/construction.pak` → buildings by region, `_military/fortifications` (sandbags: props `sand sandbag construction`, body thickness 60), fences, bridges, trenches, wrecks, props.
- `entity/flora.pak`, `entity/landscape.pak`.

## Modding notes
- Override a `.def`/`.ext` by shipping the same path under `mods/<Mod>/resource/entity/...` or `resource/properties/...`. A changed `properties/human.ext` affects **every** soldier of every side.
- New entity without new art: copy an existing entity folder's `.def` under a new folder/name and point `{extension}` at the original `.mdl` via an absolute path (the stock game does this for variants); it then needs unit/breed/mission references to appear.
- Armour, crew, ammo load, speed, gun choice are all per-vehicle `.def`/`.ext` edits; gun performance is in `set/stuff/gun` (doc 12).

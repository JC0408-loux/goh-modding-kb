# 11 — Unit AI: target choice, weapon/ammo choice, brain constants, difficulty

Everything here is **native engine AI** configured by data. There is no script hook into the per-soldier decision loop; you steer it with these tables, with entity properties, and (coarsely) with mission-script actions (doc 41).

Files: `set/target/select.set` (+ `*.inc`), `set/target/ammo.set`, `properties/human.ext` `{brain}`, `set/difficulty/*.dl`, `set/squads.set`, `set/unmasking.set`, `set/detect.set`.

## 1. Which enemy to shoot — `set/target/select.set`

`select.set` includes one `.inc` per shooter kind. Each is `{selector {unit "human" "bullet"} {group …} {group …}}`:
- Header: `{unit "<unit type or tag>" "<current main weapon tag>"}` or `{type "tank_medium"}`. An entity picks its selector through `{targetSelector "human"}` in its properties plus the tag of the weapon in hand.
- Groups are tried **in order**; inside a group candidates are ranked by the `sort` lines from top to bottom. `{select {class X}}` restricts the group to that class, `{ignore {class X}}` excludes.
- Terms (complete list from the exe): `class <targetClass>`, `weapon` (target is armed) / `weapon "tag"`, `attacking` (is shooting at me), `threating` (aims at me), `in_range N` (within N metres), `out_of_range`, `in_ik_range`, `invisible`, `time_to_aim`, and the bare words `distance`.
- Target classes (set by `{targetClass}` in entity properties): `human`, `car`, `car_bullet`, `armoredcar`, `armoredcar_l`, `tank_light`, `tank_medium`, `tank_heavy`, `tank_bullet`, `cannon_bullet` (MG nests), `cannon_small`, `cannon_big`, `cannon_zenite` (AA), `howitzer`, `airborne`, `unknown`.

Human selectors:

| File | Applies to | Priority order |
|---|---|---|
| `human_bullet.inc` | human holding a `bullet` weapon | vehicles within 10 m (heavy→car) → anything within 10 m → who attacks me → **enemy human holding a grenade within 40 m** → humans within 35 m → armed humans with bullet weapons → armed humans → humans → threatening → nearest. Ignores aircraft. |
| `human_ap.inc` | human with `rocketlauncher` / `at_rifle` / `ap` weapon | rocket: heavy → medium → light → armoured car → car. AT rifle: armoured cars → light → medium → heavy → car. |
| `human_fg.inc` | human holding an `fg` weapon (grenade in hand) | tanks heavy→light → armoured cars → howitzer → MG vehicles → guns → nearest |
| `human.inc` | fallback | within 12 m → attackers → armed humans → tanks → cars → nearest |

Vehicle/gun selectors exist for `tank_light/medium/heavy`, `tank_bullet` (MG tank: infantry AT threats first), `tank_spg`, `tank_zenite`, `cannon_small/big/aa/zenite/howitzer/bullet`, `car_bullet`, `rocket`, `supergun`, `airborne_bullet`, `searchlight`.

## 2. Which weapon/ammo to use — `set/target/ammo.set`

`{select_ammo {<target class> [in_cover|in_bush] {"ammo tags" {flag}…} …} …}`. For the chosen target the unit walks the list **top to bottom and uses the first entry it owns whose range reaches the target**. Order is therefore a priority list, not a probability.

Flags (complete, from `eTargetSelectAmmo.cpp`): `{ready_for_shot}` (only if already loaded / in hand), `{charging}` (only switch while reloading), `{enable_for_ai 0}` (player-side units only), `{enable_for_user 0}` (AI-controlled only), `{enable_for_human_user 0}` (not while directly controlled/selected), `{check_grenade}` (only if target is behind cover and no self-damage), `{ground}` (aim at ground under target), `{volume "engine"}` (aim at that volume), `{disable}`.
Target state suffixes that exist: `in_cover`, `in_bush` (nothing else).

Stock order for humans (abridged to infantry-relevant entries):

| Target | Order |
|---|---|
| `human in_cover` | flame (ready) → **grenade fg** → small_arms (ready) → mortar HE → shell HE → rifle grenade → WP (ready) → auto HE → hmgun → small_arms → grenade ic → glass ic → grenade at → rifle grenade AT → HEAT (AI only) → ptr → sharp_edge → rockets (AI only) → zenite → dynamite → light |
| `human` and `human in_bush` | flame (ready) → small_arms (ready) → mortar HE → shell HE → rifle grenade → WP (ready) → auto HE → hmgun → small_arms → **grenade fg** → grenade ic → glass ic → grenade at → … (same tail) |
| `car` | mortar/shell HE, AP …, **grenade at {volume "body"}** → grenade fg {ground} → grenade ic → rocket launcher → ptr → flame → small_arms {volume "engine"} … |
| `cannon_*`, `howitzer` | flame → mortar/shell HE → **grenade fg** → grenade at → grenade ic → … (small_arms is commented out: infantry do not rifle-fire at gun shields) |
| `armoredcar*`, `tank_*` | shells … → rocket launcher → ptr → rifle grenade AT → flame → **grenade at** → grenade ic → glass ic → grenade fg `{volume "grenade_fg_target"}` → … |

Consequences (stock): soldiers throw frag grenades at infantry **only when the target is in cover** (small arms always reach first otherwise); smoke grenades are **not in this table at all** – native AI never throws smoke by itself (the Conquest mission script does it, doc 41).
`check_grenade` is defined by the engine but unused in the stock file.

## 3. Human brain constants — `properties/human.ext`

```
{brain "human"
  {const "bomb/detect_explosives" 7}   ; m, notice planted explosives
  {const "bomb/detect_grenades"   5}   ; m, notice live grenades -> eAvoidGrenade (hide, run, or ThrowGrenadeBack)
  {const "bomb/danger_zone"       7}   ; hide if danger is farther than this, otherwise run away
  {const "fight/distance"         2}   ; melee engage distance
  {const "weapon/change_time"     5}   ; s, AI weapon-switch lockout
  {Properties {advance_ratio 0.5} {retreat_ratio 4}}
}
```
These five consts are the **only** ones the human brain reads (exe string table). Vehicles: `{brain "vehicle" {const "crush/min_danger_zone_time" 1} {const "crush/min_danger_zone_length" 1}}`. Other brain property words in the exe: `no_advance`, `no_retreat`, `auto_medic`, `motion_required`, `officer`, `kamikaze`.
`advance_ratio` / `retreat_ratio` can also be set per unit at runtime by mission script `actor_state {ai {advance_ratio X} {retreat_ratio Y}}`.
Sensor block in the same file: `{AttackZone 2.5} {MinRecognizeTime 0.01} {RecognizeTime 0.01} {InformRange 80 100}` (m; AI / user: how far a soldier shares spotted enemies).
Brain order/interrupt names seen in the exe (not configurable, useful to know what exists): `avoid_obstacle avoid_burn avoid_crush avoid_grenade restore_cover restore_position restore_order cover_expired retreat_out_of_world take_new_weapon_from_ground mount_weapon fix_inventory lookout afraid`.

## 4. Difficulty — `set/difficulty/*.dl`

Chosen by the player profile (`options.set {difficulty easy}`) for single player / Conquest vs AI; `multiplayer.dl` for MP. Every file includes `difficulty_generic.inc` (block `{any}`) and may override per side: `{any} {enemy} {ally} {player}` ("enemy" does not work in coop).

Generic values: `translate_damage 5` (blast→human), `cover_hitchance 1`, `cover_damage 1`, `crawl_hitchance 1`, `crawl_damage 0.75`, `vehicle_burst 1.20`, `cover_mgun_burst 1`, `cover_mgun_delay 0.75`, `recoil 1`, `recoil_zoom 0.5`, `vehicle_recoil 0`, `cover_efficiency {0 0}{5 0.15}{15 0.75}{25 1.00}` (cover protection vs shooter distance), blast distance multipliers `blast_crawl 1.5`, `blast_cover 1.5`, `blast_crawl_prepared 2`, `blast_cover_prepared 2`, `blast_squat 1.15`, `death_delay_min/max 300/400` (bleed-out s; MP 90/120), `firing_timeout 1.00`, **`grenade_timeout 0.50`** (multiplier on FiringTimeout of thrown/rocket weapons), `ai_damage 1.0`, `burst 1`, `accuracy 1`, `health 1`.
Other keys the engine accepts (exe): `vehicle_health`, `health_increase`, `mounted_mgun`, `cover_mgun_accuracy`.

| File | enemy/any | ally | player |
|---|---|---|---|
| `easy.dl` | health 0.33, accuracy 0.33, grenade_timeout 1.5 | health 1.5, acc 1.0, grenade_timeout 0.5 | health 2.0, acc 1.0, grenade_timeout 0.5 |
| `normal.dl` | health 0.5, accuracy 0.5 | 1.0 / 1.0 | 1.0 / 1.0 |
| `hard.dl` | health 0.5, accuracy 0.7 | 1.0 / 1.0 | 1.0 / 1.0 |
| `heroic.dl` | health 0.7, accuracy 1.0 | health 1.0 | health 1.0 |
| `multiplayer.dl` | `{any}` only: death delay 90–120, health 1.0 | | |
| `training.dl` | generic only | | |

("health 0.5" on the enemy effectively means it takes double damage.)

## 5. Squads, stealth, fog of war

- `set/squads.set`: `{competitive|cooperative {placerMin 3} {placerMax 9} {placerRadius 20} {placerCommanderAhead -8}}` – spacing (m) of squad members when ordered to a point.
- `set/formation.set`: one 4-man template (legacy).
- `set/unmasking.set`: stealth "disguise" profiles (`{profile "name" {rule <condition> {instant s} {range a b} {time a b}}}`) – conditions `true`, `speed N`, `pose "aim|throw|board|repair|move down"`, `examine`, `item "weapon"`, `skin`. Used by stealth missions only (profiles like `soldier_rochefort`, `night_sneak_soldiers`, `sentry`).
- `set/detect.set`: how long a unit stays revealed after it fires/is seen: `{"human" "attack" {0 5}{80 5}{82 0}}` = humans firing are revealed 5 s up to 80 m; AT guns 10 s; heavy tanks 15 s; `"visible"` 5 s.

## 6. Levers for behaviour mods (what actually works)

| Goal | Lever |
|---|---|
| Use weapon X sooner / more often | Move its tag line up in the relevant `ammo.set` class |
| Restrict a weapon to AI or to player units | `enable_for_ai 0` / `enable_for_user 0` |
| Throw/fire again sooner | `grenade_timeout`, `firing_timeout` per side in the `.dl` files; weapon `FiringTimeout` |
| Engage from farther / nearer | weapon `range` / `aimRange`, grenade `{throw {range}}`, `minRange` |
| Prefer other targets | reorder `sort` lines in `set/target/*.inc` |
| React to grenades/explosives | brain consts |
| Aggression (advance vs hold) | `advance_ratio` / `retreat_ratio` (entity default or mission script) |
| Anything conditional on the tactical situation (smoke, flanking, digging in) | not possible in data → mission-script triggers (doc 41) |

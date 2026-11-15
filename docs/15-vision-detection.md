# 15 — Vision, spotting, hearing (`set/vision/`)

`set/vision/vision.set` is the root: it defines the global `"radius"` macro (currently ×1.0 for MP and SP — change the factor here to scale **all** vision ranges) and includes `spotting.inc`, `hearing.inc`, `vision_fields.inc`. `settings.set` names the terms.

## Terms (`settings.set`)
- Firing terms (weapon-specific detectability): `firing_welrod`, `firing_delisle`, `firing_hdm`, `firing_sten_mk2s`, `firing_silencer_m/n` (all 0 m = silent), scoped rifles (`firing_k98_scope` … 100 m), `thrower` (0 m: throwing a grenade does not reveal).
- Actor terms: `human`, `animal`, `vehicle_00..06` (props `vision_lev00..06`: goliath, moto/jeep, armoured car/truck, light, medium, heavy tank, big SPG), `cannon_00..05` (`vision_levNN_can`: HMG, mortar, light/medium/heavy gun, artillery), `marine_01..05`, `plane_01/02`.
- `{ranges}` only controls the drawn line-of-sight overlay.

An entity gets its detectability class from a prop (`{props "vision_lev04"}`) and its eyes from `{Sensor {Visor "eyes" {vision "human"} {bone "visor"}}}` in its properties.

## Spotting rules (`spotting.inc`) — distances in metres × visor radius

Human target (`spot_human`): base 100; in cover standing/squatting 100 (stealth perk 50), in cover crawling 50 (stealth 25); moving upright 100 (stealth 75), still upright 100 (stealth 50); crawling 50 (stealth 30 moving / 25 still). `{visible 100}` = once spotted stays spotted until line of sight breaks.
Firing: human firing is spotted to `150 / r` (constant ~150 m regardless of visor); silenced weapons 0; scoped rifles 100.
Cannons: 100 moving/still, firing `100 + can_fire/r` (70 by default), stay visible `100 + can_vis/r`. Vehicles: `100 + 50/r` moving, 100 still, firing `100 + veh_fire/r`. Aircraft 400 (recon) / 700.
Macros: `("spotting" r(X))` standard; `("spotting2" r() r_human() veh_vis() can_vis() can_fire())` for guns/tanks (sees vehicles far, humans at `r_human`); `("glass" r(X))` optics; `("hearing" args N)`.

## Vision fields (`vision_fields.inc`) — the profile names used by `{vision "..."}`

| Profile | uncover (m, reveals hidden units) | h_fov° | v_fov° | range factor |
|---|---|---|---|---|
| `human` | 20 | 150 | 180 | spotting 1.0 |
| `human_peripheral` | 10 | 240 | 120 | 0.22 |
| `human_elite` | 20 | 150 | 180 | 1.1 |
| `human_recon` | 20 | 150 | 180 | 1.25 |
| `rifle_telescope` | 15 | 360 | 120 | glass 15 |
| `field_glass` | 30 | 360 | 120 | glass 30 |
| `soldier_focused` | 10 | 20 | 90 | 1 (`wide 2`) |
| `noise_detection` | 5 | 360 | 180 | hearing 1 |
| `cover-detector` | 5 | 60 | 120 | 1 |
| `tank_main-l/-m/-h`, `tank_range_200` | 20 | 15 | 30 | spotting2 r 1.5, humans 0.66, veh/can vis 50, fire 70 |
| `tank_range_210…250` | 20 | 15 | 30 | same, vis 60…100, fire 80…120 |
| `tank_around` / `tank_driver` / `tank_hull-mg` / `tank_rear-mg` / `tank_remote-mg` / `tank_shielded-mg` / `tank_main_mg` / `tank_main-aa` | 15–20 | 360 / 45 / 30 / 40 / 8 / 8 / 15 / 30 | | 0.5 / 0.85 / 0.85 / 0.85 / 0.85 / 1 / 1.0 / spotting2 |
| `cannon_main`, `cannon_range_200…250` | 25 | 30 | 170 | spotting2 (as tanks) |
| `cannon_mortar` | 25 | 90 | 170 | 1 |
| `recon_main` / `recon_open` | 25 | 60 / 90 | 90 / 170 | spotting2 1.75 (humans 0.85) / 2.2 |
| `vehicle_main` / `vehicle_around` / `vehicle_top_mgun` / `vehicle_top_turret` | 25 / 15 / 25 / 25 | 50 / 360 / 90 / 30 | | 1 / 0.6 / 1 / 0.85 |
| `airborne_main` / `_main_mp` / `_around` / `_scout` | 0 | 110 / 5 / 360 / 360 | | 3.5 / 2.0 / 1 / 1.5 |
| `marine_*`, `searchlight` (uncover 100, r 3.0), `watchtower`, `animal` | | | | |

Humans carry three visors: `eyes` (`human`, replaced by perk vision `human_elite`/`human_recon`), `peripheral`, `hearing` (`noise_detection`), plus an empty `telescope` slot filled by the `telescope`/`field_glass` abilities.

## Hearing (`hearing.inc`)
Humans are heard at 5 m in any stance; vehicles further (per level). Silenced weapons 0.

## Related
- Fog-of-war reveal durations after firing: `set/detect.set` (doc 11 §5).
- Stealth perk: `{"stealth"}` (doc 13). Disguise rules: `set/unmasking.set`.
- Bush/cover concealment interacts via the `in_bush` / `in_cover` target states (doc 11) and difficulty `cover_*` values.

## Typical edits
- Global vision range: change the multiplier in the `"radius"` define in `vision.set`.
- Make grenadiers/snipers harder to see: edit `spot_human` rows or give the breed the `stealth` specialty.
- Longer infantry sight: raise `r` in the `human*` fields (weapon range is separate: a rifle's `range 120` still caps engagement distance).

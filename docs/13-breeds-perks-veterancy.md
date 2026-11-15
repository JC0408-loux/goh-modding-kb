# 13 — Soldiers: breeds, perks, skills, veterancy (`set/breed/`, `set/ability/`)

A **breed** is a soldier template: skin, portrait, perks, inventory. 5 083 breed files, every one is `{breed {behaviour soldier} …}` (no other behaviour value exists).
Catalog of all breeds with their loadouts: `index/catalogs/breeds.tsv`.

## Folder map (`set/breed/`)

| Folder | Use |
|---|---|
| `mp/<nation>/<era>/` | Multiplayer **and Conquest** soldiers. Nations: `ger rus usa eng fin can pol fra ned`; eras `early mid late`. Breed is referenced as `mp/ger/late/gren_rifle` from unit definitions (`set/multiplayer/units/…`, doc 19). Each era folder has its own `ability.inc` (two includes: `presets/perks/specialties.inc`, `presets/perks/veterancy.inc`). |
| `single/<ger|rus>/<year_season>/` | Campaign soldiers. |
| `civ/` | Civilians. `narrator/` cut-scene characters. |
| `presets/perks/` | Shared macro libraries: `specialties.inc` → `skills.inc` → `health.inc` → `vision.inc`; `veterancy.inc`. |

## Breed file anatomy

```
{breed
  {behaviour soldier}
  {skin "ger_heer_44_rfl_1"}        ; entity/humanskin/... folder name
  {portrait "ger_elite"}            ; HUD portrait
  {icon "rifle"} {icon_priority 0}  ; HUD class icon: rifle autorifle smg tech mg bazooka sniper pistol signaller officer flamer stg atrifle at riflegrenade shotgun
  {field_icon "border_jag_ap"}      ; optional custom map icon
  {tags "soldier"}                  ; scene-query label, ONE of: soldier | crew | soldier_bazooka | soldier_pzfaust | soldier_atr | soldier_atr_grenade | soldier_pzscheck
  {nationality ger}                 ; also selects default voice
  {voice usa_officer}               ; optional voice set override(s)
  {hero}                            ; optional: named hero unit
  {armors {head ger_stalhelm_m43_camo1_var2}}   ; item from set/stuff/head (also {body ...})
  {perks    (include "ability.inc") ("rifle_skill_rank_3")("tier3_defense") ("at_rank_3") ("binocular_vision") }
  {veterancy (include "ability.inc") ("veterancy_lvl_0") }
  {inventory
     {item "k98" filled}                                   ; weapon, spawn with full magazine
     {item "piat" filling "piat_bomb ammo heata" 1}        ; weapon preloaded with a specific ammo type
     {item "rifle_ger clip ammo" 60 5}                     ; N then a second number
     {item "m24_splinter grenade" 2.25 0.5}
     {item "shovel_ger"}
     {in_hands 0}                                          ; index of the inventory line held in hands at spawn (0 = first item)
  }
}
```

**Item count syntax.** Shapes found: `{item "X"}`, `{item "X" filled}`, `{item "X" filling "ammo" N}`, `{item "X" N}`, `{item "X" N M}` (N, M integer or fractional; 16 573 lines use fractional pairs such as `2.25 0.5`, `0.75 0.5`, `60 5`). The second number is almost certainly a **random deviation** (count = N ± M, rounded), which is why grenades use `x.25/x.75 0.5` (→ e.g. 2 or 3). This reading is inferred from the data pattern and from the identical `{burst {short 3 1}}` convention; it has not been confirmed in game. To give every soldier an exact count write `{item "X" 3}`.

Typical grenade loads (MP breeds): rifleman 1.75–3.25 AP grenades, 0.25–1.25 smoke/WP, sometimes 0.5 AT bundle. 310 of 4 355 MP breeds carry no grenade at all (mostly crews).

## Perks (inside `{perks}`)

Raw perk lines are `{"name" value}`; breeds almost always use the macros below.

- **Weapon skill rank macros** (`skills.inc`): `skill_rank_0`, `rifle_skill_rank_1..5`, `smg_skill_rank_1..5`, `mg_skill_rank_1..5`, `loader_skill_rank_1..5`, `loader_skill_smg_rank_1..5`, `at_rank_1..6`. Each sets `{"pistol" lvl_N} {"smg" lvl_N} {"mgun" lvl_N} {"mgun_light" lvl_N} {"rifle" lvl_N} {"melee" lvl_N} {"avoidance" lvl_N}` (primary weapon one level higher) plus `("fortification") ("basic_repair") ("basic_gun")`. `at_rank_N` sets `{"rocketlauncher" lvl_N} {"rifle" lvl_N}`.
- **Gun crew skill**: `basic_gun` (tank_gun lvl_1), `skilled_gun` (3), `expert_gun` (4), `elite_gun` (6).
- **Repair**: `basic_repair` `{mechanic factor 0.5}`, `skilled_repair` 1.0.
- **Building**: `fortification` (`{barricade {"fortifications" "foxhole"} {"fortifications" "medic_rally"}}`, resources 10 %), `engineer` (barricade_sq, barricade, barbwire, hedgehog, foxhole, foxhole_big, mortar_pit, tank_cover, heavy MG nests; resources 1000 %, no regeneration), `engineer_heavy_fin` (+ bunker, coastal gun).
- **Health tiers** (`health.inc`): `civilian`, `tier1..tier5` × `_standard | _recon | _defense`.

| Tier | health | regen | stamina | stamina regen | speed | vision |
|---|---|---|---|---|---|---|
| tier1_standard | 150 % | 10 % | 75 % | 75 % | 1.00 | standard |
| tier1_recon / defense | 100 % / 150 % | 10 % / 300 % | 150 % / 75 % | 75 % | 1.10 / 0.90 | recon / standard |
| tier2_standard / recon / defense | 200 / 150 / 200 % | 10 / 10 / 250 % | 125 / 250 / 125 % | 100 % | 1.0 / 1.1 / 0.9 | |
| tier3_standard / recon / defense | 300 / 250 / 300 % | 10 / 10 / 200 % | 200 / 325 / 200 % | 150 % | | |
| tier4_standard / recon / defense | 375 / 325 / 375 % | 10 / 10 / 150 % | 300 / 425 / 300 % | 250 % | | |
| tier5_standard | 500 % | 20 % | 300 % | 250 % | 1.00 | |

  All tiers set `{"personage" 0}` (revivable at veterancy 0). Percent strings map through `set/ability/level_generic.inc` (`"150%"` → 1.5; steps of 5 % from 0 % to 1000 %).
- **Vision** (`vision.inc`): `standard_vision` `{"vision" human}`, `elite_vision` (human_elite), `recon_vision` (human_recon), `sniper_vision` (`{"telescope"} {"aimedshot"}` + recon), `binocular_vision` (`{"field_glass"}` + elite). Vision profiles are defined in `set/vision/vision.set` (doc 15).
- **Specialties** (`specialties.inc`): `medic` (`{"medic" 10.0}`, speed 1.10, stamina 225 %, can place `auto_medic_place_flag`), `stealth` (`{"stealth"}` + recon vision + speed 1.10), `marksman` (rifle lvl_8), `tank_commander`, `tankman`.

**Role detection for scripts.** Breeds are not tagged by role beyond `{tags}`; roles are only visible through perks (engineer = `engineer` perk, medic = `medic` perk), inventory items (binocular, pickaxe…), or the unit definition that spawned them.

## Skills (`set/ability/`)

| File | Content |
|---|---|
| `skill_rifle.set`, `skill_smg.set`, `skill_pistol.set`, `skill_mgun.set`, `skill_mgun_light.set`, `skill_rpg.set`, `skill_tank_gun.set` | `{"rifle" from weapon {item "rifle"} {level "lvl_1" {stand {accuracy a}{recoil r}{zoom_recoil z}{sway s}} {squat…} {crawl…} {cover…} {vehicle…}} … lvl_8}`. Accuracy multiplies weapon accuracy by stance; rifle lvl_1 stand 0.65 → lvl_8 stand 1.72, crawl/cover 0.85 → 1.89. |
| `avoidance.set` | per level: `drop_weapon`, `knockdown_melee`, `fire`, `aimed_shot` resistances. |
| `melee.set` | per level: `agility`, `strength`, `strokes "basic"`, `chance {knockdown_blow}`; attacks themselves in `set/blow/`. |
| `health.set`, `health_regeneration.set`, `stamina.set`, `stamina_regeneration.set`, `resources.set`, `resources_regeneration.set` | just `("level_standard")` percent tables. |
| `aimedshot.set`, `telescope.set`, `field_glass.set` | special abilities bound to items (`{item "rifle" "sniper"}`, `{item "field_glass"}`) and vision modes. |
| `veterancy.set` | bonuses per veterancy level `lvl_0..lvl_8`: stamina +10…+50 %, reload +10…+30 %, `weapon_skill` +0/+0/+1/+1/+2/+2/+3/+3/+4 levels, health +10…+25 % from lvl_4, `medic` +50 % at lvl_8 (tank/vehicle/cannon bonuses "currently disabled"). |

## Veterancy thresholds (`veterancy.inc`)
`("veterancy_lvl_N")` = starting level N. Kill/XP thresholds for levels 1–8: single player `4 10 20 30 40 60 80 100`, multiplayer (`(mod "mp")`) `2 5 10 15 20 30 40 50`; starting at a higher level shifts the table (−1 = already passed).

## Base human stats (`properties/human.ext`, doc 31)
Health 100 (+1/s regen), stamina 100, inventory box 8×12 weight 100, hit-zone multipliers head/face 1.3 (1.75 in direct control), limbs 0.8; `(mod "hardcore")` head 3.0 / body 2.0.

## Modding notes
- Changing a loadout = ship a full replacement of that breed file at the same path.
- Mass edits (e.g. "+1 grenade for every rifleman") are best done by a build script that reads each breed from the pak, regex-patches the `{item "… grenade" …}` lines and writes the result into the mod; there are 4 355 MP breed files.
- New breeds can be added freely; they become usable once a unit definition references them.

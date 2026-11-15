# 12 — Weapons, ammo and all inventory items (`set/stuff/`)

VFS: `/set/stuff/` in `gamelogic.pak` (2 805 files). World models for the same names live in `entity/inventory.pak`; the `{entity "x"}` line links the two.
Catalog of every item: `index/catalogs/stuff_items.tsv`. Related: `set/ballistics.set`, `set/blast.inc`, `set/small_firearms_accuracy.inc`, `set/target/ammo.set` (doc 11), `set/damage.set` (doc 14).

## Folder map

| Folder | Contents | Root block / pattern |
|---|---|---|
| (root) | `bullet.pattern` (defaults for every bullet weapon), `throwable.pattern`, `thrower.hand` (the invisible "hand thrower" weapon used for grenades/knives), `thrower_v` (vehicle smoke-launcher style thrower: `rechargeTime 5`, `aimRange 30`, `maxRange 40`, `minRange 5`), `dummy_checker` (fallback "Stuff not found") | `{weapon_bullet}`, `{weapon_throwing}`, `{item}` |
| `_settings/*.fsm` | inventory animation sets: `belt`, `stuff`, `smg`, `pistol`, `bazooka`, `hand-only` → `{state {ForPick} {ForMount} {ForUnmount} {ForHold} {ForThrow}}` naming human FSM requests | |
| `rifle/` | bolt/semi/auto rifles, `sniper/`, `grenade/` (rifle grenade launchers + their ammo), `ptr/` (AT rifles), clips `.ammo` | `rifle.pattern`, `.presets` |
| `smg/`, `pistol/`, `mgun/` | SMGs, pistols + flare pistols, LMG/MMG/HMG incl. tank and aircraft MGs | `smg.pattern`, `pistol.pattern`, `mgun_generic.pattern` → `mgun.pattern`/`mgun_light.pattern`, `hmgun.pattern` |
| `gun/` | 242 cannons (tank guns, AT guns, howitzers, autocannons, aircraft cannons) | `gun.pattern`, `.presets` |
| `shell/` | cannon ammo: one file per gun family per shell type, e.g. `bulletger_75_l43.apcbche.ammo`; shell type patterns `ap apc apbc apcbc aphe apche apcbche aphebc apcr hvap apds he he2 heat heata/b/c sm wp ic sap aa` | `generic.pattern`, `.presets` (blast macros) |
| `mortar/`, `reactive/`, `bombing/` | mortars (`.weapon` + ammo), rocket artillery, aircraft bombs and **off-map artillery strikes** (`artillery_single_*`, `artillery_explosion`) | `mortar.pattern`, `reactive.pattern`, `air_bomb.pattern` |
| `bazooka/` | Panzerfaust, Panzerschreck, Bazooka, PIAT, recoilless | `rpg_weapon.pattern`, `rpg_ammo.pattern` |
| `flame/` | man-portable and vehicle flamethrowers | `flame_thrower.pattern` |
| `grenade/` | `anti-personnel grenade/`, `anti-tank grenade/`, `smoke grenade/` | `anti-personnel.pattern`, `anti-personnel_contact.pattern`, `anti-tank.pattern`, `smoke.pattern` (all `from "pattern throwable"`) |
| `explosive/` | mines (`.mine`), dynamite/satchel/TNT (throwable timed charges), Goliath | `antipersonnel.pattern`, `antitank.pattern`, `explosive.pattern` |
| `melee/` | knives (throwable, tag `sharp_edge`), shovels | `knife.pattern` |
| `med/` | bandages (`tag bandage`), medkit, morphine, canned meat | `{item}` |
| `head/` (1 553), `body/` | helmets/caps (tag `armor`, entity = wearable model), radios, backpacks, body armour | `{item}` / `pattern heavy_headgear` |
| `special/` | binocular (a `weapon_bullet` with `filling "light"`, tags `field_glass visor`), `pickaxe` (tag `trench`), `repair_kit`, `mine_detector`, kits (`barbwire_kit`, `sandbag_kit`, `hedgehog_kit` – tag `fortification`), `human` (carried corpse), mission items | |
| `capacity/`, `content/` | containers (barrel, can, ammo boxes) and what fills them (`fuel`, `diesel`, `water`, `drug`, `fire`, `liquid`) | |

## Root block types

`{weapon_bullet}` any projectile weapon (incl. cannon, mortar, binocular), `{weapon_throwing}` hand thrower, `{weapon_bombing}` aircraft bomb racks, `{bullet}` an ammo item, `{item}` any other inventory item. Engine also knows `weapon_flame`, `weapon_launcher`.

## Weapon keywords (verified from files; comments in the stock files explain most)

| Keyword | Meaning |
|---|---|
| `{filling "ammo tags" N}` | What ammo it takes and magazine size. `{fillingVisible "rocket"}` shows loaded round. `{ammoLocked}` single-use (Panzerfaust). `{preloaded}` spawns loaded. |
| `{range A B}` or `{aimRange A}{maxRange B}` | A = max range at which **AI** opens fire, B = max range for a directly controlled unit (m). `{minRange N}` minimum. `{unlimitedRangeTPC 0/1}` whether direct control ignores max range. |
| `{FiringTimeout T D}` | AI pause between bursts: T ± D seconds. Scaled by difficulty `firing_timeout`; for throwing/rocket weapons by `grenade_timeout`. `{FiringTimeoutDistanceFactor {rangeFraction multiplier} …}` shortens it at close range. |
| `{burst {short n ±r} {long n ±r} {rangeKoef k}}` | AI burst length: `long` when target closer than `k × aimRange`, else `short`. |
| `{recoveryTime s}` | time between shots (macro `("fire rate" rpm(N))`). `{rechargeTime s}` reload time (macro `("reload time" seconds(N))`). `{Automatic}`. |
| `{speed m/s}` `{gravity g}` | projectile velocity (macros `("velocity" mps(N))` apply ×0.70 for small arms, ×0.75 for guns) and drop. `{aimtype curved}` for mortars. |
| `{spreading R {SpreadPower p} {SpreadXYRatio r} {BurstAccuracy 100 95 …} {BurstRecoveryTime s} {radiusTable {dist radius} …}}` | dispersion. `BurstAccuracy` lists accuracy % per successive shot in a burst. `radiusTable` = spread radius (m) at distance. |
| `{AimingTolerance deg}` `{SpreadTolerance f}` | AI fires when aim error < deg and zeroing has reached fraction f. `{ZeroingAccuracy 0.9 0.8 …}` accuracy gain per aimed shot at same target. `{RelaxationTime s}`. `{LockFireDistanceTime s}`. |
| `{healthDamage N}` (macro `("human health" damage(N))`) | damage to humans before the ballistic `{curve "name"}` (see `set/ballistics.set`: distance fraction → damage multiplier). Human has 100 HP. |
| `{projectileDamageTable {dist mm} …}` (macro `("penetration" args …)`) | armour penetration in mm at distances (m). Small-arms table distances 20/100/155/250/400; gun macros `penetration`, `penetration_short/medium/long` take `a b c d e` = pen at 30/100/155/205/250 m. |
| `{minimumDamageModifier N}` (macro `("armor health" damage(N))`) | damage dealt to vehicle component HP on penetration (`set/component.set` has the HP pools). |
| `{parameters "type" …}` | per-ammo-type overrides (`ap`, `apcr`, `he`, `heat`, `sm`, `wp`, `clip`, …). |
| `{overmatchSlope}`, `{overmatchCalibre}`, `{OvermatchDamping}`, `{RicochetEnergyDamping}`, `{DisableRicochet}` | slope/overmatch/ricochet model for armour hits. |
| `{calibre mm}` `{mass kg}` `{entity "model"}` `{foresight "bone"}` | misc. |
| `{fireSound "path/"}` `{fireSoundClose}` `{reloadSound}` `{clickSound}` | sound keys (see doc 51). |
| `{cursor}` `{cursorReloading}` `{crosshair}` `{thirdpersonparams inherit "human default"}` | UI / direct control. |
| `{states {reload "reload"} {fire "fire"} {aim "aim"} {can_aim "can-aim"} …}` | which human FSM requests the weapon uses (bazooka: `fire-bazooka`; rifle grenade: `fire-rgrenade`; thrower: `aim-thrower`). |
| `{special {mode aim} {PrepareTime s} {accuracy x} {damage x}}` | the special action: `aim` = aimed shot (snipers), `detonate` = cook/timer (grenades, charges), `{throw_off}`. |
| `{SyncedProjectiles 0/1}` | MP visual sync. |
| `{inventory {size W H} {weight N} {fsm "belt"} {link_bone "gun_back"} {block N} {noView}}` | grid size in soldier inventory (soldier box is 8×12), stack size (`block`), carry animation set, where it hangs on the body. |

### Common weapon tags
`weapon`, `bullet`, `rifle`, `smg`, `pistol`, `mgun` (+`mgun_light`/`mgun_medium`), `hmgun`, `sniper`, `at_rifle`, `rocketlauncher`, `grenadelauncher`, `flame_thrower`, `mrl`, `gun`, `tank_gun`, `build_in` (mounted, not carryable), `to_hand`, `mountable`, `bolt_action`, `auto_eject`, `shoot_walking` / `shoot_walking_ai` / `shoot_walking_manual` (may fire while moving: anyone / AI / direct control), `cannot_lie`, `silenced`, `ap`, `fg`.
The **AI target selector** is picked by "unit type + current weapon tag" (`human` + `bullet` / `rocketlauncher` / `at_rifle` / `ap` / `fg`), see doc 11.

### Ammo tags (these are what `set/target/ammo.set` matches)
`small_arms`, `hmgun`, `ptr`, `zenite` (autocannon AP), `auto` + `all_he`, `shell` + (`std_ap` | `hv_ap` | `all_he` | `heat_low` | `heat_medium` | `heat_high` | `wp` | `arty`), calibre buckets `20to25 37to47 50to57 75to76 88to105 122to128 150to152`, `mortar` (+`big`), `rifle_grenade`, `rifle_grenade_at`, `rocketlauncher` ammo, `rocketselector`, `flame`, `light` (binocular), `grenade` + (`fg` | `at` | `ic` | `smoke`), `glass ic` (Ampulomet), `dynamite`, `sharp_edge`.
Other item tags: `stackable`, `dropboxed`, `distributable` (auto-shared when squads resupply), `itemin1hand` / `itemin2hands` / `smallitemin1hand`, `no_throw`, `nokeep`, `keepEntity`, `pierce`, `sizeN` (explosion fx size), `armor`, `bandage`, `fortification`, `trench`, `field_glass`, `visor`.

## Small arms quick reference (pattern defaults)

| Class | AI range | Human dmg | FiringTimeout | Curve | Notes |
|---|---|---|---|---|---|
| rifle (bolt) | from macros `k98_rate`/`mosin_rate`… (range 120) | 70 (rifle.pattern has none → presets) | 2.5–4 s ±0.5 | `bullet` | `SpreadTolerance 0.05` |
| semi/auto rifle | 120 | 70 | 2.0 ±0.5 | `autorifle` | `burst long 1–3` |
| assault rifle / carbine | 100 | 65 | 1.5 ±0.5 | `assaultrifle` | |
| sniper | 130 | 100 | 3.5 ±0.5 | `bullet_sniper` | aimed shot special: 4.5 s prepare, ×2.25 accuracy, ×5 damage |
| SMG | 80 | 55 | 2.0 ±0.5 | `bullet_smg` | `burst short 4±1 / long 6±2` |
| pistol | 70 | 60 | 1.0 ±0.5 | `bullet_pistol` | |
| MG | per file (~120) | 80 | per presets | `bullet_mg` | bursts 3–7 (bipod), 10–20 `burst_stand` |
| HMG | 140 | 180 | 1.5 ±0.5 | `bullet_hmg` | armour dmg 13 |
| AT rifle | 120 | 160 | 3.5 ±0.5 | — | pen e.g. PTRD 43/40/35 mm |
| rifle grenade | 80 (HE) / 60 (HEAT) | 350 | — | `gun_std` | HE blast energy 1.1 area 0.75–7.5 |
| rocket launcher | 40–70 | 500 | 11 ±3 (× `grenade_timeout`) | `gun_std` | tag `cannot_lie` |
| flamethrower | 40 | fire | 0.8 ±0.2 | — | `minRange 3` |
| binocular | 200 | — | — | — | counts as a weapon with ammo `light` |

`set/ballistics.set` curves: each row `{rangeFraction damageMultiplier}`; e.g. `bullet` ×3.6 at 5 % range, ×1.0 at 33 %, ×0.27 at 100 %, ×0.18 at 200 %.

## Grenades and throwables

Chain: `throwable.pattern` (`{item}`, tags `missile smallitemin1hand throwable`, fsm `belt`, mass 1, `throw spreading 0.3`) → category pattern → grenade file.

| Pattern | Tag | Throw | Blast (energy / area inner–outer m) | Special |
|---|---|---|---|---|
| `anti-personnel.pattern` | `fg` | range 20.7 (≈22 m in game), angle 45, spreading 0.1 | 1.1 / 3–6 | `PrepareTime 4.75`, `mode detonate` (timed fuse, can be cooked), `possibleDamageRadius 1` |
| `anti-personnel_contact.pattern` | `fg` | 19.7 | 1.1 / 3–5 | impact fuse |
| `anti-tank.pattern` | `at` | 16, angle 80, `constantSpeed 13.5` | per file | |
| `smoke.pattern` | (file adds `smoke`) | 23.7 | none | cursor `grenade_sm` |
| `explosive.pattern` (dynamite etc.) | `grenade dynamite size4` | 6.2, angle 60 | 15 / 3–8 + 1.7 / 8–12 | `PrepareTime 8` |

Per-grenade overrides: F1/Mk2/M32/No36M add blast 0.70–0.75 / 4–10 and `PrepareTime 4` (M32 5.5, RGD-33 3.6); M24 and RGD-33 throw 24.7 m; M24 smoke 28.7 m; molotov range 8 m with tags `ic ap fire at`; Hafthohlladung/Geballte Ladung use a shaped first blast layer (energy 14 → ≈140 mm pen).
AP list: `f1 m24 m24_splinter m32 m32_stick m36 mk2 no36m no36m_early no69 rgd33`. AT list: `hafthohlladung m24_geballteladung m32_satchel m7 molotov_bundle_fin molotov_cocktail molotov_cocktail_fin no73 no74 no75 no76_ic no82 pwm_l rpg40 rpg43`. Smoke list: `anm8_smoke m15_wp m24_smoke m42_wp m43_smoke nbk39 nbks no77_wp no8_smoke rdg1_smoke svkkr_pm` (+ `*_supplies` variants that call supply drops).

`thrower.hand`: `{weapon_throwing {AimingTolerance 3} {aimRange 30} {gravity 1} {filling "throwable"} …}` – no FiringTimeout of its own (engine default × difficulty `grenade_timeout`).
Grenade behaviour scripts (fuse markers, smoke timing 85–145 s, molotov fire, magnetic AT, detonation on bullet hit): `set/interaction_entity/grenade.inc` (doc 17).

## Cannons and shells

- `gun.pattern`: defaults incl. every `{parameters "<shelltype>"}` block; `aimRange 15 / maxRange 25` placeholders, human damage 2500.
- A gun file sets `{filling "bulletger_75_l43"}` (matches all shell files with that prefix), a range macro (`("range_200")`), `calibre`, reload, velocities per shell class, `("armor health" damage(N))`, penetration tables per shell type and an accuracy macro (`accuracy_direct`, `accuracy_indirect`, … with `r1` = quality, lower is better).
- Guns may inherit from another gun: `{from "76mm_f34" …}`.
- Shell file: `{from "pattern <type>" {tag "shell size2 75to76"} {entity} {mass} {view …{tail tracer}} ("he_level_2" weight(kg) filler(kg))}`. Blast macros `he_level_1 … he_level_8`, `rocket_level_2…7`, `wp`, `smoke_blast` are in `set/blast.inc` (formulae of shell weight and filler → energy + up to three blast layers); `ap_blast`, `apcr_blast`, `he_auto_blast`, `heat_*_blast` in `shell/.presets`.
- Blast → human damage: `set/damage.set` `blast_to_health_scale` (blast energy → fraction; ×125 × difficulty `translate_damage` 5).

## Mines / charges
AT mine pattern: 3 blast layers (9 / 0.5–0.75, 3 / 2–3, 1 / 6–8), tags `antitank at_mine`. AP mines tag `antipersonnel`. Mines are entity type `mine` (`properties/stuff_mine.ext`), limits in `set/entitymanager.set`.

## How to add or change an item (verified pattern)
1. Put the new/changed file at the same VFS path inside the mod: `mods/<Mod>/resource/set/stuff/...`. A changed copy of a stock file fully replaces it; a new file name adds an item.
2. Give soldiers the item in their breed `{inventory}` (doc 13) or via mission script `inventory` action (doc 41).
3. For the AI to use a new ammo/grenade type it must carry a tag that appears in `set/target/ammo.set` for the wanted target class.
4. An item needs a matching entity (`{entity "name"}` → `entity/inventory/...`); reuse an existing entity name to avoid needing art.

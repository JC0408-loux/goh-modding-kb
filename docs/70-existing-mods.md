# 70 — Mods already built (design, status, lessons)

Build scripts are in `mods/<Name>/build.ps1` of this repo; the working copies live in `%USERPROFILE%\Documents\GoH_<Name>\` (originally `C:\Users\Jeffrey\Documents\`) (`src\build.ps1` → `mod\<Name>\`). Built mod folders contain patched copies of stock files and are deliberately not in the repo.

## GrenadeAI v0.1 (2026-11-14) — infantry throw frag grenades more often and more sensibly

Pure data mod, no scripting. Status: **built and diffed against stock, not yet tested in game.**

| # | File | Change | Purpose | Switch / parameter |
|---|---|---|---|---|
| 1 | `set/target/ammo.set` | `"grenade fg"` moved to 2nd place (after flame) in `human` and `human in_bush` (stock: only `human in_cover` has it there) | grenades are also used against infantry in the open when in throw range | — |
| 2 | `set/difficulty/easy|normal|hard|heroic.dl` | `grenade_timeout` 0.50 → 0.25 in `{ally}` and `{player}` blocks | player-side soldiers throw again sooner; enemy unchanged (easy enemy stays 1.5) | `-PlayerGrenadeTimeout` |
| 2b | `set/difficulty/multiplayer.dl` | `grenade_timeout 0.35` added to `{any}` | MP has no per-side blocks | `-MpGrenadeTimeout` |
| 3 | `set/stuff/grenade/anti-personnel.pattern`, `anti-personnel_contact.pattern`, `m24.grenade`, `rgd33.grenade` | throw range +3 m (20.7→23.7, 19.7→22.7, 24.7→27.7) | more targets fall inside throw range | `-RangeBonus`, `-NoRange` |
| 4 | `set/stuff/thrower.hand` | `{minRange 6.0}` added | no point-blank throws that hurt the thrower. Key is syntactically valid (`thrower_v` uses it); effect on AI unverified | `-MinRange`, `-NoMinRange` |
| 5 | `properties/human.ext` | `bomb/detect_grenades` 5→8, `bomb/detect_explosives` 7→9, `weapon/change_time` 5→3 | react to grenades earlier, switch back to rifle sooner. Affects **all** humans incl. enemy | `-NoBrain`, `-Detect*`, `-WeaponChangeTime` |

Things to watch when testing: grenades thrown at targets in the open (expected), self-damage, soldiers dumping all grenades in the first contact, manual close-range throws blocked by `minRange`.
Why not other levers: `check_grenade` would stop throws at targets in the open; there is no probability knob; smoke is absent from `ammo.set` (native AI never throws smoke).
Ideas not done: more grenades per breed (mass-patch `{item "… grenade" …}` lines in `set/breed/mp/**`), scripted situational throws via mission script (doc 41 "Forced throw").

## SquadAI (v0.3–0.9, October 2026) — Conquest: the player's soldiers fight by themselves

Mission-script mod for Conquest (`campaign_capture_the_flag`). Generates: `map/multi/dcg_script.inc` (stock + `aimod/*` triggers), `dcg_vars.inc` (stock + `aimod_*` variables), every `map/multi/dcg_*/campaign_capture_the_flag.mi` (stock + ring zones around each flag, events, waypoints), `script/multiplayer/modes/conquest.lua` (stock + flag-ownership publisher). Variants: `SquadAI` and `SquadAI_debug` (on-screen `timer` messages).

Design (trigger groups in `build.ps1`):
1. `aimod/rank_init`, `aimod/xp_combat` — every player soldier gets a rank tag `aimod_r0..r3`; soldiers who see enemies are promoted over time. Rank only changes aggressiveness (`advance_ratio`).
2. `aimod/move` — one loop every 45 s for the whole army: soldiers not on cooldown are ordered (`action move`) to the nearest flag that still needs capturing. Flag ownership comes from Lua (`aimod_fNm` vars); "nearest" comes from ring zones `aimod_f<i>_<k>` (radii 400/900/1700/3200/12000 units) around each flag.
3. Local superiority — per flag compare enemies inside the flag zone with own soldiers within ring 3; hold and fight while weaker than 2:1, assault when stronger or after 6 rounds (vars `aimod_holdN`).
4. `aimod/handoff_on|off`, `aimod/flip`, `aimod/find_cmd`, `aimod/ai_refresh`, `aimod/release_*` — the **AI-mode switch**: raising a binocular toggles event `aimod_on`; when on, free soldiers get `actor_state {control AI}`; commanders (binocular carriers, tag `aimod_cmd`), medics and anyone inside a vehicle stay with the player; AI control is re-asserted every 45 s.
5. `aimod/smoke`, `aimod/smoke_f` — contact smoke (enemy within 50 m) and assault smoke at a flag, 40 s army-wide cooldown, using the stock `inventory take smoke` + `actor_fire` pattern.
6. `aimod/arty_`, `aimod/atgun_` — support fire for own mortars/AT guns found by `sq_*` props (switch `-NoSupport`; prop selectors with `actor_fire` unverified).
7. `aimod/trench_f` — engineers near an uncaptured flag get a trench + barbed wire spawned on our side (per-map generated waypoints).
8. `aimod/shell_f` — explosion signal near a flag → soldiers in rings 1–3 go to cover/prone for 12 s.
9. `aimod/speed_flip` — commander going prone cycles `game_speed` normal → fast → very_fast (`-NoSpeed`).

Verified in game: overriding `dcg_script.inc` / `dcg_vars.inc` / `conquest.lua` / `.mi`; `inventory` condition (binocular toggle); `actor_state {control AI}`; `action move` to a tagged flag entity; `timer {title}` as debug text; events declared in `{Helpers}` and toggled with the `event` action; `set_i` with `=`; `while` + `if`; selector `sort` + `amount`; `see_actors` tag pairs; `entities` count conditions; Lua `QueryScene` and `SetVar`.
Verified **not** working: `message` action; `actor_to_cover` on groups spread wider than ~300 units or where no authored covers exist (workaround: one soldier at a time via `while`); `actor_state` fields `waypoint_only` / `hold_position` / `return_fire`.
Open problem (2026-10-24): role detection by inventory (`pickaxe` = engineer, tent kit = medic) appears to see only items in hands, so the trench trigger never fires. Options offered to the user: (A) manual marker, (B) more item guesses, (C) trench by approach only. No decision yet.
User requirements that came out of testing: the AI must not override the player's orders; commanders must always stay under player control; ideas from real tactics (bounding overwatch, assault groups with sappers and smoke, defence in depth) were proposed and await the user's choice.

## Conventions shared by both mods
- Tag/variable/trigger prefix per mod (`aimod_`, `aimod/`), comment marker `; GrenadeAI` on every changed line.
- `mod.info` min/max version `1.067`.
- A Traditional Chinese README next to the mod with install steps, what changed, test checklist, known unverified points.

# 41 — Mission script reference (triggers, conditions, selectors, actions)

The mission script is the **only place where per-unit, situation-dependent logic can run** (give orders, tag units, force a grenade throw, spawn things, react to who sees whom). It is SDL inside a `.mi` file's `{Helpers {triggers …}}`, usually via shared `.inc` files (doc 40).

Sources for this page: the engine command registry `set/registry/command.reg`, a machine survey of **all 445 mission files** in the game (field names, value vocabularies and usage counts → full table in `index/catalogs/mission_script_schema.tsv`), the exe string table, and in-game tests done for the SquadAI mod (marked ✔ verified / ✘ verified not working).

## Trigger anatomy

```
{"folder/name"                       ; trigger name; "/" only groups it in the editor. {## "name" …} = disabled
   {disabled}                        ; optional: does not start by itself
   {condition
      {type 1}                       ; (editor field)
      {expression "1 & 2 & !3"}      ; optional boolean expression over numbered terms; default = AND of all
      {terms
         {"1.cmp_i"  {var "user_is_defender$"} {op "=="} {value 1}}
         {"2.entities" {selector …} {count {op ">"} {value 3}}}
         {"3.event"  {id "dcg"}}
      }
   }
   {actions
      {"delay" {time 0.5}}
      {"entity_state" {selector …} {tag_add foo}}
      {"trigger" {name "folder/name"}}        ; re-arm itself = loop
   }
}
```
- A trigger fires **once** when its condition becomes true; to repeat it, its last action re-triggers itself (`{"trigger" {name "self"}}`), usually after a `delay`.
- Actions run sequentially; `delay` yields. Several triggers run concurrently.
- A trigger with a short-form condition also exists: `{condition {type cmp_i} {var "x$"} {op "=="} {value 1}}` (used inside `if` / `case` / `while`).

## Condition terms (name = `"<n>.<type>"`)

| Type (uses) | Fields | Meaning |
|---|---|---|
| `event` (14 870) | `{id "name"}` | Event flag is set. Events must be declared in `{Helpers {event "name"}}` ✔. Set/reset with the `event` action. Engine-raised ids include `gamestart`. |
| `entities` (2 908) | `{selector …}` `{count {op ">"} {value N}}` | Number of entities matching the selector. Without `count`: at least one. ✔ |
| `cmp_i` (1 848) | `{var "name$"} {op "=="} {value N}` | Integer variable compare. Ops seen: `== != > >= << <<=` (`<<` is "less than"; a single `<` is not used). Variables are written with a trailing `$` when referenced. |
| `mission_option` (824), `difficulty` (43) | | Lobby option / difficulty checks. |
| `task` (679) | `{name} {state shown|complete|failed}` | Objective state (single player). |
| `signal` (610) | `{zone "z"} {signals "shot injure explosion mandie"}` | A noise/event signal happened inside a zone. Signal names: `shot`, `injure`, `explosion`, `mandie` (+ entity scripts can raise `{signal hit 5}`). ("explosion" usage in SquadAI was inferred from here.) |
| `see_actors` (493) | `{selector A} {enemy B} {distance {mode near_than} {meters N}} {detection visible|located} {tag {"tag pair"} {"for selector" tagA} {"for enemy" tagB}}` | Some unit of A sees some unit of B within N **metres**; optionally tags the seer and the seen ✔. This is the main "contact" sensor. |
| `see_enemy` (84) | `{selector}` | Selector units see any enemy. |
| `trigger` (259) | `{name "t"}` | Another trigger has fired. |
| `near` (234) | `{units selA} {near_to selB} {distance N}` | Any A within N **engine units** (20 = 1 m) of any B ✔. |
| `inventory` (21) | `{selector} {item "name or tag"}` | Unit has item ✔ (probably only counts the item when it is held/equipped — binocular toggle worked, pickaxe/tent detection did not). |
| `rand` | `{type rand} {value 0.33}` | Random chance (short form). |
| `reinforcements_score`, `camera`, `altitude`, `crew`, `linked` | | rare |

## Selectors (who an action/condition applies to)

Two syntaxes, selected by `{source …}`:

**Simple** (`source standart` – sic – or omitted): flat filters, all ANDed
```
{selector {source standart} {ignore_captured_by_user 0} {tag foo} {type human|tank|vehicle} {state operatable} {zone "fpc1"} {player 2} {amount 1} {mids 17 30} {relation ally|enemy}}
```
**Advanced** (`source advanced`): set algebra
```
{selector {source advanced} {ignore_captured_by_user 0}
   {group
      {select  {tag {tag smk_}} | {zone {zone "gamezone"}} | {squad …} | {mids …} | {inventory_items …}}   ; start set
      {include {state {state operatable}} {prop {prop human}} {tag {tag x}} {zone …} {player …} {team …} {relation …} {with_item …} {cover …} {broken_components …}}   ; must ALSO match
      {exclude {state {state linked}} {tag {tag _lua_mi}} …}                                                ; must NOT match
   }
   {sort {type entity} {entity {tag ai_smoke}}}     ; order by distance to nearest entity matching…   ({type waypoint} {wpid N}; {type shuffle}; {mode farthest})
   {amount 2}                                        ; keep first N  → "the 2 nearest"  ✔
}
```
- `ignore_captured_by_user 0` = also affect units the human is controlling directly; `1` = leave directly-controlled units alone ✔.
- Other sources: `current` (the unit executing a waypoint's commands), `waypoint`.
- **State words** (complete set seen): `operatable`, `not operatable`, `dead`, `not dead`, `inactive`, `inhabited`, `not inhabited`, `linked` (inside a vehicle/attached), `user_control`, `moveable`, `not moveable`, `hidden`, `broken`, `destroyed`, `work`, `chassis_work`, `trailing`; plus stance words accepted by the engine: `standing`, `squatting`, `lying`, `swimming`, `in_cover` ✔.
- `prop` values = entity props (`human`, `vehicle`, `tank`, `car`, `cannon`, …). `type` is the coarse class.
- Built-in tags: `_user` (belongs to a human player), `_animal`. Built-in zones: `global`; maps define `gamezone`, `fpcN`.
- Roles cannot be selected directly (no "engineer" state); use props, `with_item`, tags you set at spawn, or breed-specific unit tags.

## Actions — complete command list (`command.reg`) with fields

Counts = occurrences in all stock missions (rough guide to how proven a command is).

### Flow control
| Action | Fields |
|---|---|
| `delay` (101 411) | `{time s}` |
| `switch` (20 897) | `{"case" {condition …} <actions>} … {"default" <actions>}` – first matching case runs ✔ |
| `if` (3 839) | `{condition …} <actions>` (also `{loop N}`) ✔ |
| `while` (256) | `{condition …} <actions>` ✔ |
| `loop` (1 412) | repeat body |
| `trigger` (18 268) | `{name "t"}` start/re-arm a trigger; `{on}` |
| `event` (10 751) | `{event "name"} {mode set|reset|toggle} {delay s}` ✔ |
| `set_i` (14 163) | `{var "name$"} {op "="|"+"|"-"} {value N}` ✔ |
| `call` (22) | `{function "fname"}` runs a `{functions}` entry; `{mode on|off}` |
| `thread`, `select`, `con` (`{text "debug"}` console print), `wait` (`{time s}`), `autosave`, `rt_function` (`{selector} {call AniPlay|…}`) | |

### Unit orders and state
| Action | Fields (values seen) |
|---|---|
| `actor_state` (14 505) | `{selector}` + any of: `{control AI|user}` (**AI = hand soldiers to the engine AI: they seek cover and fight on their own; the player can still order them** ✔), `{fire_mode open|hold|return}`, `{move_mode free|hold|zone}`, `{move_radius N}`, `{movement {speed slow|fast|assault|sneak} {type normal|squat|crawl} {forward on|off} {backward on|off} {speed_kph N} {max_speed_kph N}}`, `{ai_move {mode enable|disable} {enable_on "injure enemy"}}`, `{ai {advance_ratio X} {retreat_ratio Y} {no_advance on|off} {no_retreat on|off} {make_enemies_forget}}`, `{weapon_prepare on|off}`, `{drop "orders" | "orders sensor senseless" | "senseless"}`, `{human …}`, `{cannon fire|move|trailing}`. ✘ fields that do **not** exist: `waypoint_only`, `hold_position`, `return_fire`. |
| `action` (13 539) | `{selector} {action move|advance|attack|rotate} {target <selector-like: {tag x} {amount 1} {sort …} {zone …}>} {drop orders}` – order units toward a target entity ✔ (`move` to a tagged entity verified). Waypoint form: `{waypoint "N"} {type start|resume|suspend} {approach "force" | "safe teleport" | "teleport & rotate"} {make_squad} {clone}`. |
| `actor_to_waypoint` (1 125), `squad_to_waypoint`, `waypoint` (32 285) | `{selector} {waypoint "N"} {approach …} {drop …}` |
| `actor_to_cover` (1 640) | `{selector} {mode density|random} {density N} {covers "cover_tag"}` – sends units to **pre-authored** cover points. ✘ fails on groups spread wider than ~300 units and on maps/areas without authored covers. |
| `actor_fire` (443) | `{selector} {drop "orders sensor senseless"} {deviate} {attack enemies|position} {enemies <selector-like>} or {waypoint N} {interval s} {time s} {burst_mode once|short|long} {cheating} {only_weapon}` – force fire at targets with whatever is **in hands**. With a grenade taken into hands first this is how scripts throw grenades/smoke ✔ (pattern below). |
| `actor_watch`, `air_attack` (`{selector} {enemies} {attack_altitude} {waypoint_to_attack} {count}`), `air_state` | |
| `board` (148) / `emit` (276) | `{selector} {vehicle <sel>} [{place x}]` / `{selector} {mode crew|passengers} {waypoint N} {drop …}` |
| `ables` (744) | `{selector} {add "select minimap emit_on_attack …"} {remove "personage talk …"}` |
| `animation` (1 301), `talk` (1 917: `{selector} {text "loc/key"}` or `{say "attack"}`), `actor_component` (`{selector} {component gun} {state broken|destroyed|work}`), `throw_off`, `mine` / `mine_state` (`{selector} {miner N} {action arm}`), `player` (`{selector} {player N} {operation set|mask_set}` change owner), `autoassign` | |
| `squad_create` (85) / `squad_dismiss` (84) | `{selector} {name "s"}` / `{squad "s"}`; also `squad`, `squad_state`, `squad_spread` |

### Entities
| Action | Fields |
|---|---|
| `entity_state` (26 988) | `{selector} {tag_add x} {tag_remove y} {inactive on|off} {discovered on|off} {impregnability full|harmless|disabled}` ✔ tags are the script's memory per unit |
| `inventory` (216) | `{selector} {action add|remove|take|fuel} {item "name or tag"} {amount N}` – `take` = put the item **into the hands** ✔ (`{item "smoke"}` matches any item with tag smoke; `grenade`, `m24`…) |
| `spawn` (645) | `{entity "name"} {waypoint "N"} {disable_random_spawn_position}` – spawns an entity (not a soldier with breed) at a waypoint; entity then usually moved with `placement` |
| `placement` (3 575) | `{selector} {target <sel>}` or `{target_waypoint N}`, `{clone}` – teleport/place |
| `delete` (1 853) | `{selector}` |
| `effect` (465) | `{selector} {effect smoke_screen|leave_unit|start|takeoff_load}` (vehicle smoke launcher etc.) |
| `linker` (112) | `{selector} {entities <sel>} {action unlink}` / `{place}` tow/attach |
| `inactive`, `animate`, `tag`, `rail_link_state` | |

### Scene / UI
`timer` (`{time s} {title "loc/key"} {hide}` – shows a countdown with a title; ✔ usable as on-screen debug text), `objective_progress` (`{title} {set N} {add N}`), `task`, `reinforcement` (`{operation show|hide|score_add|score_total} {name} {score}`), `environment` (`{name "dynamic_campaign/winter/clear/morning_1"} {time s} {apply}`), `music` (`{start "/music/x.wav"} {fade s} {volume game} {stop_all}`), `mission_music`, `sound` (`{name "path"} [{waypoint N}]`), `fade`, `scenario` (cut-scene), `camera_follow_bone`, `follow_animation`, `set_clip`, `interface`, `achievement`, `gameover` (`{result win|loose} {message}`), `gamestatus`, `fog_in_zone`, `fog_mode`, `game_speed` (`{mode normal|very_slow}`), `store_units` / `load_units`, `third_person_control`, `manual_lock`, `entity_manager`.
✘ There is **no `message` action** (verified); use `timer {title}` or `talk`.

## Proven recipes

**Forced throw (stock `ai/ai_flag_smoke`)** – condition: `see_actors` (bot units tagged `smk_` see player units within 140 m, tagging seers `ai_smoke` and seen `smk_target`); actions: pick the 2 nearest seers (`sort` + `amount 2`), `tag_add _lua_mi` (so Lua stops ordering them), `{"inventory" {selector {tag ai_smoke} {type human} {state "not dead"}} {action take} {item "smoke"}}`, delay 0.5, `{"actor_fire" {selector …} {drop "orders sensor senseless"} {deviate} {enemies {tag smk_target}} {interval 0} {time 0} {burst_mode once}}`, delay 2, `actor_state {drop orders} {fire_mode open} {move_mode free} {ai_move {mode enable}} {ai {advance_ratio 1}}`, clean tags, delay 110, re-trigger. The same pattern with `{item "grenade"}` (or a specific grenade name) forces a frag throw.

**Tag-pair contact loop** – `see_actors … {tag {"tag pair"} {"for selector" A} {"for enemy" B}}` → act on `{tag A}` and `{tag B}` → remove both tags → `delay` → `trigger` self.

**Count units in a zone** – `{"N.entities" {selector {source advanced} {group {select {zone {zone "ring1"}}} {include {tag {tag mine}} {state {state operatable}}}}} {count {op ">"} {value 4}}}`.

**Nearest-first** – selector `{sort {type entity} {entity {tag flagX}}} {amount N}` ✔.

**Give soldiers to engine AI but keep them playable** – `actor_state {selector …} {control AI} {fire_mode open} {ai_move {mode enable}} {ai {advance_ratio 1} {retreat_ratio 5}}` ✔.

**Lua → script** – Lua `BotApi.Scene:SetVar("x", n)`; script `cmp_i {var "x$"}`; variable must be declared in `{vars}` (`dcg_vars.inc`: `{"x"}`) ✔.

## Limits (verified)
- Scripts cannot read *why* a unit moves: there is no condition for "is executing a player order", so periodic scripted orders can override the player's (mitigate with cooldown tags and `ignore_captured_by_user 1`).
- No arithmetic beyond `set_i` `= + -`, no distances/positions as values, no per-unit variables (use tags).
- Cover exists only where the map has cover points; trenches/sandbags must be spawned as entities.
- Parse errors show a dialog with file and line at map load; `game.log` is empty on this machine.

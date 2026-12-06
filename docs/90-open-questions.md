# 90 — Open questions and unverified points

Everything in `docs/` that was read from game files is fact about v1.067. The items below are **interpretations or behaviours not yet confirmed in game**. When a mod depends on one, give it an off-switch and ask the user to test that point specifically. Update this page when something gets confirmed.

## Data semantics
1. **Breed item counts** `{item "X" N M}` with fractional numbers (`2.25 0.5`): read as "N ± M, rounded". Not confirmed. A test breed with `{item "f1 grenade" 5 0}` vs `{item "f1 grenade" 5 3}` would settle it.
2. **`minRange` on `thrower.hand`**: accepted syntax (used by `thrower_v`), but whether the AI's grenade decision honours it is untested (GrenadeAI change 4).
3. **`check_grenade`** flag in `ammo.set`: documented in the file header, unused in stock; real behaviour unseen.
4. **`grenade_timeout`** also scales rocket-launcher `FiringTimeout` (comment in `bazooka/rpg_weapon.pattern`); the thrower itself has no explicit `FiringTimeout`, so the base interval is an engine default of unknown length.
5. **`inventory` condition / `with_item` selector**: seem to match only items held in hands (binocular works when raised; pickaxe/tent kit detection failed). Whether `inventory_items` select or `entity_stuff` include can see the whole inventory is untested.
6. **Dynamic cover**: exe has `g_coverGridSize`, `v_coverCache`, cover type `terrain_lie`; maps contain thousands of authored cover points. Whether engine-AI soldiers (`control AI`) find cover where no points were authored is unclear (observed: they do seek cover on Conquest maps, which are densely authored).
7. **`signal` condition names**: `shot`, `injure`, `explosion`, `mandie` taken from stock missions; SquadAI's shelling reaction uses `explosion` and was not conclusively confirmed.
8. **`game_speed` modes**: `normal`, `very_slow` seen in stock missions; `slow`, `fast`, `very_fast` assumed.
9. **`actor_fire` with prop-based selectors on guns/mortars** (SquadAI support fire): untested.
10. **Mission-script distances**: `near {distance}` in engine units (20 = 1 m) and `see_actors {meters}` in metres — the unit scale is stated in `level_of_detail.inc` and matches stock usage, but SquadAI's trench offsets (1300 units ≈ 65 m) were never visually confirmed.
11. **Lua `QueryScene` cost / interval** semantics (second argument in seconds) inferred from stock usage.
12. **Console**: listed console variables are from the exe; whether the retail game exposes the console outside the editor is unknown.
13. **Mod load order / conflicts** when two enabled mods replace the same file: not tested.

## Areas surveyed only at overview level
- UI XML layout schema details (widget attributes); `interface/layout/LayoutSchema.xsd` is not in the paks.
- `.mdl` (model tree) and `.mtl` (material) file formats; `.ply/.vol/.anm/.ebm/.net` binary formats.
- `set/third_person/*.inc` per-vehicle sight definitions, `set/environment/*` parameters, `set/interaction_entity/tank/*` damage scripts (structure documented, individual values not).
- Frontlines / Battle Zones / Last Stand bot scripts (`modes/*.lua`) and their mission triggers (`bz_`, `am_`, `ev_` `.inc`): present in the schema catalog, not described in prose.
- Single-player campaign missions and DLC missions: only their syntax was harvested (schema catalog).
- Shaders, textures, sounds (binary assets): listed in `index/paks/` only.
- `map_editor(eng).pdf`: only skimmed.

## Machine / environment notes (this PC)
- Earlier survey machine: no Python, no 7-Zip, no `gh`, no `pdftoppm`. Current machine: Python 3.12 and the `um` CLI (universal-modder) are installed; git is not. Use PowerShell 5.1, Git Bash (`unzip`, `perl` with `Compress::Zlib`, `awk`).
- Git Bash `unzip`: `*` does not cross `/`; use `**`.
- Git has no global user identity configured; commits in this repo set it per command.
- Game log `Documents\my games\gates of hell\log\game.log` stays empty.
- User profile currently uses difficulty `easy`.

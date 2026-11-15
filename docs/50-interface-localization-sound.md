# 50 — Interface, localization, sound, editor manuals

## Interface (`interface/interface.pak`, VFS `/interface/`)

| Path | Content |
|---|---|
| `action/*.set` (66) | One file per unit action / command button: `advance aimed_shot airstrike attach attack attack_ground attack_melee bazooka_shot board burn call_ally cancel care climb collect cover detach drop emit engine_toggle examine flag_capture follow fortification fortify heal hide injection medic mine mine_ap mine_at mine_detection move plant pour_in pour_out put_dynamite reinforce repair rotate sandbag_vehicle select spread suppression_fire switch throw_ap_grenade throw_at_grenade throw_sk_grenade use wirecutter …`. Format: `{action {cursor "attack"} {fx "flashattack"} {item "throwable" "grenade" "fg"} {item_in_box} {button} {RequireSelect} {NotifySelect} {NotifyDoubleClick} {ShowCount} {AimEntities}}`. The `{item …}` tag list decides which inventory item the button consumes (`fg` = frag, `at`, `smoke`). |
| `layout/*.xml`, `layout/views/**`, `layout/components/**` (113 layouts) | Menus and HUD in an XML layout language (schema `LayoutSchema.xsd`, namespace `digitalmindsoft.eu/xmllayout`): `<Layout skin="…"><Content>` with panels `StackPanel FlowPanel DockPanel PercentPanel BackgroundPanel ScrollPane`, widgets `Text StaticText PictureDialog PictureButton MenuButton ListBox CheckBox Tab`, helpers `PreferredSize MinSize MaxSize Insets Children DialogRef Resource Sound Hint Visible Enable Ables TextStyle`. In-game HUD: `views/scene/**` (`GameMainBarView`, `GameHumanPanelView`, `GameVehiclePanelView`, `GameSquadView`, `GameUnitSpawnView`, `GameUnitReinforcementView`, `GamePointsView`, `GameCampaignPointsView`, `GameMessageAlert`); Conquest screens: `PageDynamicCampaign.xml`, `views/DynamicCampaign{Create,Map,Overview,ResearchTree,Result,PortraitsPanel}.xml`; mods UI: `views/ModManagerView.xml`. Widget ids (`id="img_portrait"`) are bound from code, so layouts can be restyled/re-arranged but not given new logic. |
| `profiles/default/keys.set` | Default key bindings: `{keys {"control_manual/toggle" {value KEY_E} {single}} …}` (direct control, camera, selection, orders). `options.set` default options, `mp_video_presets.set`; `profiles/safe/`. The live user copy is `Documents\my games\gates of hell\profiles\<id>\`. |
| `font/`, `skin/`, `editor/`, `text/readme.txt`, cursors | fonts (`.fnt/.font`), dialog skins, editor material lib |
| `interface/scene.pak` | HUD art: unit icons, portraits (`{portrait "ger_elite"}` in breeds), minimap icons – `.tga` + `.ebm` atlas descriptors |
| `interface/pages.pak` | menu page art |

Related data in `gamelogic.pak`: `set/interface.set` (HUD parameters), `set/panel_control/*.set` (which button sits where in the command panel), `set/registry/*_skin.reg`, `set/tips.set`.

## Localization (`localizations/<code>.pak`)

- `default.pak` = English **templates** `default/interface/text/**.pot` (362 files); `ch.pak` = Simplified Chinese `ch/interface/text/**.po` (395 files). Each has `localization.info`: `{language {code "ch"} {name "简体中文"} {steamLanguageCode "schinese"} {defaultChatChannel …}}`. This install has no Traditional Chinese pak.
- gettext format: `msgctxt "desc/weapon/mp28"` = the key the game looks up, `msgid "MP 28"` = English text, `msgstr "…"` = translation.
- Folders: `desc/` (`desc_weapon_<nation>`, `desc_ammo_*`, `desc_gear_*`, `desc_breed_*`, `desc_squad_*`, `desc_squad_<nation>_dcg_late`, `desc_vehicles_*`, `desc_squad_doctrines_*`, `doctrines*`), `dlg_*.pot` (UI: `dlg_ingame` e.g. `actionbar/speed`, `dlg_frontend`, `dlg_mp`, `dlg_mp_frontlines`, `dlg_workshop_tags`, `dlg_credits`), `mission/multi/**` and `mission/single/**` (per-mission texts; Conquest strings such as `mission/multi/dcg2_error01` used by `timer {title}`), `names/` (soldier names), `announcements/`, `editor.pot`, `info.pot`.
- Key conventions: items `desc/weapon/<item>`, `desc/ammo/<item>`; units/squads `desc/squad/...`; mission script texts are referenced by their key path.
- **Mods**: put `.po`/`.pot` files under `mods/<Mod>/localizations/<code>/interface/text/` (`default` for the fallback); they are merged into the VFS when the user plays in that language (template: `mods/template/localizations/{default,ru}/interface/text/main.po(t)`). A new item/unit without a key shows its raw name.

## Sound (`sound/*.pak`)

- Layout: every sound folder holds wav files and a `folder.set`: `{sound (include "\sound\defines.inc") ("Small-Arms_S3_close") {volume 2.0}}`. The folder path is the sound key used by game data (`{fireSound "smallarms/s3/d1/GER/K98k/"}` → `sound/weapon/shot/smallarms/s3/d1/GER/K98k/`; a random wav of the folder plays).
- `sound/defines.inc` (in `sound.pak`) defines the presets. Each preset sets `{loudness "class"}`, `{tag effects|emotions|speech|environment|default}` (volume group), optional `{volume x}`, and — important for gameplay — **`{signal shot N} {SignalPeriod s}`: the AI/"signal" radius of the sound** (small arms S1–S4 120/130/140/150, launcher 160; cannon and explosion presets have their own). This is the `shot`/`explosion` signal that mission-script `signal` conditions and unit hearing react to.
- Preset families: `Small-Arms_S1..S4_{3p,close,mid,far}`, `Launcher_S1/S2_*`, `Autocannon_*`, `Cannon_S1..S6_*`, `Explosion_S1..S6_{shockwave,close,mid,far}`, `Explosion-Auto_*`, `casing_*`, `crack_*` (bullet cracks), `projectile*`, `grenade`, `grenade_smoke`, `he_size1..5`, `ap_shell`, `auto_shell`, bombs, `hit_*` (ground, steel, wood, human…), `vehicle_engine*`, `vehicle_tracks/wheels/anims/overlays`, `talk`, `talk_low`, `inf_anims`, `walk`, `run`, `equip`, `recoil`, `environment`, `world`, `gui`.
- Distance layers in weapon paths: `3p` (direct control), `d1`/`d2`/`d3` (near/mid/far), `1p`, `int` (interior), `recoil`.
- Paks: `sound` (ui, human, common, `defines.inc`), `weapon`, `vehicle`, `detonation`, `talk` (12 470 voice wavs: `talk/<actor>/<language>/<phrase>/vN/`, see `set/talk.set`), `mission`, `world`; `music.pak` (`/music/*.wav`, used by mission `music` action).

## Editor manuals shipped with the game (`mods/tools/`)

`mission_editor(eng).pdf` (37 pages) and `map_editor(eng).pdf` (12 pages) describe the in-game editors (`call_to_arms_ed.exe`, also reachable in game). They are **inherited from an older engine generation** and partly outdated: they list a `message` command and `actor_state` fields `return_fire`, `hold_position`, `hide_mode`, `waypoint_only` that the current engine rejects (tested). Still-valid content:
- Editor modes (keys 1–9): view, entity, group, waypoint, zone, triggers, camera, covers, environment. Diplomacy matrix: enemy / neutral / ally (allies share vision).
- Entity properties: `mid` (unique id), ables (`sensible crew select collect examine repair drop talk fight boom`), `brain/control` (AI or user), breed editor for humans.
- Waypoints: links with weights (probability of taking a branch), per-waypoint commands executed by arriving units, per-branch unit filters by mid/tag.
- Zones: circle or **convex** polygon (concave polygons make conditions misbehave).
- Triggers: name with `group/name`, conditions + logical expression + commands; no condition = fires at mission start. Events and named selections are declared in "Helper" lists.
- Selector semantics: all given fields must match; `state` meanings (`dead`/`not dead` for humans, `operatable` = working vehicle with living crew, `moveable`, `broken`); `clip` min/max count.
- Condition `mode`: `work` (is true now), `on` (has become true), `off`.
- **Cover types** (covers editor; names as they appear in `.mi` files, with counts in the stock MP maps): `snipe_cover` (fire standing, hidden when crouched; 5 887), `squat_lie` (fire crouched, hidden prone; 423), `look_left` / `look_right` / `look_2way` (corner peeking), `hide_stand`, `hide_squat` (back protected), `open_lie`, `bush_stand` / `bush_squat` / `bush_lie` (concealment only), `terrain_lie`. Covers have `priority` (higher = AI prefers it) and can be switched off.
- Editor hotkeys: `Ctrl+T` tag an entity, `Alt+T` show tags, `Alt+I` show mids, `Alt+A` obstacles, `Alt+H` heightmap/terrain-type/path overlays, `Alt+P` show movement paths, `Ctrl+F` find by mid, `G` drop bomb at cursor, `Y` molotov, `B` explosion, `` ` `` console.
- `map_editor(eng).pdf`: terrain sculpting, textures, placing landscape/flora/construction entities.

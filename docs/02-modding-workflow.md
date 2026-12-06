# 02 — Modding workflow: structure, build, test, pitfalls

## Mod folder

```
<game>\mods\<ModName>\           ; folder name: letters, digits, _ or - (template readme says ([a-zA-Z_]+))
    mod.info
    resource\...                 ; mirrors the VFS: resource\set\..., resource\properties\..., resource\script\..., resource\map\..., resource\entity\..., resource\interface\...
    localizations\<code>\interface\text\*.po(t)     ; optional texts, merged per language
```

`mod.info`:
```
{mod
	{name "ModName"}                 ; must equal the folder name (case-insensitive)
	{desc "…"}
	{minGameVersion "1.067"}         ; both must be valid "X.YYY", else the mod is marked incompatible
	{maxGameVersion "1.067"}
	;{tags "…"}  ;{require "other_mod_name"}
}
```
Instead of loose files a mod may ship numbered patch archives `1.pat`, `2.pat` (ZIP containing a `.patch` file `{Patch {id 1}}` plus the same folder tree). Loose `resource\` folders work and are what our mods use.

Enable: game Options → Mods → activate → restart. Rescue: launch with `-no_mods` (or "Safe mode (No mods)"), `-safe` resets settings. Workshop mods live elsewhere and are managed by Steam.

## Override rule (verified in game)
A file at `mods\<Mod>\resource\<VFS path>` **replaces** the stock file with the same VFS path. Verified for `set/…`, `properties/…`, `script/multiplayer/…`, `map/multi/…` (`.mi`, `.inc`). New file names are simply added (new items, breeds, entities). There is no partial merge: a replaced file must be complete, so always start from the stock text.
Several enabled mods that replace the same file conflict (one wins); keep mods on different files or merge them in one build.

## Build pattern (PowerShell, no other tooling needed on this machine)

Machine facts (earlier machine; re-check on the current one): no 7z, no `gh`; Python 3.12 and the universal-modder `um` CLI are now available; Git Bash (`unzip`, `perl`, `awk`) and Windows PowerShell 5.1 are available. .NET `System.IO.Compression.ZipFile` reads the paks (zip64 works).

```powershell
Add-Type -AssemblyName System.IO.Compression.FileSystem
function Read-Pak($pak, $entry) {            # $pak relative to game root, $entry = path inside the pak with forward slashes
    $z = [IO.Compression.ZipFile]::OpenRead((Join-Path $Game $pak))
    try { $e = $z.GetEntry($entry); if (-not $e) { throw "missing $entry" }
          $r = New-Object IO.StreamReader($e.Open(), [Text.Encoding]::UTF8); $t = $r.ReadToEnd(); $r.Close(); $t }
    finally { $z.Dispose() }
}
function Patch([string]$text, [string]$find, [string]$repl, [string]$label, [int]$expect = 1) {   # literal, must match exactly N times
    $n = ([regex]::Matches($text, [regex]::Escape($find))).Count
    if ($n -ne $expect) { throw "${label}: anchor found $n times, expected $expect" }
    $text.Replace($find, $repl)
}
# write with: [IO.File]::WriteAllText($path, $text, (New-Object Text.UTF8Encoding($false)))   # no BOM
# check: count of '{' equals count of '}' before writing
```
Rules that proved necessary:
- Keep the stock line endings (most `set/` files are CRLF, `properties/*.ext` are LF) and tabs; anchors must include the exact tabs.
- Mark every change with a comment (`; ModName (stock X)`) so diffs stay readable.
- Give risky or unverified changes a switch (`-NoX`) and expose tunables as script parameters.
- After building, diff every generated file against the stock text.
- Layout: `Documents\GoH_<Mod>\src\build.ps1`, output `Documents\GoH_<Mod>\mod\<Mod>\`, plus a Chinese README with install steps, what changed, what to watch for, known unverified points. The user copies `mod\<Mod>` into `<game>\mods\`.

Full examples: `mods/GrenadeAI/build.ps1` (pure `set/` + `properties/` patching), `mods/SquadAI/build.ps1` (mission-script + `.mi` zones + Lua append).

## Testing loop
1. Claude cannot launch the game. The user installs the build and reports.
2. Parse errors appear as a dialog naming file and line when the game or a map loads — ask for a screenshot.
3. `Documents\my games\gates of hell\log\game.log` is 0 bytes on this machine.
4. On-screen debug text from mission script: `{"timer" {time 5} {title "text"}}` (works); there is no `message` command.
5. Build a `_debug` variant when the logic is script-heavy; only one variant enabled at a time.
6. The profile's difficulty (`profiles\<id>\options.set {difficulty easy}`) decides which `.dl` file applies in Conquest vs AI; test notes should state it.

## Choosing where a change belongs

| Wanted change | Layer | Page |
|---|---|---|
| Numbers: damage, range, accuracy, reload, blast, prices, CP, HP, speed, vision | `set/` or entity `.def/.ext` data | 10, 12, 13, 15, 19, 30 |
| Which weapon the AI prefers, which target, cooldown between throws | `set/target/*`, difficulty, weapon timeouts | 11 |
| What happens on hit / on spawn / fuse / smoke / fire / wreck | `set/interaction_entity` | 17 |
| Soldier loadouts, squads, new units | breeds + unit rosters (+ Lua roster for bots, + localization) | 13, 19, 21, 50 |
| Situational behaviour (if enemy near then smoke, dig, flank, hold) | mission script triggers | 41 |
| What the computer opponent buys / when it attacks | Lua | 21 |
| Map contents, zones, waypoints | `.mi` patching or editor | 40 |
| Texts and names | localization `.po` | 50 |

## Pitfalls
- A changed `properties/human.ext`, `ammo.set` or `interaction_entity/*.inc` affects **all** sides including the enemy; only difficulty files and `enable_for_ai/enable_for_user` flags are side-specific.
- `(mod "mp")` blocks: Conquest counts as `mp`.
- `mod.info` version window: update `maxGameVersion` after each game patch and rebuild (anchors will fail loudly if a stock file changed).
- Do not ship built copies of stock files in public repos; ship the build script.

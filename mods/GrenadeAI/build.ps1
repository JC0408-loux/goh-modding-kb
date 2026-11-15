# GrenadeAI builder for Call to Arms - Gates of Hell (tested against game version 1.067).
# Reads the ORIGINAL files out of the game paks (read-only), patches them, and writes a mod folder
# into ..\mod\<Name>. It never writes into the game folder.
#
#   build.ps1                       -> mod\GrenadeAI
#   build.ps1 -NoMinRange           -> leave the hand thrower untouched (if close-range throwing breaks)
#   build.ps1 -NoRange              -> keep stock grenade throw ranges
#   build.ps1 -NoBrain              -> keep stock human brain constants (properties/human.ext)
#
# Every patch is checked: if an anchor line is not found (game update changed the file) the build stops.
param(
    [string]$Game = "C:\Program Files (x86)\Steam\steamapps\common\Call to Arms - Gates of Hell",
    [string]$Name = "GrenadeAI",
    [switch]$NoMinRange,
    [switch]$NoRange,
    [switch]$NoBrain,
    # ---- tunables -------------------------------------------------------------------------------
    [double]$PlayerGrenadeTimeout = 0.25,   # stock 0.50 (multiplier on the thrower FiringTimeout). Player + ally soldiers.
    [double]$MpGrenadeTimeout     = 0.35,   # stock 0.50 in multiplayer.dl (no per-side blocks there)
    [double]$RangeBonus           = 3.0,    # metres added to anti-personnel grenade throw range
    [double]$MinRange             = 6.0,    # hand thrower: never throw at an enemy closer than this (self-damage guard)
    [int]$DetectGrenades          = 8,      # stock 5  m: radius in which a soldier notices a live grenade
    [int]$DetectExplosives        = 9,      # stock 7  m
    [int]$WeaponChangeTime        = 3       # stock 5  s: AI weapon switch lockout (rifle <-> grenade)
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$out  = Join-Path $root "mod\$Name"
if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -AssemblyName System.IO.Compression.FileSystem
function Read-Pak($pak, $entry) {
    $z = [IO.Compression.ZipFile]::OpenRead((Join-Path $Game $pak))
    try {
        $e = $z.GetEntry($entry); if (-not $e) { throw "missing $entry in $pak" }
        $r = New-Object IO.StreamReader($e.Open(), [Text.Encoding]::UTF8); $t = $r.ReadToEnd(); $r.Close(); return $t
    } finally { $z.Dispose() }
}
$utf8 = New-Object Text.UTF8Encoding($false)
function Write-Out($rel, $text) {
    $p = Join-Path $out $rel; New-Item -ItemType Directory -Force (Split-Path $p) | Out-Null
    $o = ($text.ToCharArray() | Where-Object { $_ -eq '{' }).Count
    $c = ($text.ToCharArray() | Where-Object { $_ -eq '}' }).Count
    if ($o -ne $c) { throw "${rel}: unbalanced braces ${o}/${c}" }
    [IO.File]::WriteAllText($p, $text, $utf8)
    Write-Host "  wrote $rel"
}
# Literal (non-regex) replace that must hit exactly $expect times.
function Patch([string]$text, [string]$find, [string]$repl, [string]$label, [int]$expect = 1) {
    $n = ([regex]::Matches($text, [regex]::Escape($find))).Count
    if ($n -ne $expect) { throw "${label}: anchor found $n times, expected $expect -> '$find'" }
    return $text.Replace($find, $repl)
}
function Fmt([double]$v) { return $v.ToString("0.0#", [Globalization.CultureInfo]::InvariantCulture) }
$NL = "`r`n"
$TAG = "; GrenadeAI"

Write-Host "Building $Name from $Game"

# ---- 1. set/target/ammo.set : grenade priority ----------------------------------------------------
# Stock: against a target in the open ("human") or in a bush, "grenade fg" is listed AFTER
# "small_arms", and the engine takes the first entry that is in range -> a rifle is always in range,
# so grenades are only thrown at targets in cover. We move "grenade fg" to the top of those two
# classes as well, so an enemy inside throw range (about 22 m) gets a grenade first.
$ammo = Read-Pak "resource\gamelogic.pak" "set/target/ammo.set"
$fgLine   = "`t`t{""grenade fg""}`t`t`t`t`t`t`t`t`t`t; standard anti-personel grenades$NL"
$flameLine = "`t`t{""flame"" {ready_for_shot}}`t`t`t`t`t`t`t; ammo for flamethrowers$NL"
$newFg    = "`t`t{""grenade fg""}`t`t`t`t`t`t`t`t`t`t$TAG : grenade first when target is in throw range$NL"
function Move-GrenadeFirst([string]$t, [string]$blockStart, [string]$blockEnd, [string]$label) {
    $a = $t.IndexOf($blockStart); $b = $t.IndexOf($blockEnd, $a + 1)
    if ($a -lt 0 -or $b -lt 0) { throw "${label}: block anchors not found" }
    $blk = $t.Substring($a, $b - $a)
    $blk = Patch $blk $fgLine "" "$label remove"
    $blk = Patch $blk $flameLine ($flameLine + $newFg) "$label insert"
    return $t.Substring(0, $a) + $blk + $t.Substring($b)
}
$ammo = Move-GrenadeFirst $ammo "`t{human in_bush" "`t{human in_cover" "ammo.set in_bush"
$ammo = Move-GrenadeFirst $ammo "`t{human`t"       "`t{car`t"          "ammo.set human"
$ammo = "; GrenadeAI: patched copy of set/target/ammo.set (grenade fg moved to the top of human / human in_bush)$NL" + $ammo
Write-Out "resource\set\target\ammo.set" $ammo

# ---- 2. set/difficulty/*.dl : grenade_timeout ---------------------------------------------------
# grenade_timeout is a multiplier on the thrower FiringTimeout (time between two grenades).
# Stock 0.50 for everybody (easy: enemy 1.5). We lower it for the player's and allied soldiers only;
# the enemy keeps stock values.
$pt = Fmt $PlayerGrenadeTimeout
$easy = Read-Pak "resource\gamelogic.pak" "set/difficulty/easy.dl"
$easy = Patch $easy "`t`t{grenade_timeout 0.50}" "`t`t{grenade_timeout $pt}`t$TAG (stock 0.50)" "easy.dl ally/player" 2
Write-Out "resource\set\difficulty\easy.dl" $easy

foreach ($dl in "normal", "hard", "heroic") {
    $t = Read-Pak "resource\gamelogic.pak" "set/difficulty/$dl.dl"
    $t = Patch $t "`t{ally$NL"   "`t{ally$NL`t`t{grenade_timeout $pt}`t$TAG (stock 0.50 from difficulty_generic.inc)$NL"   "$dl.dl ally"
    $t = Patch $t "`t{player$NL" "`t{player$NL`t`t{grenade_timeout $pt}`t$TAG (stock 0.50 from difficulty_generic.inc)$NL" "$dl.dl player"
    Write-Out "resource\set\difficulty\$dl.dl" $t
}
$mp = Read-Pak "resource\gamelogic.pak" "set/difficulty/multiplayer.dl"
$mp = Patch $mp "`t`t{health 1.0}`t`t`t`t; health multiplier from soldier settings" `
    ("`t`t{health 1.0}`t`t`t`t; health multiplier from soldier settings$NL`t`t{grenade_timeout " + (Fmt $MpGrenadeTimeout) + "}`t$TAG (stock 0.50)") "multiplayer.dl"
Write-Out "resource\set\difficulty\multiplayer.dl" $mp

# ---- 3. set/stuff/grenade : throw range -----------------------------------------------------------
if (-not $NoRange) {
    $files = @(
        @{ e = "set/stuff/grenade/anti-personnel.pattern";          from = 20.7 },
        @{ e = "set/stuff/grenade/anti-personnel_contact.pattern";  from = 19.7 },
        @{ e = "set/stuff/grenade/anti-personnel grenade/m24.grenade";   from = 24.7 },
        @{ e = "set/stuff/grenade/anti-personnel grenade/rgd33.grenade"; from = 24.7 }
    )
    foreach ($f in $files) {
        $t = Read-Pak "resource\gamelogic.pak" $f.e
        $old = "{range " + (Fmt $f.from) + "}"
        $new = "{range " + (Fmt ($f.from + $RangeBonus)) + "} $TAG (stock " + (Fmt $f.from) + ")"
        $t = Patch $t $old $new $f.e
        Write-Out ("resource\" + $f.e.Replace("/", "\")) $t
    }
}

# ---- 4. set/stuff/thrower.hand : self-damage guard ------------------------------------------------
# minRange/maxRange are accepted by this weapon class (set/stuff/thrower_v, which inherits
# "hand thrower", uses them). The stock hand thrower has no minRange, so the AI will lob a grenade
# at an enemy standing 3 m away and get caught in its own blast.
if (-not $NoMinRange) {
    $th = Read-Pak "resource\gamelogic.pak" "set/stuff/thrower.hand"
    $th = Patch $th "`t{aimRange 30}`t`t`t`t; meters$NL" ("`t{aimRange 30}`t`t`t`t; meters$NL`t{minRange " + (Fmt $MinRange) + "}`t`t`t`t$TAG : do not throw at enemies closer than this (self-damage guard)$NL") "thrower.hand"
    Write-Out "resource\set\stuff\thrower.hand" $th
}

# ---- 5. properties/human.ext : brain constants ----------------------------------------------------
if (-not $NoBrain) {
    $h = Read-Pak "resource\properties.pak" "properties/human.ext"
    $h = Patch $h "`t{const ""bomb/detect_explosives""`t7}" "`t{const ""bomb/detect_explosives""`t$DetectExplosives}`t$TAG (stock 7)" "human.ext detect_explosives"
    $h = Patch $h "`t{const ""bomb/detect_grenades""`t5}"   "`t{const ""bomb/detect_grenades""`t$DetectGrenades}`t$TAG (stock 5)"   "human.ext detect_grenades"
    $h = Patch $h "`t{const ""weapon/change_time""`t`t5}"   "`t{const ""weapon/change_time""`t`t$WeaponChangeTime}`t$TAG (stock 5)"  "human.ext change_time"
    Write-Out "resource\properties\human.ext" $h
}

# ---- mod.info -----------------------------------------------------------------------------------
$info = @"
; GrenadeAI - infantry throw grenades more often and more sensibly
{mod
	{name "$Name"}
	{desc "Infantry use hand grenades first against enemies inside throw range (also in the open), throw again sooner (player/ally), +${RangeBonus} m AP grenade range, no point-blank self-damage throws, earlier grenade detection."}
	{minGameVersion "1.067"}
	{maxGameVersion "1.067"}
}
"@
Write-Out "mod.info" $info
Write-Host "Done -> $out"

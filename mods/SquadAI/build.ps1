# SquadAI v0.3 builder. Reads ORIGINAL files from the game paks (read-only) and writes a patched
# copy into ..\mod\<Name>. It never writes into the game folder.
#
#   build.ps1                                   -> mod\SquadAI        (clean build)
#   build.ps1 -DebugMsgs -Name SquadAI_debug    -> mod\SquadAI_debug  (adds on-screen AIMOD messages)
#
# What it generates
#   resource/map/multi/dcg_script.inc   original + aimod triggers
#   resource/map/multi/dcg_vars.inc     original + aimod_fNm variables
#   resource/map/multi/<map>/campaign_capture_the_flag.mi   original + ring zones around each flag
#   resource/script/multiplayer/modes/conquest.lua          original + flag-ownership publisher
param(
    [string]$Game = "C:\Program Files (x86)\Steam\steamapps\common\Call to Arms - Gates of Hell",
    [string]$Name = "SquadAI",
    [switch]$DebugMsgs,
    [switch]$NoSpeed,          # leave out the game-speed switch (uses the unverified game_speed statement)
    [switch]$NoSupport,        # leave out mortar / AT-gun support fire (uses unverified prop selectors with actor_fire)
    [string]$SpeedField = "value"   # field name of the game_speed statement (unverified: value / speed)
)

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$out  = Join-Path $root "mod\$Name"
if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -A System.IO.Compression.FileSystem
function Read-Pak($pak, $entry) {
    $z = [IO.Compression.ZipFile]::OpenRead((Join-Path $Game $pak))
    try {
        $e = $z.GetEntry($entry); if (-not $e) { throw "missing $entry in $pak" }
        $r = New-Object IO.StreamReader($e.Open(), [Text.Encoding]::UTF8); $t = $r.ReadToEnd(); $r.Close(); return $t
    } finally { $z.Dispose() }
}
function Write-Out($rel, $text) {
    $p = Join-Path $out $rel; New-Item -ItemType Directory -Force (Split-Path $p) | Out-Null
    [IO.File]::WriteAllText($p, $text, (New-Object Text.UTF8Encoding $false))
}
function Check-Braces($label, $text) {
    $o = ($text.ToCharArray() | ? { $_ -eq '{' }).Count; $c = ($text.ToCharArray() | ? { $_ -eq '}' }).Count
    if ($o -ne $c) { throw "${label}: unbalanced braces ${o}/${c}" }
}

# ---- tunables ------------------------------------------------------------------------------------
$Rings  = 400, 900, 1700, 3200, 12000          # metres; ring k around each flag (nearest flag wins)
$Flags  = 1..5
# per rank: seconds of running, seconds spent in cover. Veterans run longer and pause less.
$Legs   = @{ 0 = @(8, 7); 1 = @(10, 6); 2 = @(12, 5); 3 = @(14, 4) }   # (unused since v0.4: scripted cover bounds do not work on these maps)
# Seconds between AI order rounds per rank. A soldier that was just ordered is left alone for one whole
# round (cooldown), so an order YOU give is not overwritten for roughly this long. Veterans react faster.
$Cycle  = @{ 0 = 60; 1 = 50; 2 = 42; 3 = 35 }   # (unused since v0.9: one shared loop)
$CycleAll = 45                                   # seconds between order rounds for the whole army
$ShellRingsNote = 'rings 1-3'
$TrenchDist = 1300                               # map units from a flag towards our side (about 65 m if 20 units = 1 m; unverified scale)
$WireDist   = 1000                               # barbed wire sits between the trench and the flag
$WireSpread = 180                                # the two wire segments are placed this far left/right of the approach line
$Regrab = 45                                    # seconds between re-asserting engine-AI control on soldiers
$SmokeCooldown = 40                              # seconds between smoke throws (whole army)
$HoldRatio = 2                                   # we attack a flag only when we have this many soldiers per enemy soldier inside it
$HoldMax = 8                                     # enemy counts 1..8 are compared; more than that counts as 8
$HoldMaxCycles = 6                               # after this many order rounds of holding, assault anyway (avoids a stalemate)
$ShellHold = 12                                # seconds a shelled soldier stays down and un-ordered
$ShellRings = 1, 2, 3                             # explosion in ring 1/2 of a flag => everybody there scatters to cover
$C = 1                                          # ignore_captured_by_user for AI orders: skip soldiers the player is directly controlling

# ---- selector snippets ---------------------------------------------------------------------------
$playerHumans  = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag player}}}{include{prop{prop human}}{state{state operatable}}}}'
$untagged      = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag player}}}{include{prop{prop human}}{state{state operatable}}}{exclude{tag{tag aimod_r0}}{tag{tag aimod_r1}}{tag{tag aimod_r2}}{tag{tag aimod_r3}}}}'
$anyEnemy      = '{source advanced}{ignore_captured_by_user 0}{group{select{zone{zone "gamezone"}}}{include{prop{prop human}}{state{state operatable}}}{exclude{tag{tag _user}}{tag{tag _animal}}}}'
# Soldiers the AI may order this cycle: rank r, not in a vehicle, not on cooldown (A/B), not taking shelling cover.
function Rank($r)  { "{source advanced}{ignore_captured_by_user $C}{group{select{tag{tag aimod_r$r}}}{include{prop{prop human}}{state{state operatable}}}{exclude{state{state linked}}{state{state idle_low_health}}{tag{tag aimod_cdA$r}}{tag{tag aimod_cdB$r}}{tag{tag aimod_shell}}{tag{tag aimod_cmd}}{tag{tag aimod_eng}}{tag{tag aimod_med}}{tag{tag crew}}}}" }
# Soldiers standing in a flag area that we already hold: released from cover/prone so they can move on to the next flag.
function Release($r, $z) { "{source advanced}{ignore_captured_by_user $C}{group{select{zone{zone `"$z`"}}}{include{prop{prop human}}{state{state operatable}}{tag{tag aimod_r$r}}{tag{tag aimod_ai}}}{exclude{state{state linked}}{tag{tag aimod_shell}}{tag{tag aimod_cmd}}{tag{tag aimod_eng}}{tag{tag aimod_med}}{tag{tag crew}}}}" }
# in_cover / lying are excluded on purpose: a soldier you (or the engine's own AI) put into cover or on the
# ground is left alone, so the AI does not pull him out in the middle of a firefight.
function InZone($z){ "{source advanced}{ignore_captured_by_user $C}{group{select{zone{zone `"$z`"}}}{include{prop{prop human}}{state{state operatable}}}{exclude{state{state linked}}}}" }
function TagAdv($t){ "{source advanced}{ignore_captured_by_user $C}{group{select{tag{tag $t}}}{include{prop{prop human}}{state{state operatable}}}}" }
function Tg($t)    { "{source standart}{ignore_captured_by_user $C}{tag $t}{type human}{state operatable}" }
function TgZ($t,$z){ "{source standart}{ignore_captured_by_user $C}{tag $t}{zone `"$z`"}{type human}{state operatable}" }
function One($t)   { "{source standart}{ignore_captured_by_user 0}{amount 1}{tag $t}{type human}{state operatable}" }
# actor_to_cover fails when the selected soldiers are spread over more than 300 m, so cover is ordered
# one soldier at a time: pick one, tag it, order it, untag it, repeat while any remain.
function Cover($t) {
    $u = 'aimod_cv_' + ($t -replace '[^a-z0-9_]', '')
    "{`"while`"{condition{type entities}{selector$(TagAdv $t)}}" +
    "{`"entity_state`"{selector{source standart}{ignore_captured_by_user $C}{amount 1}{tag $t}{type human}{state operatable}}{tag_add $u}{tag_remove $t}}" +
    "{`"delay`"{time 0.05}}" +
    "{`"actor_to_cover`"{selector{ignore_captured_by_user $C}{tag $u}{type human}{state `"not dead`"}}}" +
    "{`"entity_state`"{selector{source standart}{ignore_captured_by_user $C}{tag $u}{type human}{state operatable}}{tag_remove $u}}" +
    "{`"delay`"{time 0.05}}}"
}

# "message" is not a valid statement in this engine; "timer" is, and shows its title on screen.
function Msg($t) { if ($DebugMsgs) { "{`"timer`"{time 4}{title `"AIMOD $t`"}}" } else { "" } }
$dcgOn  = '{"2.event"{id "dcg"}}'
# AI mode is a real on/off switch now: every time a player soldier raises a binocular, event aimod_on flips
# (see aimod/flip below). Using the binocular state directly made the mode drop whenever the commander lowered it.
$toggle = '{"1.event"{id "aimod_on"}}'
$binoTerm = "{`"1.inventory`"{selector$playerHumans}{item `"binocular`"}}"
function Again($n, $d) { "{`"delay`"{time $d}}{`"trigger`"{name `"$n`"}}" }
function Mine($i)  { '"aimod_f' + $i + 'm$"' }
function FlagFree($i, $body, $dbg) {   # run $body only while flag $i is NOT held by the player side
    '{"switch"{"case"{condition{type cmp_i}{var ' + (Mine $i) + '}{op "=="}{value 0}}' + $body + (Msg "flag $i NEEDS CAPTURE") + '}{"default"{"delay"{time 0.01}}' + (Msg "flag $i held by us") + '}}'
}

# ---- triggers ------------------------------------------------------------------------------------
$trig = New-Object Collections.Generic.List[string]

# 1. rank 0 for every new soldier
$trig.Add("{`"aimod/rank_init`"{condition{terms{`"1.entities`"{selector$untagged}}$dcgOn}}{actions{`"delay`"{time 0.2}}{`"entity_state`"{selector$untagged}{tag_add aimod_r0}}$(Again 'aimod/rank_init' 1)}}")

# 2. combat experience: soldiers who see enemies slowly promote
$trig.Add(@"
{"aimod/xp_combat"{condition{terms{"1.see_actors"{selector$playerHumans}{enemy$anyEnemy}{distance{mode near_than}{meters 120}}}$dcgOn}}{actions
{"delay"{time 30}}
{"entity_state"{selector$(One 'aimod_r2')}{tag_add aimod_r3}{tag_remove aimod_r2}}
{"delay"{time 0.3}}
{"entity_state"{selector$(One 'aimod_r1')}{tag_add aimod_r2}{tag_remove aimod_r1}}
{"delay"{time 0.3}}
{"entity_state"{selector$(One 'aimod_r0')}{tag_add aimod_r1}{tag_remove aimod_r0}}
$(Again 'aimod/xp_combat' 1)}}
"@)

# 3. movement loop: ONE trigger for all ranks, so the whole army is ordered at the same moment and nobody
#    (squad leaders included) runs ahead of the others. Rank only changes how aggressive the engine AI is.
$allMove = New-Object Text.StringBuilder

# 3a. local superiority (fire and manoeuvre): per flag, compare enemies inside the flag area with our soldiers within
#     ring 3 (about 85 m). While we have fewer than $HoldRatio x the enemy, soldiers that reach ring 1-3 hold there and
#     fight (base of fire); once we are strong enough the flag is assaulted, with a smoke screen first. Result in var aimod_holdN.
function EnemyAt($i)  { "{source advanced}{ignore_captured_by_user 0}{group{select{zone{zone `"fpc$i`"}}}{include{prop{prop human}}{state{state operatable}}}{exclude{tag{tag player}}{tag{tag _user}}{tag{tag _animal}}}}" }
function OursNear($i) { "{source advanced}{ignore_captured_by_user 0}{group{select{zone{zone `"aimod_f${i}_3`"}}}{include{prop{prop human}}{state{state operatable}}{tag{tag player}}}}" }
function SetVar($v, $x) { "{`"set_i`"{var `"$v`$`"}{op `"=`"}{value $x}}" }
$holdCalc = ''
foreach ($i in $Flags) {
    $cases = ''
    foreach ($e in $HoldMax..1) {
        $need = $HoldRatio * $e
        $cases += "{`"case`"{condition{type entities}{selector$(EnemyAt $i)}{count{op `">`"}{value $($e - 1)}}}" +
                  "{`"switch`"{`"case`"{condition{type entities}{selector$(OursNear $i)}{count{op `">`"}{value $($need - 1)}}}" +
                  (SetVar "aimod_hold$i" 0) + "{`"event`"{event `"aimod_smk$i`"}{mode set}{delay 0}}}" +
                  "{`"default`"" + (SetVar "aimod_hold$i" 1) + "}}}"
    }
    $perFlag = "{`"switch`"" + $cases + "{`"default`"" + (SetVar "aimod_hold$i" 0) + (SetVar "aimod_hc$i" 0) + "}}" +
               # stalemate breaker: after $HoldMaxCycles rounds of holding, assault anyway
               '{"switch"{"case"{condition{type cmp_i}{var "aimod_hold' + $i + '$"}{op "=="}{value 1}}{"set_i"{var "aimod_hc' + $i + '$"}{op "+"}{value 1}}' +
               '{"switch"{"case"{condition{type cmp_i}{var "aimod_hc' + $i + '$"}{op ">"}{value ' + $HoldMaxCycles + '}}' + (SetVar "aimod_hold$i" 0) + (SetVar "aimod_hc$i" 0) + '}{"default"{"delay"{time 0.01}}}}}{"default"{"delay"{time 0.01}}}}'
    $holdCalc += '{"switch"{"case"{condition{type cmp_i}{var ' + (Mine $i) + '}{op "=="}{value 0}}' + $perFlag + '}{"default"' + (SetVar "aimod_hold$i" 0) + '}}'
}
[void]$allMove.Append($holdCalc)
$Adv =@{ 0 = '0.2'; 1 = '0.3'; 2 = '0.4'; 3 = '0.5' }     # advance_ratio per rank; lower = holds position instead of chasing
foreach ($r in 0..3) {
    $w = "aimod_w$r"; $at = "aimod_at$r"; $cdA = "aimod_cdA$r"; $cdB = "aimod_cdB$r"
    $b = New-Object Text.StringBuilder
    [void]$b.Append("{`"delay`"{time 0.5}}")
    if ($r -eq 0) { [void]$b.Append((Msg "cycle start")) }
    # cooldown rotation: soldiers ordered last round (A) become B and stay locked; those from two rounds ago are free
    [void]$b.Append("{`"entity_state`"{selector$(Tg $cdB)}{tag_remove $cdB}}{`"entity_state`"{selector$(Tg $cdA)}{tag_add $cdB}{tag_remove $cdA}}{`"delay`"{time 0.3}}")
    [void]$b.Append("{`"entity_state`"{selector$(Rank $r)}{tag_add $w}}{`"delay`"{time 0.3}}")
    # soldiers still sitting in cover inside a flag area we already hold are pulled back into the pool (they are the ones
    # who would otherwise stay put forever, because in-cover soldiers are normally left alone)
    foreach ($i in $Flags) {
        [void]$b.Append('{"switch"{"case"{condition{type cmp_i}{var ' + (Mine $i) + '}{op "=="}{value 1}}' +
            "{`"entity_state`"{selector$(Release $r "fpc$i")}{tag_add $w}}" +
            '}{"default"{"delay"{time 0.01}}}}')
    }
    # soldiers fighting from cover or lying down in a flag area that still needs capturing are left alone (they hold it);
    # everywhere else cover/prone no longer exempts a soldier, otherwise idle soldiers far from the flags never move
    foreach ($i in $Flags) {
        $holdFix = ''
        foreach ($stt in 'in_cover', 'lying') {
            $holdFix += "{`"entity_state`"{selector{source standart}{ignore_captured_by_user $C}{tag $w}{zone `"aimod_f${i}_2`"}{state $stt}{type human}}{tag_remove $w}}"
        }
        [void]$b.Append('{"switch"{"case"{condition{type cmp_i}{var ' + (Mine $i) + '}{op "=="}{value 0}}' + $holdFix + '}{"default"{"delay"{time 0.01}}}}')
    }
    [void]$b.Append("{`"delay`"{time 0.3}}")
    # ring 0: soldiers already inside a flag area that still needs capturing hold there in cover
    foreach ($i in $Flags) {
        $body = "{`"entity_state`"{selector$(TgZ $w "fpc$i")}{tag_add $at}{tag_remove $w}}"
        if ($r -eq 0) { [void]$b.Append((FlagFree $i $body)) } else { [void]$b.Append('{"switch"{"case"{condition{type cmp_i}{var ' + (Mine $i) + '}{op "=="}{value 0}}' + $body + '}{"default"{"delay"{time 0.01}}}}') }
    }
    # rings 1..n: nearest flag (that still needs capturing) claims the soldier
    foreach ($k in 1..$Rings.Count) {
        foreach ($i in $Flags) {
            $body = "{`"entity_state`"{selector$(TgZ $w "aimod_f${i}_$k")}{tag_add aimod_to${i}_$r}{tag_remove $w}}"
            if ($k -le 3) {
                # inside ring 3: hold and fight while we are not yet strong enough for this flag
                $holdBody = "{`"entity_state`"{selector$(TgZ $w "aimod_f${i}_$k")}{tag_add $at}{tag_remove $w}}"
                $body = '{"switch"{"case"{condition{type cmp_i}{var "aimod_hold' + $i + '$"}{op "=="}{value 1}}' + $holdBody + '}{"default"' + $body + '}}'
            }
            [void]$b.Append('{"switch"{"case"{condition{type cmp_i}{var ' + (Mine $i) + '}{op "=="}{value 0}}' + $body + '}{"default"{"delay"{time 0.01}}}}')
        }
    }
    [void]$b.Append("{`"delay`"{time 0.3}}")
    # at the flag: the engine's own defender behaviour - hold the area around the flag and fight from cover
    # (same actor_state the game uses for its own flag defenders)
    [void]$b.Append("{`"actor_state`"{selector$(Tg $at)}{move_mode zone}{move_radius 25}{fire_mode open}{ai{advance_ratio `"0.1`"}{retreat_ratio 5}}}")
    # on the way: free movement; the soldier's own brain handles cover when shot at
    foreach ($i in $Flags) {
        [void]$b.Append("{`"actor_state`"{selector$(Tg "aimod_to${i}_$r")}{move_mode free}{fire_mode open}{ai{advance_ratio `"$($Adv[$r])`"}{retreat_ratio 5}}}")
        [void]$b.Append("{`"action`"{selector$(Tg "aimod_to${i}_$r")}{drop orders}{action move}{target{ignore_captured_by_user 0}{amount 1}{tag fpc$i}}}")
        [void]$b.Append("{`"entity_state`"{selector$(Tg "aimod_to${i}_$r")}{tag_add $cdA}}")
    }
    [void]$b.Append("{`"delay`"{time 1}}")
    foreach ($i in $Flags) { [void]$b.Append("{`"entity_state`"{selector$(Tg "aimod_to${i}_$r")}{tag_remove aimod_to${i}_$r}}") }
    [void]$b.Append("{`"entity_state`"{selector$(Tg $at)}{tag_remove $at}}")
    [void]$b.Append("{`"entity_state`"{selector$(Tg $w)}{tag_remove $w}}")
    [void]$allMove.Append($b.ToString())
}
$trig.Add("{`"aimod/move`"{condition{terms$toggle$dcgOn}}{actions$($allMove.ToString())$(Again 'aimod/move' $CycleAll)}}")

# 4. hand-off to the engine's own soldier AI (the thing enemy bots use: it seeks cover, goes prone, fights).
#    ON  = a player soldier carries a binocular: every free soldier gets control AI.
#    OFF = binocular gone: everybody is handed back to the player.
# only soldiers already checked by find_cmd (tag aimod_nc) and that are not a commander (aimod_cmd)
$freeHumans = '{source advanced}{ignore_captured_by_user ' + $C + '}{group{select{tag{tag player}}}{include{prop{prop human}}{state{state operatable}}{tag{tag aimod_nc}}}{exclude{state{state linked}}{tag{tag aimod_ai}}{tag{tag aimod_cmd}}{tag{tag aimod_med}}{tag{tag crew}}}}'
$aiHumans   = "{source standart}{ignore_captured_by_user $C}{tag aimod_ai}{type human}{state operatable}"
$trig.Add("{`"aimod/handoff_on`"{condition{terms{`"1.entities`"{selector$freeHumans}}{`"2.event`"{id `"aimod_on`"}}{`"3.event`"{id `"dcg`"}}}}{actions" +
          "{`"delay`"{time 0.5}}" + (Msg "soldiers handed to engine AI") +
          "{`"actor_state`"{selector$freeHumans}{control AI}{fire_mode open}{ai{advance_ratio `"0.3`"}{retreat_ratio 5}}}" +
          "{`"entity_state`"{selector$freeHumans}{tag_add aimod_ai}}" +
          (Again "aimod/handoff_on" 2) + "}}")
$trig.Add("{`"aimod/handoff_off`"{condition{expression `"!1 & 2 & 3`"}{terms{`"1.event`"{id `"aimod_on`"}}{`"2.entities`"{selector$aiHumans}}{`"3.event`"{id `"dcg`"}}}}{actions" +
          "{`"delay`"{time 0.5}}" + (Msg "soldiers handed back to player") +
          "{`"actor_state`"{selector$aiHumans}{control user}}" +
          "{`"entity_state`"{selector$aiHumans}{tag_remove aimod_ai}}" +
          (Again "aimod/handoff_off" 2) + "}}")

# 4a. the AI-mode switch: raising a binocular flips event aimod_on once (aimod_arm debounces); the switch stays
#     where it is after the binocular is lowered, and flips back the next time one is raised.
$trig.Add("{`"aimod/flip`"{condition{expression `"1 & !2 & 3`"}{terms$binoTerm{`"2.event`"{id `"aimod_arm`"}}{`"3.event`"{id `"dcg`"}}}}{actions" +
          # a binocular was just raised: whoever holds it is the commander - tag him right now (also drives the speed button)
          "{`"entity_state`"{selector{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag player}}}{include{prop{prop human}}{state{state operatable}}}{exclude{tag{tag aimod_cmd}}}}}{tag_add aimod_chk}}" +
          "{`"while`"{condition{type entities}{selector{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag aimod_chk}}}{include{prop{prop human}}{state{state operatable}}}}}}" +
              "{`"entity_state`"{selector{source standart}{ignore_captured_by_user 0}{amount 1}{tag aimod_chk}{type human}{state operatable}}{tag_add aimod_one}{tag_remove aimod_chk}}" +
              "{`"delay`"{time 0.05}}" +
              "{`"if`"{condition{type inventory}{selector{source standart}{ignore_captured_by_user 0}{tag aimod_one}{type human}{state operatable}}{item `"binocular`"}}{`"entity_state`"{selector{source standart}{ignore_captured_by_user 0}{tag aimod_one}{type human}{state operatable}}{tag_add aimod_cmd}}}" +
              "{`"entity_state`"{selector{source standart}{ignore_captured_by_user 0}{tag aimod_one}{type human}{state operatable}}{tag_remove aimod_one}}" +
              "{`"delay`"{time 0.05}}}" +
          "{`"event`"{event `"aimod_on`"}{mode toggle}{delay 0}}" +
          "{`"event`"{event `"aimod_arm`"}{mode set}{delay 0}}" +
          (Msg "switch flipped (raise binocular again to flip back)") +
          (Again "aimod/flip" 1) + "}}")
$trig.Add("{`"aimod/rearm`"{condition{expression `"!1 & 2`"}{terms$binoTerm{`"2.event`"{id `"aimod_arm`"}}}}{actions" +
          "{`"event`"{event `"aimod_arm`"}{mode reset}{delay 0}}" +
          (Again "aimod/rearm" 1) + "}}")

# 4b. commanders stay under player control: every soldier is checked once, and whoever carries a binocular
#     gets tag aimod_cmd (never handed to the AI, never ordered by the loops).
# every non-commander is re-checked every round: the binocular may be in the commander's hands only at certain moments
$unchecked = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag player}}}{include{prop{prop human}}{state{state operatable}}}{exclude{tag{tag aimod_cmd}}}}'
$chkPool   = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag aimod_chk}}}{include{prop{prop human}}{state{state operatable}}}}'
$one       = '{source standart}{ignore_captured_by_user 0}{tag aimod_one}{type human}{state operatable}'
$trig.Add("{`"aimod/find_cmd`"{condition{terms{`"1.entities`"{selector$unchecked}}$dcgOn}}{actions" +
          "{`"delay`"{time 0.5}}" +
          "{`"entity_state`"{selector$unchecked}{tag_add aimod_chk}}" +
          "{`"while`"{condition{type entities}{selector$chkPool}}" +
              "{`"entity_state`"{selector{source standart}{ignore_captured_by_user 0}{amount 1}{tag aimod_chk}{type human}{state operatable}}{tag_add aimod_one}{tag_remove aimod_chk}}" +
              "{`"delay`"{time 0.05}}" +
              "{`"if`"{condition{type inventory}{selector$one}{item `"binocular`"}}{`"entity_state`"{selector$one}{tag_add aimod_cmd}}}" +
              "{`"if`"{condition{type inventory}{selector$one}{item `"pickaxe`"}}{`"entity_state`"{selector$one}{tag_add aimod_eng}}}" +
              "{`"if`"{condition{type inventory}{selector$one}{item `"mine_detector`"}}{`"entity_state`"{selector$one}{tag_add aimod_eng}}}" +
              "{`"if`"{condition{type inventory}{selector$one}{item `"wirecutters`"}}{`"entity_state`"{selector$one}{tag_add aimod_eng}}}" +
              "{`"if`"{condition{type inventory}{selector$one}{item `"tent_kit`"}}{`"entity_state`"{selector$one}{tag_add aimod_med}}}" +
              "{`"entity_state`"{selector$one}{tag_add aimod_nc}{tag_remove aimod_one}}" +
              "{`"delay`"{time 0.05}}}" +
          (Again "aimod/find_cmd" 5) + "}}")

# 4b2. soldiers the AI must NOT drive are handed straight back to the player if they were already taken:
#      commanders, medics, and anybody who is now inside a vehicle or gun (linked) - they stay in it.
foreach ($spec in @(@('cmd', 'aimod_cmd'), @('med', 'aimod_med'))) {
    $sel = "{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag $($spec[1])}}}{include{prop{prop human}}{state{state operatable}}{tag{tag aimod_ai}}}}"
    $trig.Add("{`"aimod/release_$($spec[0])`"{condition{terms{`"1.entities`"{selector$sel}}}}{actions" +
              "{`"actor_state`"{selector$sel}{control user}}" +
              "{`"entity_state`"{selector$sel}{tag_remove aimod_ai}}" +
              (Again "aimod/release_$($spec[0])" 2) + "}}")
}
$linkedAi = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag aimod_ai}}}{include{prop{prop human}}{state{state linked}}}}'
$trig.Add("{`"aimod/release_linked`"{condition{terms{`"1.entities`"{selector$linkedAi}}}}{actions" +
          "{`"actor_state`"{selector$linkedAi}{control user}}" +
          "{`"entity_state`"{selector$linkedAi}{tag_remove aimod_ai}}" +
          (Again "aimod/release_linked" 2) + "}}")

# 4e. engineers (carry a pickaxe) arriving near a flag that still needs capturing: a trench and barbed wire appear
#     on OUR side of the flag, once per flag. The waypoints are generated per map below (aimod_t_<flag><side>,
#     aimod_w1_.., aimod_w2_..). Side a/b comes from player_spawn_name (1-4 = a, 5-8 = b).
foreach ($i in $Flags) {
    # engineers exist somewhere, and our soldiers (any, player-owned) have reached ring 3 (about 85 m) of this flag
    $engAny  = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag aimod_eng}}}{include{prop{prop human}}{state{state operatable}}}}'
    $engNear = "{source advanced}{ignore_captured_by_user 0}{group{select{zone{zone `"aimod_f${i}_3`"}}}{include{prop{prop human}}{state{state operatable}}{tag{tag player}}}{exclude{tag{tag aimod_eng}}}}"
    function SpawnSet($s) {
        "{`"spawn`"{entity `"placement_trench`"}{waypoint `"aimod_t_$i$s`"}{disable_random_spawn_position}}" +
        "{`"delay`"{time 0.5}}" +
        "{`"spawn`"{entity `"barbed_fence_1`"}{waypoint `"aimod_w1_$i$s`"}{disable_random_spawn_position}}" +
        "{`"spawn`"{entity `"barbed_fence_1`"}{waypoint `"aimod_w2_$i$s`"}{disable_random_spawn_position}}"
    }
    $trig.Add("{`"aimod/trench_f$i`"{condition{terms{`"1.entities`"{selector$engNear}}{`"2.cmp_i`"{var `"aimod_tr$i`$`"}{op `"==`"}{value 0}}{`"3.cmp_i`"{var $(Mine $i)}{op `"==`"}{value 0}}{`"4.event`"{id `"aimod_on`"}}{`"5.event`"{id `"dcg`"}}{`"6.entities`"{selector$engAny}}}}{actions" +
              "{`"set_i`"{var `"aimod_tr$i`$`"}{op `"+`"}{value 1}}" +
              (Msg "engineers arrived at flag $i - trench and wire") +
              "{`"switch`"{`"case`"{condition{type cmp_i}{var `"player_spawn_name`$`"}{op `">`"}{value 4}}" + (SpawnSet 'b') + "}{`"default`"" + (SpawnSet 'a') + "}}" +
              "}}")
}

# 4c. AI control can drop off a soldier (e.g. when you give him an order). Re-assert it every $Regrab seconds
#     so that soldiers you are no longer commanding go back to the engine AI.
$trig.Add("{`"aimod/ai_refresh`"{condition{terms$toggle$dcgOn}}{actions{`"delay`"{time $Regrab}}{`"entity_state`"{selector$aiHumans}{tag_remove aimod_ai}}" + (Msg "re-asserting AI control") + (Again "aimod/ai_refresh" 1) + "}}")

# 4d. smoke: when AI soldiers are in contact (enemy within 50 m), one of them takes a smoke grenade and throws it at
#     the nearest seen enemy (same statements the game's own bots use), then returns to normal AI behaviour.
$smSeer  = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag aimod_ai}}}{include{state{state operatable}}}{exclude{state{state linked}}{state{state inactive}}{tag{tag aimod_cmd}}{tag{tag aimod_smcd}}}}'
$trig.Add("{`"aimod/smoke`"{condition{terms{`"1.see_actors`"{selector$smSeer}{enemy$anyEnemy}{distance{mode near_than}{meters 90}}{tag{`"tag pair`"}{`"for selector`" aimod_sm}{`"for enemy`" aimod_smt}}}$dcgOn}}{actions" +
          "{`"delay`"{time 0.1}}" +
          "{`"entity_state`"{selector{source standart}{ignore_captured_by_user 0}{amount 1}{tag aimod_sm}{type human}{state operatable}}{tag_add aimod_smk}{tag_add aimod_smcd}{tag_remove aimod_sm}}" +
          "{`"entity_state`"{selector{source standart}{ignore_captured_by_user 0}{tag aimod_sm}}{tag_remove aimod_sm}}" +
          (Msg "smoke thrown") +
          "{`"inventory`"{selector{tag aimod_smk}{type human}{state `"not dead`"}}{action take}{item `"smoke`"}}" +
          "{`"delay`"{time 0.5}}" +
          "{`"actor_fire`"{selector{tag aimod_smk}{type human}{state operatable}}{drop `"orders sensor senseless`"}{deviate}{enemies{ignore_captured_by_user 0}{tag aimod_smt}}{interval 0}{time 0}{burst_mode once}}" +
          "{`"delay`"{time 3}}" +
          "{`"actor_state`"{selector{ignore_captured_by_user 0}{tag aimod_smk}{state operatable}}{drop orders}{fire_mode open}{ai_move{mode enable}}{ai{advance_ratio 1}{retreat_ratio 5}}}" +
          "{`"entity_state`"{selector{source standart}{ignore_captured_by_user 0}{tag aimod_smk}}{tag_remove aimod_smk}}" +
          "{`"entity_state`"{selector{source standart}{ignore_captured_by_user 0}{tag aimod_smt}}{tag_remove aimod_smt}}" +
          "{`"delay`"{time $SmokeCooldown}}" +
          "{`"entity_state`"{selector{source standart}{ignore_captured_by_user 0}{tag aimod_smcd}}{tag_remove aimod_smcd}}" +
          (Again "aimod/smoke" 1) + "}}")

# 4f. assault smoke: when the hold calculation clears a flag with enemies in it for assault, the nearest of our AI
#     soldiers throws a smoke grenade at the flag first (same take/actor_fire statements the game's own bots use).
foreach ($i in $Flags) {
    $thrower = "{source advanced}{ignore_captured_by_user 0}{group{select{zone{zone `"aimod_f${i}_3`"}}}{include{prop{prop human}}{state{state operatable}}{tag{tag aimod_ai}}}{exclude{state{state linked}}{tag{tag aimod_cmd}}{tag{tag aimod_med}}{tag{tag aimod_eng}}{tag{tag aimod_smcd}}{tag{tag crew}}}{sort{type entity}{entity{ignore_captured_by_user 0}{tag fpc$i}}}{amount 1}}"
    $trig.Add("{`"aimod/smoke_f$i`"{condition{terms{`"1.event`"{id `"aimod_smk$i`"}}{`"2.event`"{id `"dcg`"}}}}{actions" +
              "{`"event`"{event `"aimod_smk$i`"}{mode reset}{delay 0}}" +
              "{`"entity_state`"{selector$thrower}{tag_add aimod_smk}{tag_add aimod_smcd}}" +
              (Msg "assault on flag $i - smoke first") +
              "{`"inventory`"{selector{tag aimod_smk}{type human}{state `"not dead`"}}{action take}{item `"smoke`"}}" +
              "{`"delay`"{time 0.5}}" +
              "{`"actor_fire`"{selector{tag aimod_smk}{type human}{state operatable}}{drop `"orders sensor senseless`"}{deviate}{enemies{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag fpc$i}}}}}{interval 0}{time 0}{burst_mode once}}" +
              "{`"delay`"{time 3}}" +
              "{`"actor_state`"{selector{ignore_captured_by_user 0}{tag aimod_smk}{state operatable}}{drop orders}{fire_mode open}{ai_move{mode enable}}{ai{advance_ratio `"0.3`"}{retreat_ratio 5}}}" +
              "{`"entity_state`"{selector{source standart}{ignore_captured_by_user 0}{tag aimod_smk}}{tag_remove aimod_smk}}" +
              "{`"delay`"{time $SmokeCooldown}}" +
              "{`"entity_state`"{selector{source standart}{ignore_captured_by_user 0}{tag aimod_smcd}}{tag_remove aimod_smcd}}" +
              (Again "aimod/smoke_f$i" 1) + "}}")
}

# 4g. support weapons (mortars, AT guns). Our guns are identified by the scene-query props the game already puts on them
#     (sq_he_medium, sq_he_large, sq_at_gun, sq_at_light). A mortar shells a flag that holds 3+ enemies; AT guns engage
#     enemy tanks. Uses the same actor_fire statement as the game's own smoke code.
if (-not $NoSupport) {
    foreach ($prop in 'sq_he_medium', 'sq_he_large') {
        foreach ($i in $Flags) {
            $guns = "{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag player}}}{include{prop{prop $prop}}{state{state operatable}}}{sort{type entity}{entity{ignore_captured_by_user 0}{tag fpc$i}}}{amount 2}}"
            $gunsExist = "{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag player}}}{include{prop{prop $prop}}{state{state operatable}}}}"
            $tgt = "{source advanced}{ignore_captured_by_user 0}{group{select{zone{zone `"fpc$i`"}}}{include{prop{prop human}}{state{state operatable}}}{exclude{tag{tag player}}{tag{tag _user}}{tag{tag _animal}}}}{sort{type entity}{entity{ignore_captured_by_user 0}{tag fpc$i}}}{amount 1}"
            $trig.Add("{`"aimod/arty_${prop}_f$i`"{condition{terms{`"1.entities`"{selector$(EnemyAt $i)}{count{op `">`"}{value 2}}}{`"2.entities`"{selector$gunsExist}}{`"3.event`"{id `"aimod_on`"}}{`"4.event`"{id `"dcg`"}}}}{actions" +
                      (Msg "mortars firing at flag $i") +
                      "{`"actor_fire`"{selector$guns}{drop orders}{deviate}{enemies$tgt}{interval 3}{time 12}{burst_mode once}}" +
                      (Again "aimod/arty_${prop}_f$i" 25) + "}}")
        }
    }
    foreach ($prop in 'sq_at_gun', 'sq_at_light') {
        $atGuns = "{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag player}}}{include{prop{prop $prop}}{state{state operatable}}}}"
        $enemyTanks = "{source advanced}{ignore_captured_by_user 0}{group{select{zone{zone `"gamezone`"}}}{include{prop{prop tank}}{state{state operatable}}}{exclude{tag{tag player}}{tag{tag _user}}}{sort{type entity}{entity{ignore_captured_by_user 0}{tag player}}}{amount 1}}"
        $enemyTanksAny = "{source advanced}{ignore_captured_by_user 0}{group{select{zone{zone `"gamezone`"}}}{include{prop{prop tank}}{state{state operatable}}}{exclude{tag{tag player}}{tag{tag _user}}}}"
        $trig.Add("{`"aimod/atgun_$prop`"{condition{terms{`"1.entities`"{selector$enemyTanksAny}}{`"2.entities`"{selector$atGuns}}{`"3.event`"{id `"aimod_on`"}}{`"4.event`"{id `"dcg`"}}}}{actions" +
                  (Msg "AT guns engaging tanks") +
                  "{`"actor_fire`"{selector$atGuns}{drop orders}{deviate}{enemies$enemyTanks}{interval 2}{time 10}{burst_mode once}}" +
                  (Again "aimod/atgun_$prop" 15) + "}}")
    }
}

# 4i. game-speed switch. The mission-script statement is {"game_speed"{mode <name>}} (confirmed from the game's own
#     tutorial missions); the engine knows very_slow, slow, normal, fast, very_fast.
#     "Button" = the commander (soldier carrying the binocular) going prone: each time he does, speed cycles
#     normal -> fast -> very_fast -> normal. Var aimod_spd holds the step (0..2).
if (-not $NoSpeed) {
    $cmdLying = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag aimod_cmd}}}{include{prop{prop human}}{state{state operatable}}{state{state lying}}}}'
    $modes = @('normal', 'fast', 'very_fast')
    $applySpeed = ''
    foreach ($s in 1..2) {
        $applySpeed += '{"case"{condition{type cmp_i}{var "aimod_spd$"}{op "=="}{value ' + $s + '}}{"game_speed"{mode ' + $modes[$s] + '}}' + (Msg ("game speed " + $modes[$s])) + '}'
    }
    $applySpeed = '{"switch"' + $applySpeed + '{"default"{"game_speed"{mode normal}}' + (Msg "game speed normal") + '}}'
    $trig.Add("{`"aimod/speed_flip`"{condition{expression `"1 & !2 & 3`"}{terms{`"1.entities`"{selector$cmdLying}}{`"2.event`"{id `"aimod_spd_arm`"}}{`"3.event`"{id `"dcg`"}}}}{actions" +
              "{`"event`"{event `"aimod_spd_arm`"}{mode set}{delay 0}}" +
              '{"switch"{"case"{condition{type cmp_i}{var "aimod_spd$"}{op "=="}{value 2}}' + (SetVar 'aimod_spd' 0) + '}{"default"{"set_i"{var "aimod_spd$"}{op "+"}{value 1}}}}' +
              $applySpeed +
              (Again "aimod/speed_flip" 1) + "}}")
    $trig.Add("{`"aimod/speed_rearm`"{condition{expression `"!1 & 2`"}{terms{`"1.entities`"{selector$cmdLying}}{`"2.event`"{id `"aimod_spd_arm`"}}}}{actions" +
              "{`"event`"{event `"aimod_spd_arm`"}{mode reset}{delay 0}}" +
              (Again "aimod/speed_rearm" 1) + "}}")
}
# 5. shelling: an explosion near a flag makes everyone around it scatter to the nearest cover and go prone
foreach ($i in $Flags) { foreach ($k in $ShellRings) {
    $zn = "aimod_f${i}_$k"; $z = InZone $zn
    $trig.Add("{`"aimod/shell_f${i}_$k`"{condition{terms{`"1.signal`"{zone `"$zn`"}{signals `"explosion`"}}{`"2.event`"{id `"aimod_on`"}}{`"3.event`"{id `"dcg`"}}}}{actions" +
              (Msg "shelling near flag $i - scatter") +
              "{`"entity_state`"{selector$z}{tag_add aimod_shell}}" +
              "{`"action`"{selector$(Tg 'aimod_shell')}{drop orders}}" +
              "{`"actor_state`"{selector$(Tg 'aimod_shell')}{move_mode zone}{move_radius 15}}" +
              "{`"delay`"{time $ShellHold}}" +
              "{`"actor_state`"{selector$(Tg 'aimod_shell')}{move_mode free}}" +
              "{`"entity_state`"{selector$(Tg 'aimod_shell')}{tag_remove aimod_shell}}" +
              (Again "aimod/shell_f${i}_$k" 3) + "}}")
} }

# 6. debug-only counters: show what the loops actually did
if ($DebugMsgs) {
    foreach ($r in 0..3) {
        foreach ($i in $Flags) {
            $t = "aimod_to${i}_$r"
            $trig.Add("{`"aimod/dbg_to${i}_$r`"{condition{terms{`"1.entities`"{selector$(TagAdv $t)}{count{op `">`"}{value 0}}}}}{actions" + (Msg "rank $r soldiers sent to flag $i") + (Again "aimod/dbg_to${i}_$r" 10) + "}}")
        }
        $t = "aimod_at$r"
        $trig.Add("{`"aimod/dbg_at$r`"{condition{terms{`"1.entities`"{selector$(TagAdv $t)}{count{op `">`"}{value 0}}}}}{actions" + (Msg "rank $r soldiers holding a flag in cover") + (Again "aimod/dbg_at$r" 10) + "}}")
    }
    # does a soldier we handed to the AI still report user_control? (tells us whether AI control reverts)
    $aiAndUser = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag aimod_ai}}}{include{prop{prop human}}{state{state operatable}}{state{state user_control}}}}'
    $trig.Add("{`"aimod/dbg_userctl`"{condition{terms{`"1.entities`"{selector$aiAndUser}}}}{actions" + (Msg "AI-tagged soldiers still report user_control") + (Again "aimod/dbg_userctl" 10) + "}}")
    $cmdSel = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag aimod_cmd}}}{include{prop{prop human}}{state{state operatable}}}}'
    $trig.Add("{`"aimod/dbg_cmd`"{condition{terms{`"1.entities`"{selector$cmdSel}}}}{actions" + (Msg "commander detected (excluded from AI)") + (Again "aimod/dbg_cmd" 15) + "}}")
    $engSel = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag aimod_eng}}}{include{prop{prop human}}{state{state operatable}}}}'
    $medSel = '{source advanced}{ignore_captured_by_user 0}{group{select{tag{tag aimod_med}}}{include{prop{prop human}}{state{state operatable}}}}'
    $trig.Add("{`"aimod/dbg_eng`"{condition{terms{`"1.entities`"{selector$engSel}}}}{actions" + (Msg "engineer detected (not sent to flags)") + (Again "aimod/dbg_eng" 15) + "}}")
    $trig.Add("{`"aimod/dbg_med`"{condition{terms{`"1.entities`"{selector$medSel}}}}{actions" + (Msg "medic detected (excluded from AI)") + (Again "aimod/dbg_med" 15) + "}}")
    # PROBES: which items does the inventory condition see - only items in the hands, or the whole inventory?
    foreach ($itm in 'pickaxe', 'mine_detector', 'tent_kit', 'binocular') {
        $trig.Add("{`"aimod/probe_$itm`"{condition{terms{`"1.inventory`"{selector$playerHumans}{item `"$itm`"}}}}{actions" + (Msg "PROBE: a player soldier has $itm") + (Again "aimod/probe_$itm" 20) + "}}")
    }
    $trig.Add("{`"aimod/dbg_mode`"{condition{terms$toggle$dcgOn}}{actions" + (Msg "AI MODE ON") + (Again "aimod/dbg_mode" 20) + "}}")
}

$mine = $trig -join "`r`n"
Check-Braces "triggers" $mine

# ---- dcg_script.inc / dcg_vars.inc ---------------------------------------------------------------
$orig = Read-Pak "resource\map\multi.pak" "multi/dcg_script.inc"
Write-Out "resource\map\multi\dcg_script.inc" ($orig.TrimEnd() + "`r`n`r`n" + $mine + "`r`n")

$vars = Read-Pak "resource\map\multi.pak" "multi/dcg_vars.inc"
$extra = (($Flags | % { "`t`t`t{`"aimod_f${_}m`"}" }) + ($Flags | % { "`t`t`t{`"aimod_tr${_}`"}" }) +
          ($Flags | % { "`t`t`t{`"aimod_hold${_}`"}" }) + ($Flags | % { "`t`t`t{`"aimod_hc${_}`"}" }) + "`t`t`t{`"aimod_spd`"}") -join "`r`n"
Write-Out "resource\map\multi\dcg_vars.inc" ($vars.TrimEnd() + "`r`n" + $extra + "`r`n")

# ---- maps: ring zones around every flag ---------------------------------------------------------
$z = [IO.Compression.ZipFile]::OpenRead((Join-Path $Game "resource\map\multi.pak"))
$mapEntries = $z.Entries | ? { $_.FullName -match '^multi/dcg_[^/]+/campaign_capture_the_flag\.mi$' } | % FullName
$z.Dispose()
$done = 0; $skipped = @()
foreach ($m in $mapEntries) {
    $mi = Read-Pak "resource\map\multi.pak" $m
    $centers = @{}
    foreach ($i in $Flags) {
        $rx = '(?s)\{zone "poly"\s*\{position ([-\d\.]+) ([-\d\.]+) ([-\d\.]+)\}\s*\{Name "fpc' + $i + '"\}'
        $mt = [regex]::Match($mi, $rx); if ($mt.Success) { $centers[$i] = $mt.Groups[1].Value, $mt.Groups[2].Value, $mt.Groups[3].Value }
    }
    $at = [regex]::Match($mi, '(?m)^\t\t\{zone "')
    if ($centers.Count -ne 5 -or -not $at.Success) { $skipped += $m; continue }
    $zs = New-Object Text.StringBuilder
    foreach ($i in $Flags) { foreach ($k in 1..$Rings.Count) {
        $c = $centers[$i]
        [void]$zs.Append("`t`t{zone `"circle`"`r`n`t`t`t{position $($c[0]) $($c[1]) $($c[2])}`r`n`t`t`t{Name `"aimod_f${i}_$k`"}`r`n`t`t`t{Radius $($Rings[$k-1])}`r`n`t`t}`r`n")
    } }
    $new = $mi.Insert($at.Index, $zs.ToString())

    # events used by the AI-mode switch must be declared in the map's Helpers block
    $ev = [regex]::Match($new, '(?m)^\t\t\{event "dcg"\}\r?\n')
    if (-not $ev.Success) { $skipped += "$m (no dcg event declaration)"; continue }
    $evText = "`t`t{event `"aimod_on`"}`r`n`t`t{event `"aimod_arm`"}`r`n`t`t{event `"aimod_spd_arm`"}`r`n" + (($Flags | % { "`t`t{event `"aimod_smk$_`"}`r`n" }) -join '')
    $new = $new.Insert($ev.Index + $ev.Length, $evText)

    # trench / wire waypoints on each side of each flag: direction flag -> centre of that side's spawn points
    $pos = @{}
    foreach ($mt in [regex]::Matches($mi, '\{Entity "[^"]+" (0x[0-9a-fA-F]+)\s*\{Position ([-\d\.]+) ([-\d\.]+)\}')) { $pos[$mt.Groups[1].Value.ToLower()] = @([double]$mt.Groups[2].Value, [double]$mt.Groups[3].Value) }
    $side = @{ a = @(); b = @() }
    foreach ($mt in [regex]::Matches($mi, '\{Tags "spawn_([ab])"[^\r\n]*?(0x[0-9a-fA-F]+)\}')) { $p = $pos[$mt.Groups[2].Value.ToLower()]; if ($p) { $side[$mt.Groups[1].Value] += ,$p } }
    $ctr = @{}
    foreach ($sd in 'a', 'b') { if ($side[$sd].Count) { $ctr[$sd] = @((($side[$sd] | % { $_[0] }) | Measure -Average).Average, (($side[$sd] | % { $_[1] }) | Measure -Average).Average) } }
    if ($ctr.Count -eq 0) { $skipped += "$m (no spawn points)"; continue }
    if (-not $ctr.ContainsKey('a')) { $ctr['a'] = @(-$ctr['b'][0], -$ctr['b'][1]) }
    if (-not $ctr.ContainsKey('b')) { $ctr['b'] = @(-$ctr['a'][0], -$ctr['a'][1]) }
    $wp = New-Object Text.StringBuilder
    foreach ($i in $Flags) { foreach ($sd in 'a', 'b') {
        $fx = [double]$centers[$i][0]; $fy = [double]$centers[$i][1]; $fz = $centers[$i][2]
        $dx = $ctr[$sd][0] - $fx; $dy = $ctr[$sd][1] - $fy; $len = [math]::Sqrt($dx * $dx + $dy * $dy); if ($len -lt 1) { $len = 1 }
        $ux = $dx / $len; $uy = $dy / $len; $px = -$uy; $py = $ux
        $pts = [ordered]@{
            "aimod_t_$i$sd"  = @(($fx + $ux * $TrenchDist), ($fy + $uy * $TrenchDist))
            "aimod_w1_$i$sd" = @(($fx + $ux * $WireDist + $px * $WireSpread), ($fy + $uy * $WireDist + $py * $WireSpread))
            "aimod_w2_$i$sd" = @(($fx + $ux * $WireDist - $px * $WireSpread), ($fy + $uy * $WireDist - $py * $WireSpread))
        }
        foreach ($k in $pts.Keys) {
            [void]$wp.Append("`t`t`t{`"$k`"`r`n`t`t`t`t{position $([math]::Round($pts[$k][0],2).ToString([Globalization.CultureInfo]::InvariantCulture)) $([math]::Round($pts[$k][1],2).ToString([Globalization.CultureInfo]::InvariantCulture)) $fz}`r`n`t`t`t`t{radius 1}`r`n`t`t`t}`r`n")
        }
    } }
    $wm = [regex]::Match($new, '(?m)^\t\t\{waypoints\r?\n')
    if (-not $wm.Success) { $skipped += "$m (no waypoints section)"; continue }
    $new = $new.Insert($wm.Index + $wm.Length, $wp.ToString())
    Check-Braces $m $new
    Write-Out ("resource\map\" + $m) $new
    $done++
}

# ---- Lua: publish flag ownership to the mission script -----------------------------------------
$lua = Read-Pak "resource\gamelogic.pak" "script/multiplayer/modes/conquest.lua"
$luaAdd = @'


-- SquadAI: publish which flags the PLAYER side holds, so the mission script can skip captured flags.
-- aimod_fNm = 1 when flag N is held by the bot's enemy (the human side), else 0.
local aimodLast = {}
local function AIModPublishFlags()
	for _, flag in pairs(BotApi.Scene.Flags) do
		local n = tostring(flag.name):match("(%d+)")
		if n then
			local v = (flag.occupant == enemyTeam) and 1 or 0
			if aimodLast[n] ~= v then
				aimodLast[n] = v
				BotApi.Scene:SetVar("aimod_f" .. n .. "m", v)
			end
		end
	end
end
BotApi.Events:Subscribe(BotApi.Events.Quant, AIModPublishFlags)
'@
Write-Out "resource\script\multiplayer\modes\conquest.lua" ($lua.TrimEnd() + $luaAdd + "`r`n")

@"
; $Name (v0.3) - experimental
{mod
	{name "$Name"}
	{desc "Experimental: rank tags, combat XP, nearest-flag advance with cover bounds, posture and shelling reaction."}
	{minGameVersion "1.067"}
	{maxGameVersion "1.067"}
}
"@ | Set-Content (Join-Path $out "mod.info") -Encoding UTF8

"Built ${Name}: triggers $($mine.Length) chars, maps patched $done, skipped: $($skipped -join ', ')"

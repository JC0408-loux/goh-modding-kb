# Print (or save) ONE file from a game pak. Lookup tool for exact values; no extraction of the whole game.
#   goh-cat.ps1 set/target/ammo.set                      -> searches gamelogic.pak / properties.pak first, then every pak via the index
#   goh-cat.ps1 -Pak resource\map\multi.pak -Entry multi/dcg_script.inc -Out C:\temp\dcg_script.inc
#   goh-cat.ps1 tiger1e.def                              -> a bare file name is resolved through ..\index\paks\*.txt
param(
    [Parameter(Position = 0)][string]$Entry,
    [string]$Pak,
    [string]$Out,
    [string]$Game = "C:\Program Files (x86)\Steam\steamapps\common\Call to Arms - Gates of Hell"
)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem
$Entry = $Entry.Replace("\", "/").TrimStart("/")

if (-not $Pak) {
    $idx = Join-Path (Split-Path $PSScriptRoot -Parent) "index\paks"
    $hits = @()
    foreach ($f in Get-ChildItem $idx -Filter *.txt) {
        foreach ($line in [IO.File]::ReadLines($f.FullName)) {
            $p = $line.Split("`t")[1]
            if ($p -eq $Entry -or $p.EndsWith("/" + $Entry)) { $hits += [pscustomobject]@{ Pak = $f.BaseName.Replace("~", "\"); Path = $p } }
        }
        if ($hits.Count -gt 0 -and $Entry.Contains("/")) { break }
    }
    if ($hits.Count -eq 0) { throw "not found in index: $Entry" }
    if ($hits.Count -gt 1) { Write-Host "Several matches, using the first:"; $hits | ForEach-Object { Write-Host "  $($_.Pak) :: $($_.Path)" } }
    $Pak = $hits[0].Pak; $Entry = $hits[0].Path
}
$z = [IO.Compression.ZipFile]::OpenRead((Join-Path $Game $Pak))
try {
    $e = $z.GetEntry($Entry); if (-not $e) { throw "missing $Entry in $Pak" }
    if ($Out) {
        New-Item -ItemType Directory -Force (Split-Path $Out) | Out-Null
        [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $Out, $true); Write-Host "saved $Out"
    } else {
        $r = New-Object IO.StreamReader($e.Open(), [Text.Encoding]::UTF8); $r.ReadToEnd(); $r.Close()
    }
} finally { $z.Dispose() }

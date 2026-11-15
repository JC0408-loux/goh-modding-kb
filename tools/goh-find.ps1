# Search the pak indexes and catalogs of this knowledge base (no game access needed).
#   goh-find.ps1 pak40                 -> every indexed path / catalog row containing "pak40"
#   goh-find.ps1 "\.def$" -Regex       -> regex search
#   goh-find.ps1 grenade -Only catalogs
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$Text,
    [switch]$Regex,
    [ValidateSet("all", "paks", "catalogs")][string]$Only = "all",
    [int]$Max = 200
)
$root = Split-Path $PSScriptRoot -Parent
$dirs = @()
if ($Only -ne "catalogs") { $dirs += Join-Path $root "index\paks" }
if ($Only -ne "paks")     { $dirs += Join-Path $root "index\catalogs" }
$n = 0
foreach ($d in $dirs) {
    foreach ($f in Get-ChildItem $d -File) {
        $m = if ($Regex) { Select-String -Path $f.FullName -Pattern $Text } else { Select-String -Path $f.FullName -Pattern $Text -SimpleMatch }
        foreach ($x in $m) {
            "{0}: {1}" -f $f.BaseName.Replace("~", "\"), $x.Line
            $n++; if ($n -ge $Max) { "... stopped at $Max matches (use -Max)"; return }
        }
    }
}
if ($n -eq 0) { "no match" }

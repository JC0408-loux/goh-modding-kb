#!/bin/bash
# Builds the text cache that build-catalogs.pl and schema.pl read. Git Bash on Windows.
#   bash tools/make-cache.sh "<game folder>" "<cache folder>"
# Only text formats are extracted (about 260 MB). The cache is a working copy of game data: keep it OUT of the repo.
# Note: this unzip build needs "**" for wildcards that cross folders ("*" stops at "/").
set -e
G="$1"; C="$2"; [ -d "$G/resource" ] || { echo "usage: make-cache.sh <game> <cache>"; exit 1; }
mkdir -p "$C/lists" "$C/x" "$C/gamelogic" "$C/props"; cd "$G"

# 1. listing of every pak: size<TAB>path
for p in $(find . -name "*.pak" | sed 's|^\./||'); do
  n=$(echo "$p" | tr '/' '~')
  unzip -l "$p" 2>/dev/null | awk 'NR>3 && $1 ~ /^[0-9]+$/ && NF>=4 { s=$1; $1="";$2="";$3=""; sub(/^ +/,""); if ($0 !~ /\/$/) print s "\t" $0 }' > "$C/lists/$n.txt"
done

# 2. full text paks
unzip -q -o resource/gamelogic.pak -d "$C/gamelogic"
unzip -q -o resource/properties.pak "**.ext" "**.inc" -d "$C/props" 2>/dev/null || true

# 3. text files of the other paks
ex() { pak="$1"; d="$C/x/$2"; shift 2; mkdir -p "$d"; for e in "$@"; do unzip -q -o "$pak" "**.$e" -d "$d" 2>/dev/null || true; unzip -q -o "$pak" "*.$e" -d "$d" 2>/dev/null || true; done; }
for p in -vehicle construction entity flora humanskin inventory landscape; do ex "resource/entity/$p.pak" "ent_${p#-}" def ext inc txt; done
ex resource/map/multi.pak  map_multi  mi inc info materials
ex resource/map/single.pak map_single mi inc info mod set materials
for p in dlc1 dlc2 dlc3 dlc5; do ex resource/$p.pak $p mi info set mod materials; done
ex resource/interface/interface.pak if_interface set xml txt html js css json tpl
for p in detonation mission sound talk vehicle weapon world; do ex resource/sound/$p.pak snd_$p set inc txt; done
mkdir -p "$C/x/loc_default" "$C/x/loc_ch"
unzip -q -o localizations/default.pak -d "$C/x/loc_default"; unzip -q -o localizations/ch.pak -d "$C/x/loc_ch"
echo "cache ready: $C"
echo "next: perl tools/build-catalogs.pl \"$C\" <repo> ; cp \"$C\"/lists/*.txt <repo>/index/paks/"
echo "      find \"$C/x\" -name '*.mi' -o -name '*.inc' | tr '\\n' '\\0' | xargs -0 perl tools/schema.pl > <repo>/index/catalogs/mission_script_schema.tsv"

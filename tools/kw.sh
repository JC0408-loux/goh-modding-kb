#!/bin/bash
# usage: kw.sh <dir-or-file> [topN]  -> frequency of {keyword tokens, (define names, ("macro" calls
n=${2:-80}
echo "## block keywords"; grep -rhoE '\{[A-Za-z_][A-Za-z0-9_]*' "$1" 2>/dev/null | sort | uniq -c | sort -rn | head -$n | awk '{printf "%s:%s  ", substr($2,2), $1} END{print ""}'
echo "## quoted block names"; grep -rhoE '\{"[^"]+"' "$1" 2>/dev/null | sort | uniq -c | sort -rn | head -$n | awk '{c=$1; $1=""; printf "%s:%s  ", substr($0,3), c} END{print ""}'
echo "## defines"; grep -rhoE '\(define "[^"]+"' "$1" 2>/dev/null | sed 's/(define //' | sort | uniq -c | sort -rn | head -$n | awk '{c=$1; $1=""; printf "%s:%s ", $0, c} END{print ""}'
echo "## macro calls"; grep -rhoE '\("[^"]+"' "$1" 2>/dev/null | sort | uniq -c | sort -rn | head -$n | awk '{c=$1; $1=""; printf "%s:%s ", substr($0,3), c} END{print ""}'

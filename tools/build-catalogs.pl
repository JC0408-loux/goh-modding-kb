#!/usr/bin/perl
# Regenerates index/catalogs/*.tsv from a text cache of the game (run after a game update).
#
# usage (Git Bash):  perl tools/build-catalogs.pl <cache> <repo>
#
# <cache> must contain (see tools/make-cache.sh, which creates exactly this layout):
#   gamelogic/set/...            all of gamelogic.pak
#   x/ent_vehicle, x/ent_construction, x/ent_entity, x/ent_flora, x/ent_humanskin, x/ent_inventory, x/ent_landscape   (*.def *.ext *.inc)
#   x/map_multi, x/map_single, x/dlc1, x/dlc2, x/dlc3, x/dlc5                                                            (*.mi *.inc *.info)
#   lists/<pak with ~ for />.txt  "size<TAB>path" per pak
use strict; use warnings; use File::Find;
my ($C, $R) = @ARGV; die "usage: build-catalogs.pl <cache> <repo>\n" unless $C && $R;
my $OUT = "$R/index/catalogs";

sub slurp { my $f = shift; open(my $h, '<', $f) or return ''; local $/; my $t = <$h>; close $h; $t =~ s/\r//g; return $t; }
sub clean { my $t = shift; $t =~ s/;[^\n]*//g; $t =~ s/\s+/ /g; return $t; }
sub files { my ($dir, $re) = @_; my @f; return () unless -d $dir; find({ wanted => sub { push @f, $File::Find::name if -f $_ && (!$re || $File::Find::name =~ $re) }, no_chdir => 1 }, $dir); return sort @f; }
sub out { my ($name, $hdr, $rows) = @_; open(my $h, '>', "$OUT/$name") or die "$OUT/$name: $!"; binmode $h; print $h join("\t", @$hdr), "\n"; print $h join("\t", map { my $v = defined $_ ? $_ : ''; $v =~ s/[\t\n]/ /g; $v } @$_), "\n" for @$rows; close $h; printf "%-28s %6d rows\n", $name, scalar @$rows; }
sub macros { my $t = shift; my @m; while ($t =~ /\("([^"]+)"((?:[^()]|\([^()]*\))*)\)/g) { my ($n, $a) = ($1, $2); $a =~ s/^\s+|\s+$//g; push @m, $a eq '' ? $n : "$n $a"; } return join('; ', @m); }

# ---- 1. items and weapons -------------------------------------------------------------------------
{
  my @rows; my $base = "$C/gamelogic/set/stuff";
  for my $f (files($base)) {
    (my $rel = $f) =~ s/^\Q$base\E\///;
    next if $rel =~ /^_settings\//;
    my $fn = $rel; $fn =~ s/.*\///;
    my $kind = $fn =~ /\.pattern$/ ? 'pattern' : $fn =~ /^\.presets$/ ? 'presets' : 'item';
    my @p = split /\./, $fn; my $name = $kind eq 'pattern' ? "pattern $p[0]" : join(' ', grep { length } @p);
    my $t = clean(slurp($f));
    my ($root) = $t =~ /\{\s*([A-Za-z_]+)/;
    my ($from) = $t =~ /\{from "([^"]+)"/;
    my @tags; push @tags, $1 while $t =~ /\{tag ((?:"[^"]*"\s*)+)\}/g; my $tags = join(' ', @tags); $tags =~ s/"//g; $tags =~ s/\s+/ /g;
    my ($fill, $fn2) = $t =~ /\{filling "([^"]+)"(?: ([\d.]+))?/;
    my ($ent) = $t =~ /\{entity "([^"]+)"/; my ($cal) = $t =~ /\{calibre ([\d.]+)\}/i; my ($mass) = $t =~ /\{mass ([\d.]+)\}/;
    my ($range) = $t =~ /\{range ([\d. ]+)\}/; my ($aim) = $t =~ /\{aimRange ([\d.]+)\}/i;
    my ($thr) = $t =~ /\{throw\b.*?\{range ([\d.]+)\}/;
    my ($ft) = $t =~ /\{FiringTimeout ([\d. ]+)\}/i; my ($prep) = $t =~ /\{PrepareTime ([\d.]+)\}/i;
    my @bl; push @bl, "$1 / $2" while $t =~ /\{energy ([^{}]+)\}\s*\{area ([^{}]+)\}/g;
    my ($inv) = $t =~ /\{inventory.*?\{size ([\d ]+)\}/;
    push @rows, [$rel, $kind, $name, $root, $from, $tags, defined $fill ? $fill . (defined $fn2 ? " x$fn2" : '') : '', $ent, $cal, $mass,
                 defined $range ? $range : ($aim // ''), $thr, $ft, $prep, join(' ; ', @bl), $inv, $kind eq 'presets' ? '' : macros($t)];
  }
  out('stuff_items.tsv', [qw(path kind item_name root from tags filling entity calibre mass range_ai_user throw_range firing_timeout prepare_time blast_energy/area inv_size macros)], \@rows);
}

# ---- 2. breeds ------------------------------------------------------------------------------------
{
  my @rows; my $base = "$C/gamelogic/set/breed";
  for my $f (files($base, qr/\.set$/)) {
    (my $rel = $f) =~ s/^\Q$base\E\///; $rel =~ s/\.set$//;
    my $t = clean(slurp($f)); next unless $t =~ /\{breed/;
    my %g; for my $k (qw(skin portrait icon tags nationality field_icon)) { ($g{$k}) = $t =~ /\{$k "?([^"{}]+)"?\}/; }
    my @voice; push @voice, $1 while $t =~ /\{voice ([^{}]+)\}/g;
    my ($head) = $t =~ /\{armors.*?\{head ([^{}]+)\}/;
    my ($perks) = $t =~ /\{perks(.*?)\}\s*\{veterancy/; my ($vet) = $t =~ /\{veterancy(.*?)\}\s*(?:\{inventory|\}\s*$)/;
    my $pm = defined $perks ? macros($perks) : ''; my $vm = defined $vet ? macros($vet) : '';
    my @raw; if (defined $perks) { push @raw, $1 while $perks =~ /(\{"[^{}]+\})/g; }
    my @items; while ($t =~ /\{item "([^"]+)"([^{}]*)\}/g) { my ($n, $a) = ($1, $2); $a =~ s/^\s+|\s+$//g; $a =~ s/"//g; push @items, $a eq '' ? $n : "$n [$a]"; }
    my ($hands) = $t =~ /\{in_hands (\d+)\}/;
    push @rows, [$rel, $g{nationality}, $g{skin}, $g{portrait}, $g{icon}, $g{tags}, ($t =~ /\{hero\}/ ? 'hero' : ''), join(' ', @voice), $head, join(' ', $pm, @raw), $vm, join(' | ', @items), $hands];
  }
  out('breeds.tsv', [qw(breed nationality skin portrait icon scene_tag hero voice head perks veterancy inventory in_hands)], \@rows);
}

# ---- 3. unit rosters (MP + Conquest) ---------------------------------------------------------------
{
  my (@units, @inf); my $base = "$C/gamelogic/set/multiplayer/units";
  for my $f (files($base, qr/\.set$/)) {
    (my $rel = $f) =~ s/^\Q$base\E\///; my $t = clean(slurp($f));
    if ($rel =~ /inf_[a-z]+\.set$/) {
      while ($t =~ /\{"([^"]+)"\s*\("([^"]+)"([^()]*(?:\([^()]*\)[^()]*)*)\)\s*\}/g) { my ($b, $m, $a) = ($1, $2, $3); my ($cost) = $a =~ /cost\(([\d.]+)\)/; $a =~ s/^\s+|\s+$//g; push @inf, [$rel, $b, $m, $cost, $a]; }
      next;
    }
    next unless $rel =~ /units_[a-z]+\.set$/;
    # named vehicle / gun / transported squad entries
    while ($t =~ /\{"([^"]+)"\s*((?:\("[^"]+"(?:[^()]|\([^()]*\))*\)\s*)+)((?:\{[^{}]*(?:\{[^{}]*\}[^{}]*)*\}\s*)*)\}/g) {
      my ($n, $ms, $rest) = ($1, $2, $3); my ($cost) = $rest =~ /\{cost ([\d.]+)\}/; my ($m) = $ms =~ /\("([^"]+)"/;
      my %a; $a{$1} = $2 while $ms =~ /\b([a-z_0-9]+)\(([^()]*)\)/g;
      my $crew = join(' ', map { "$a{$_}" } grep { /^(crew\d*|c\d+)$/ } sort keys %a);
      push @units, [$rel, $n, $m, $a{side}, $a{period}, $a{min_stage}, $a{max_stage}, $a{cp}, $a{cw}, $cost, $a{vehicle}, $crew, $a{g}, $a{cd}, $a{ci}, $a{b}];
    }
    # squads declared by a bare macro call with name(...)
    while ($t =~ /(?:^|[\s}])\("(squad_with\w+|single\w*)"((?:[^()]|\([^()]*\))*)\)/g) {
      my ($m, $as) = ($1, $2); my %a; $a{$1} = $2 while $as =~ /\b([a-z_0-9]+)\(([^()]*)\)/g; next unless defined $a{name};
      my $crew = join(' ', map { $a{$_} } sort { ($a =~ /(\d+)/)[0] <=> ($b =~ /(\d+)/)[0] } grep { /^c\d+$/ } keys %a);
      push @units, [$rel, "$a{name}" . (defined $a{side} ? "($a{side})" : ''), $m, $a{side}, $a{period}, $a{min_stage}, $a{max_stage}, $a{cp}, $a{cw}, '(sum of soldiers)', '', $crew, $a{g}, $a{cd}, $a{ci}, $a{b}];
    }
  }
  my @hdr = qw(file unit macro side period research_min research_max cp cw cost_mp vehicle crew_or_members group spawn_delay cooldown button);
  out('conquest_units.tsv', \@hdr, [grep { $_->[0] =~ /^conquest\// } @units]);
  out('mp_units.tsv',       \@hdr, [grep { $_->[0] !~ /^conquest\// } @units]);
  out('soldier_prices.tsv', [qw(file breed class_macro cost_mp args)], \@inf);
}

# ---- 4. Lua bot rosters ---------------------------------------------------------------------------
{
  my @rows; my $base = "$C/gamelogic/script/multiplayer/units";
  for my $f (files($base, qr/\.lua$/)) {
    (my $rel = $f) =~ s/^\Q$base\E\///;
    for my $line (split /\n/, slurp($f)) {
      next unless $line =~ /unit\s*=\s*"([^"]+)"/; my $u = $1; my $off = $line =~ /^\s*--/ ? 'commented' : '';
      my %a; for my $k (qw(availability grade)) { ($a{$k}) = $line =~ /$k\s*=\s*"([^"]*)"/; }
      for my $k (qw(base class posture roles effects mobility identity)) { my ($v) = $line =~ /$k\s*=\s*\{([^}]*)\}/; $v //= ''; $v =~ s/["\s]//g; $a{$k} = $v; }
      push @rows, [$rel, $u, $off, map { $a{$_} } qw(availability grade base class roles posture effects mobility identity)];
    }
  }
  out('bot_rosters.tsv', [qw(file unit state availability grade base class roles posture effects mobility identity)], \@rows);
}

# ---- 5. entities (.def) ---------------------------------------------------------------------------
{
  my @rows;
  for my $pak (qw(vehicle construction entity flora humanskin inventory landscape)) {
    my $base = "$C/x/ent_$pak";
    for my $f (files($base, qr/\.def$/i)) {
      (my $rel = $f) =~ s/^\Q$base\E\///; my ($name) = $rel =~ /([^\/]+)\.def$/i; (my $dir = $rel) =~ s/\/[^\/]+$//;
      my $t = clean(slurp($f));
      my @inc; push @inc, $1 while $t =~ /\(include "\/?properties\/([^"]+)"/g;
      my @props; push @props, $1 while $t =~ /\{props ((?:"[^"]*"\s*)+)\}/gi; my $props = join(' ', @props); $props =~ s/"//g; $props =~ s/\s+/ /g;
      my ($tc) = $t =~ /\{targetclass "([^"]+)"/i; my ($mass) = $t =~ /\{mass ([\d.]+)\}/i; my ($item) = $t =~ /\{extender "stuff"\s*\{item "([^"]+)"/i;
      my @w; push @w, $1 while $t =~ /\{weapon "([^"]+)"/gi; my %s; @w = grep { !$s{$_}++ } @w;
      my ($vis) = $t =~ /\{vision "([^"]+)"/i; my ($crew) = $t =~ /\("(crew_[a-z0-9_]+)"/;
      my ($mob) = $t =~ /\("(mobility_\w+)"((?:[^()]|\([^()]*\))*)\)/ ? "$1 $2" : ''; $mob =~ s/\s+/ /g if $mob;
      my @box; push @box, "$1" . ($2 ne '' ? " x$2" : '') while $t =~ /\{item "([^"]+)"\s*([\d.]*)/g;
      push @rows, [$name, "entity/" . ($pak eq 'vehicle' ? '-vehicle' : $pak) . ".pak", $dir, join(' ', @inc), $props, $tc, $vis, join(' ', @w), $crew, $mass, $mob, $item, join(' | ', @box)];
    }
  }
  out('entities.tsv', [qw(entity pak dir templates props targetclass vision weapons crew mass mobility stuff_item inventory)], \@rows);
}

# ---- 5b. vehicle armour (per-vehicle .ext next to the .def) ----------------------------------------
{
  my @rows; my $base = "$C/x/ent_vehicle";
  for my $f (files($base, qr/\.ext$/i)) {
    (my $rel = $f) =~ s/^\Q$base\E\///; my ($name) = $rel =~ /([^\/]+)\.ext$/i; my $t = clean(slurp($f));
    my @tier; push @tier, $1 while $t =~ /\("((?:tank|armor|car|btr|cannon)_[a-z0-9_]+)"\)/g;
    my @vol; while ($t =~ /\{volume "([^"]+)"\s*\{thickness ([\d.]+)((?:\s*\{[a-z]+ [\d.]+\})*)/gi) { my ($v, $th, $sides) = ($1, $2, $3); $sides =~ s/[{}]//g; $sides =~ s/\s+/ /g; push @vol, "$v=$th" . ($sides =~ /\S/ ? " ($sides )" : ''); }
    my @mac; push @mac, "$1 $2" while $t =~ /\("(tracks|gun|wheel|shield\w*|turret|mantlet)"((?:[^()]|\([^()]*\))*)\)/g; my %s; @mac = grep { !$s{$_}++ } @mac;
    next unless @vol || @tier;
    push @rows, [$name, $rel, join(' ', @tier), join(' | ', @vol), join('; ', @mac)];
  }
  out('vehicle_armor.tsv', [qw(entity ext_path armor_macros volumes_thickness_mm(front/rear/top/bottom) part_macros)], \@rows);
}

# ---- 6. maps --------------------------------------------------------------------------------------
{
  my (%m);
  for my $l (glob("$C/lists/*.txt")) {
    my ($pak) = $l =~ /([^\/]+)\.txt$/; next unless $pak =~ /map~|dlc/; $pak =~ s/~/\//g;
    open(my $h, '<', $l) or next;
    while (<$h>) { chomp; my ($sz, $p) = split /\t/; next unless $p =~ /^(?:map\/)?((?:multi|single)\/.+)\/([^\/]+)\.(mi|info)$/ || $p =~ /^(.+)\/([^\/]+)\.(mi)$/; my ($d, $n, $e) = ($1, $2, $3);
      $m{"$pak\t$d"}{mi}{$n} = int($sz / 1024) . 'K' if $e eq 'mi'; }
    close $h;
  }
  my %info;
  for my $d (qw(map_multi map_single dlc1 dlc2 dlc3 dlc5)) {
    for my $f (files("$C/x/$d", qr/\.info$/)) { my $t = clean(slurp($f)); my ($dir) = $f =~ /x\/\Q$d\E\/(?:map\/)?(.+)\/[^\/]+$/; next unless $dir;
      my @kv; push @kv, "$1=$2" while $t =~ /\{(maxPlayers|texMod|mapSelection|landscape|title|season) "?([^"{}]+)"?\}/gi; my %s; $info{$dir} = join(' ', grep { !$s{$_}++ } @kv, split(/ /, $info{$dir} // '')); }
  }
  my @rows;
  for my $k (sort keys %m) { my ($pak, $d) = split /\t/, $k; push @rows, [$d, $pak, join(' ', map { "$_($m{$k}{mi}{$_})" } sort keys %{ $m{$k}{mi} }), $info{$d} // '']; }
  out('maps.tsv', [qw(map_dir pak missions(size) info)], \@rows);
}

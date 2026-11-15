#!/usr/bin/perl
# usage: schema.pl file... ; prints "parent > child <TAB> count <TAB> example values" for every nested SDL block
use strict; my (%cnt,%ex);
for my $f (@ARGV) {
  open(my $fh,'<',$f) or next; local $/; my $t=<$fh>; close $fh;
  $t =~ s/;[^\n]*//g;                       # strip comments
  my @st=('ROOT'); my $expect=0; my $cur='';
  while ($t =~ /(\{|\}|"[^"]*"|\([^\s()]+|\)|[^\s{}()"]+)/g) {
    my $k=$1;
    if ($k eq '{') { $expect=1; next; }
    if ($k eq '}') { pop @st if @st>1; $cur=''; next; }
    if ($expect) { $expect=0; my $n=$k; $n=~s/^"|"$//g; $n=lc($n); $n='##' if $n eq '##';
      my $p=$st[-1]; my $key="$p > $n"; $cnt{$key}++; push @st,$n; $cur=$key; next; }
    if ($cur ne '' && (!defined $ex{$cur} || scalar(keys %{$ex{$cur}})<4)) { my $v=$k; $v=~s/^"|"$//g; $ex{$cur}{$v}=1 if length($v)<40; }
  }
}
for my $k (sort keys %cnt) { print "$k\t$cnt{$k}\t".join(' | ', sort keys %{$ex{$k}||{}})."\n"; }

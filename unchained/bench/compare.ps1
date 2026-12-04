# Before/after table from logs\bench\results.csv: for each scenario, order and thread count, the mean of every run of a
# label (repeats averaged), and the change. Markdown on stdout.
param([string]$Before = 'before', [string]$After = 'after')
$csv = Import-Csv (Join-Path (Split-Path $PSScriptRoot -Parent) 'logs\bench\results.csv')
function Avg($rows, $f) { $v = @($rows | ForEach-Object { [double]$_.$f }); if ($v.Count) { ($v | Measure-Object -Average).Average } else { $null } }
$keys = $csv | Where-Object { $_.label -eq $Before } | ForEach-Object { "$($_.scenario)|$($_.order)|$($_.threads)" } | Select-Object -Unique
'| Scenario | Order | Threads | mean ms before | after | change | p99 ms before | after | change | max ms before | after | peak MB before | after |'
'|---|---|---|---|---|---|---|---|---|---|---|---|---|'
foreach ($k in $keys) {
  $s, $o, $t = $k -split '\|'
  $b = @($csv | Where-Object { $_.label -eq $Before -and $_.scenario -eq $s -and $_.order -eq $o -and $_.threads -eq $t })
  $a = @($csv | Where-Object { $_.label -eq $After -and $_.scenario -eq $s -and $_.order -eq $o -and $_.threads -eq $t })
  if (-not $a.Count) { continue }
  $bm = Avg $b 'mean_ms'; $am = Avg $a 'mean_ms'; $bp = Avg $b 'p99_ms'; $ap = Avg $a 'p99_ms'
  $bx = Avg $b 'max_ms'; $ax = Avg $a 'max_ms'; $bk = Avg $b 'peak_mb'; $ak = Avg $a 'peak_mb'
  '| {0} | {1} | {2} | {3:N2} | {4:N2} | {5:+0.0;-0.0}% | {6:N1} | {7:N1} | {8:+0.0;-0.0}% | {9:N0} | {10:N0} | {11:N0} | {12:N0} |' -f $s, $o, $t, $bm, $am, (100 * ($am - $bm) / $bm), $bp, $ap, (100 * ($ap - $bp) / $bp), $bx, $ax, $bk, $ak
}

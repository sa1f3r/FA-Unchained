# A set of headless benchmark runs, one after another (never two at once: they would share the cores), each with the
# engine's own instrument (MOHO64_PROFILE=1), and one CSV row a run: logs\bench\results.csv.
#   . D:\my_games\tools\env.ps1
#   & D:\my_games\fa-remaster-notes\bench\run-matrix.ps1 -Exe <moho64.exe> -Label before -Set full
param(
  [Parameter(Mandatory)] [string]$Exe,
  [Parameter(Mandatory)] [string]$Label,
  [string]$Set = 'full',
  [int]$Repeat = 1
)
$bench = $PSScriptRoot
$csv = Join-Path (Split-Path $bench -Parent) 'logs\bench\results.csv'
if (-not (Test-Path $csv)) { 'label,scenario,order,threads,ticks,mean_ms,p50_ms,p95_ms,p99_ms,max_ms,ticks_per_s,lua_pct,peak_mb,wall_s,exit,log' | Set-Content $csv -Encoding utf8 }

# scenario name, session, orders, ticks, threads
$runs = switch ($Set) {
  'full' {
    @(
      @('bs_4xadaptive', 'bs_setons_4xadaptive_original.lua', '', 9000, 1),
      @('bs_4xadaptive', 'bs_setons_4xadaptive_parallel.lua', '', 9000, 1),
      @('bs_4xadaptive', 'bs_setons_4xadaptive_parallel.lua', '', 9000, 6),
      @('bs_4xadaptive', 'bs_setons_4xadaptive_parallel.lua', '', 9000, 12),
      @('b3_16000', 'b3_hanna_battle_original.lua', 'b3_battle_16000.txt', 1200, 1),
      @('b3_16000', 'b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 1200, 1),
      @('b3_16000', 'b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 1200, 6),
      @('b3_16000', 'b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 1200, 12),
      @('b3_4000', 'b3_hanna_battle_parallel.lua', 'b3_battle_4000.txt', 1200, 12),
      @('b1_4xm28', 'b1_setons_4xm28_parallel.lua', '', 9000, 6),
      @('b1_4xm28', 'b1_setons_4xm28_parallel.lua', '', 9000, 12)
    )
  }
  'threads' {
    @(
      @('bs_4xadaptive', 'bs_setons_4xadaptive_parallel.lua', '', 9000, 4),
      @('bs_4xadaptive', 'bs_setons_4xadaptive_parallel.lua', '', 9000, 8),
      @('b3_16000', 'b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 1200, 4),
      @('b3_16000', 'b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 1200, 8),
      @('b3_16000', 'b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 1200, 10),
      @('b1_4xm28', 'b1_setons_4xm28_parallel.lua', '', 9000, 8)
    )
  }
  'b1' {
    @(
      @('b1_4xm28', 'b1_setons_4xm28_parallel.lua', '', 9000, 1),
      @('b1_4xm28', 'b1_setons_4xm28_parallel.lua', '', 9000, 6),
      @('b1_4xm28', 'b1_setons_4xm28_parallel.lua', '', 9000, 12)
    )
  }
  'quick' {
    @(
      @('bs_4xadaptive', 'bs_setons_4xadaptive_parallel.lua', '', 9000, 6),
      @('b3_16000', 'b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 1200, 6),
      @('b1_4xm28', 'b1_setons_4xm28_parallel.lua', '', 9000, 6)
    )
  }
  'ab' {
    # (the builds against each other, back to back: ab-compare.ps1)
    @(
      @('bs_4xadaptive', 'bs_setons_4xadaptive_parallel.lua', '', 9000, 12),
      @('b3_16000', 'b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 1200, 12),
      @('b1_4xm28', 'b1_setons_4xm28_parallel.lua', '', 9000, 6),
      @('b1_4xm28', 'b1_setons_4xm28_parallel.lua', '', 9000, 12)
    )
  }
  'b3t12' {
    @(
      @('b3_16000', 'b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 1200, 12)
    )
  }
  default { throw "unknown set $Set" }
}
# (a set of one run comes out of the switch unrolled into that run's own fields: made a list of one run again)
if ($runs.Count -gt 0 -and $runs[0] -isnot [array]) { $runs = @(, $runs) }

for ($k = 1; $k -le $Repeat; $k++) {
  foreach ($r in $runs) {
    $scen, $session, $orders, $ticks, $threads = $r
    $order = if ($session -like '*_original.lua') { 'original' } else { 'parallel' }
    $p = @{ Exe = $Exe; Session = $session; Ticks = $ticks; Threads = $threads; Label = $Label; Profile = $true }
    if ($orders) { $p.Orders = $orders }
    $out = & (Join-Path $bench 'run-bench.ps1') @p
    $head = $out | Select-Object -First 1
    $log = if ($head -match 'log=(.+)$') { $Matches[1] } else { '' }
    $exit = if ($head -match 'exit=(-?\d+)') { $Matches[1] } else { '' }
    $wall = if ($head -match 'wall=([\d.,]+)s') { $Matches[1] -replace ',', '.' } else { '' }
    $line = if ($log -and (Test-Path $log)) { Select-String -Path $log -Pattern '^profile: \d+ ticks' | Select-Object -Last 1 } else { $null }
    $f = @('', '', '', '', '', '', '', '')
    if ($line -and $line.Line -match 'mean ([\d.]+) ms, p50 ([\d.]+), p95 ([\d.]+), p99 ([\d.]+), max ([\d.]+); ([\d.]+) ticks/s.*Lua [\d.]+ s = ([\d.]+)%.*peak working set (\d+) MB') {
      $f = $Matches[1..8]
    }
    $row = @($Label, $scen, $order, $threads, $ticks) + $f + @($wall, $exit, $log)
    ($row -join ',') | Add-Content $csv -Encoding utf8
    "{0,-8} {1,-14} {2,-8} t{3,-2} mean {4,8} ms  p99 {5,8} ms  peak {6,6} MB  wall {7,6}s  exit {8}" -f $Label, $scen, $order, $threads, $f[0], $f[3], $f[7], $wall, $exit
  }
}

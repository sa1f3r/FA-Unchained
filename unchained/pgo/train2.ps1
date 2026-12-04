# More PGO training games (other seeds), added to the first set in the same profraw folder: a profile from more
# varied games, as the author's (docs/engine-pgo.md: several AI games and replays). Seeds 4242 and 99; the benchmarks use 12345.
param([string]$Exe = 'D:\my_games\fa-remaster\build-pgogen\moho64.exe', [string]$ProfDir = 'D:\my_games\tools\pgo\profraw')
$ErrorActionPreference = 'Stop'
. D:\my_games\tools\env.ps1
$bench = 'D:\my_games\fa-remaster-notes\bench'
$env:LLVM_PROFILE_FILE = Join-Path $ProfDir 'train2_%p.profraw'
$runs = @(
  @('b1_setons_4xm28_parallel.lua', '', 9000, 12, 4242),
  @('b1_setons_4xm28_parallel.lua', '', 6000, 6, 99),
  @('bs_setons_4xadaptive_parallel.lua', '', 9000, 6, 4242),
  @('b3_hanna_battle_parallel.lua', 'b3_battle_4000.txt', 900, 6, 4242)
)
foreach ($r in $runs) {
  $session, $orders, $ticks, $threads, $seed = $r
  $p = @{ Exe = $Exe; Session = $session; Ticks = $ticks; Threads = $threads; Label = 'pgotrain2'; Seed = $seed }
  if ($orders) { $p.Orders = $orders }
  & (Join-Path $bench 'run-bench.ps1') @p | Select-Object -First 1
}
Remove-Item Env:LLVM_PROFILE_FILE
Get-ChildItem $ProfDir -Filter *.profraw | Measure-Object Length -Sum | ForEach-Object { "profraw files: $($_.Count), $([math]::Round($_.Sum/1MB,1)) MB" }

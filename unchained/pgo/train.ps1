# PGO training runs (FA-Remaster docs/engine-pgo.md "Making a profile"), with the instrumented build:
# the games this PC is played with, in the parallel order, at one thread and at all cores.
# Seed 777 here; the benchmarks use 12345 (a different game, so the gain is not measured on the training runs themselves).
param([string]$Exe = 'D:\my_games\fa-remaster\build-pgogen\moho64.exe', [string]$ProfDir = 'D:\my_games\tools\pgo\profraw')
$ErrorActionPreference = 'Stop'
. D:\my_games\tools\env.ps1
$bench = 'D:\my_games\fa-remaster-notes\bench'
New-Item -ItemType Directory -Force $ProfDir | Out-Null
$env:LLVM_PROFILE_FILE = Join-Path $ProfDir 'train_%p.profraw'
$runs = @(
  @('bs_setons_4xadaptive_parallel.lua', '', 9000, 1),
  @('bs_setons_4xadaptive_parallel.lua', '', 9000, 12),
  @('b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 600, 1),
  @('b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 1200, 12),
  @('b3_hanna_battle_original.lua', 'b3_battle_4000.txt', 900, 1),
  @('b1_setons_4xm28_parallel.lua', '', 9000, 12),
  @('b1_setons_4xm28_parallel.lua', '', 4500, 1)
)
foreach ($r in $runs) {
  $session, $orders, $ticks, $threads = $r
  $p = @{ Exe = $Exe; Session = $session; Ticks = $ticks; Threads = $threads; Label = 'pgotrain'; Seed = 777 }
  if ($orders) { $p.Orders = $orders }
  & (Join-Path $bench 'run-bench.ps1') @p | Select-Object -First 1
}
Remove-Item Env:LLVM_PROFILE_FILE
Get-ChildItem $ProfDir -Filter *.profraw | Measure-Object Length -Sum | ForEach-Object { "profraw files: $($_.Count), $([math]::Round($_.Sum/1MB,1)) MB" }

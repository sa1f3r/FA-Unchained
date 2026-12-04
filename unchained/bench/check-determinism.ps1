# The optimised build must play the same game as the author's plain build, beat for beat: the per-beat fingerprint
# (MOHO64_FINGERPRINT) of each scenario from both builds, compared byte for byte. Timing does not matter here.
param([string]$Plain = 'D:\my_games\fa-remaster\build-zig\moho64.exe', [string]$Opt = 'D:\my_games\fa-remaster\build-zig-lto-pgo\moho64.exe')
$bench = $PSScriptRoot
$fp = Join-Path (Split-Path $bench -Parent) 'logs\fingerprints'
New-Item -ItemType Directory -Force $fp | Out-Null
$cases = @(
  @('bs_setons_4xadaptive_parallel.lua', '', 3000, 12),
  @('bs_setons_4xadaptive_original.lua', '', 3000, 1),
  @('b3_hanna_battle_parallel.lua', 'b3_battle_16000.txt', 600, 12),
  @('b1_setons_4xm28_parallel.lua', '', 3000, 12)
)
foreach ($c in $cases) {
  $session, $orders, $ticks, $threads = $c
  $name = [IO.Path]::GetFileNameWithoutExtension($session) + $(if ($orders) { '_' + [IO.Path]::GetFileNameWithoutExtension($orders) } else { '' }) + "_t$threads"
  $files = @()
  foreach ($b in @(@('plain', $Plain), @('opt', $Opt))) {
    $f = Join-Path $fp "$name.$($b[0]).fp"
    if (Test-Path $f) { Remove-Item $f }
    $p = @{ Exe = $b[1]; Session = $session; Ticks = $ticks; Threads = $threads; Label = "det-$($b[0])"; Fingerprint = $f }
    if ($orders) { $p.Orders = $orders }
    & (Join-Path $bench 'run-bench.ps1') @p | Select-Object -First 1 | Out-Null
    $files += $f
  }
  $h = $files | ForEach-Object { if (Test-Path $_) { (Get-FileHash -Path $_ -Algorithm SHA256).Hash } else { 'missing' } }
  $lines = (Get-Content $files[0] -ErrorAction SilentlyContinue | Measure-Object -Line).Lines
  $verdict = if ($h[0] -ne 'missing' -and $h[0] -eq $h[1]) { 'IDENTICAL' } else { 'DIFFERENT' }
  "{0,-58} {1,-9} ({2} lines; {3})" -f $name, $verdict, $lines, $h[0].Substring(0, [math]::Min(12, $h[0].Length))
}
